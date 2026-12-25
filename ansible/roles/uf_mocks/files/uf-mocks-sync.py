#!/usr/bin/env python3
"""Serve uf-design branches as static mocks, one folder per branch.

Installed by the homelab uf_mocks role and run by uf-mocks-sync.timer. Each run:

1. fetches every branch of uf-design into a bare clone (read-only deploy key);
2. keeps main plus every branch with a commit in the last max_age_days that has
   commits main doesn't;
3. exports each kept branch whose commit changed to <web_root>/<folder>/ and writes its
   generated root pages (build_all.write_index / write_personas), swapping the folder in
   whole so a reader never sees half a branch;
4. removes folders for branches that are gone or stale;
5. writes <web_root>/branches.json and branches.js, which index.html and compare.html read.

Settings come from /etc/uf-mocks/config.json.
"""

import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

CONFIG = Path(os.environ.get("UF_MOCKS_CONFIG", "/etc/uf-mocks/config.json"))
# Files at the web root that belong to Ansible or to this script, never branch folders.
RESERVED = {"index.html", "compare.html", "branches.json", "branches.js"}


def log(msg):
    print(msg, flush=True)


class Sync:
    def __init__(self, conf):
        self.conf = conf
        self.home = Path(conf["home"])
        self.root = Path(conf["web_root"])
        self.repo = self.home / "uf-design.git"
        self.state_file = self.home / "state.json"
        self.main = conf["main_branch"]
        self.env = dict(
            os.environ,
            GIT_SSH_COMMAND=(
                f"ssh -i {conf['deploy_key']} -o IdentitiesOnly=yes "
                f"-o UserKnownHostsFile={self.home}/.ssh/known_hosts -o StrictHostKeyChecking=yes"
            ),
            GIT_TERMINAL_PROMPT="0",
        )

    def git(self, *args, check=True):
        r = subprocess.run(["git", "--git-dir", str(self.repo), *args], env=self.env,
                           capture_output=True, text=True)
        if check and r.returncode:
            raise RuntimeError(f"git {' '.join(args)}: {r.stderr.strip()}")
        return r.stdout

    def fetch(self):
        if not self.repo.exists():
            log(f"cloning {self.conf['repo_url']}")
            r = subprocess.run(["git", "clone", "--bare", "--quiet", self.conf["repo_url"], str(self.repo)],
                               env=self.env, capture_output=True, text=True)
            if r.returncode:
                shutil.rmtree(self.repo, ignore_errors=True)
                raise RuntimeError(f"clone failed: {r.stderr.strip()}")
        self.git("fetch", "--prune", "--quiet", "origin", "+refs/heads/*:refs/heads/*")

    def branches(self):
        fmt = "%(refname:lstrip=2)%00%(objectname)%00%(committerdate:unix)%00%(subject)%00%(authorname)"
        out = []
        for line in self.git("for-each-ref", f"--format={fmt}", "refs/heads").splitlines():
            name, sha, ts, subject, author = line.split("\0")
            out.append({"branch": name, "sha": sha, "ts": int(ts), "subject": subject, "author": author})
        return out

    @staticmethod
    def folder(branch):
        name = re.sub(r"[^A-Za-z0-9._-]+", "--", branch).strip(".-") or "branch"
        return f"b--{name}" if name in RESERVED else name

    def product_entry(self, sha, slug):
        """The page a product's mocks open on: index.html when it has one, else stories.html."""
        for page in ("index.html", "stories.html"):
            path = f"products/{slug}/mocks/{page}"
            if self._exists(sha, path):
                return path
        return None

    def _exists(self, sha, path):
        r = subprocess.run(["git", "--git-dir", str(self.repo), "cat-file", "-e", f"{sha}:{path}"],
                           env=self.env, capture_output=True)
        return r.returncode == 0

    def changes(self, sha, main_sha):
        """Products the branch changes compared with main, whether shared code changed, and how far ahead it is."""
        base = self.git("merge-base", main_sha, sha, check=False).strip()
        if not base:
            return [], False, None
        names = self.git("diff", "--name-only", base, sha).splitlines()
        products = sorted({n.split("/")[1] for n in names if n.startswith("products/") and n.count("/") >= 2})
        shared = any(not n.startswith("products/") for n in names)
        ahead = int(self.git("rev-list", "--count", f"{main_sha}..{sha}").strip() or 0)
        return products, shared, ahead

    def export(self, sha, folder):
        tmp = self.root / f".tmp-{folder}"
        old = self.root / f".old-{folder}"
        dest = self.root / folder
        shutil.rmtree(tmp, ignore_errors=True)
        shutil.rmtree(old, ignore_errors=True)
        tmp.mkdir(parents=True)
        archive = subprocess.Popen(["git", "--git-dir", str(self.repo), "archive", sha],
                                   env=self.env, stdout=subprocess.PIPE)
        tar = subprocess.run(["tar", "-x", "-C", str(tmp)], stdin=archive.stdout, capture_output=True)
        archive.stdout.close()
        if archive.wait() or tar.returncode:
            shutil.rmtree(tmp, ignore_errors=True)
            raise RuntimeError(f"export of {sha[:10]} failed: {tar.stderr.decode().strip()}")
        # The root product list and persona directory are generated, not committed.
        # Older branches may lack the helpers; the folder is still served without them.
        if (tmp / "build_all.py").exists():
            r = subprocess.run(
                [sys.executable, "-c", "import build_all as b; b.write_index(); b.write_personas()"],
                cwd=tmp, capture_output=True, text=True, timeout=300,
                env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"),
            )
            if r.returncode:
                log(f"  {folder}: root index not generated: {(r.stderr or r.stdout).strip().splitlines()[-1:]}")
        if dest.exists():
            dest.rename(old)
        tmp.rename(dest)
        shutil.rmtree(old, ignore_errors=True)

    def run(self):
        self.fetch()
        state = json.loads(self.state_file.read_text()) if self.state_file.exists() else {}
        all_branches = self.branches()
        main = next((b for b in all_branches if b["branch"] == self.main), None)
        if main is None:
            raise RuntimeError(f"no {self.main} branch")
        cutoff = time.time() - self.conf["max_age_days"] * 86400
        kept = [b for b in all_branches if b["branch"] == self.main or b["ts"] >= cutoff]

        rows, new_state, folders = [], {}, set()
        for b in sorted(kept, key=lambda b: (b["branch"] != self.main, -b["ts"])):
            if b["branch"] == self.main:
                products, shared, ahead = [], False, 0
            else:
                products, shared, ahead = self.changes(b["sha"], main["sha"])
                # Merged or empty branches look exactly like main: nothing to review.
                if not ahead:
                    continue
            folder = self.folder(b["branch"])
            if folder in folders:
                log(f"skipping {b['branch']}: folder {folder} already taken")
                continue
            folders.add(folder)
            try:
                if state.get(folder) != b["sha"] or not (self.root / folder).is_dir():
                    log(f"export {b['branch']} {b['sha'][:10]} -> /{folder}/")
                    self.export(b["sha"], folder)
                new_state[folder] = b["sha"]
            except Exception as e:  # one bad branch shouldn't stop the rest
                log(f"  {b['branch']}: {e}")
                if (self.root / folder).is_dir() and folder in state:
                    new_state[folder] = state[folder]
                else:
                    folders.discard(folder)
                    continue
            rows.append({
                "branch": b["branch"],
                "folder": folder,
                "sha": b["sha"],
                "date": dt.datetime.fromtimestamp(b["ts"], dt.timezone.utc).isoformat(),
                "subject": b["subject"],
                "author": b["author"],
                "is_main": b["branch"] == self.main,
                "ahead": ahead,
                "shared": shared,
                "products": [{"slug": s, "page": self.product_entry(b["sha"], s)} for s in products],
                "github": f"{self.conf['github_url']}/tree/{b['branch']}",
            })

        for entry in self.root.iterdir():
            if entry.is_dir() and entry.name not in folders:
                log(f"remove /{entry.name}/")
                shutil.rmtree(entry, ignore_errors=True)

        main_products = sorted(p.name for p in (self.root / self.folder(self.main) / "products").iterdir()
                               if p.is_dir()) if (self.root / self.folder(self.main) / "products").is_dir() else []
        payload = {
            "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
            "max_age_days": self.conf["max_age_days"],
            "github": self.conf["github_url"],
            "main_products": [{"slug": s, "page": self.product_entry(main["sha"], s)} for s in main_products],
            "branches": rows,
        }
        # branches.js is the same data for the pages, loaded with a <script> tag so they
        # work where fetch() is blocked; branches.json is for scripts and curl.
        text = json.dumps(payload, indent=1)
        for name, body in (("branches.json", text), ("branches.js", f"window.UF_MOCKS = {text};\n")):
            tmp = self.root / f".{name}.tmp"
            tmp.write_text(body)
            tmp.replace(self.root / name)
        tmp_state = self.state_file.with_suffix(".tmp")
        tmp_state.write_text(json.dumps(new_state, indent=1))
        tmp_state.replace(self.state_file)
        log(f"serving {len(rows)} branches")


def main():
    conf = json.loads(CONFIG.read_text())
    try:
        Sync(conf).run()
    except Exception as e:
        log(f"uf-mocks-sync failed: {e}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
