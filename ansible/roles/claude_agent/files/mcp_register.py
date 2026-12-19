#!/usr/bin/env python3
"""Put one MCP server in ~/.claude.json's user-scope mcpServers, leaving everything else
as it is. argv: name, the server as JSON, and optionally --check. Prints ok, changed or
would change. The file is rewritten atomically and kept at mode 600 (it holds Claude's
own state)."""
import json
import os
import sys
import tempfile

name, want = sys.argv[1], json.loads(sys.argv[2])
check = "--check" in sys.argv[3:]
path = os.path.expanduser("~/.claude.json")
data = {}
if os.path.exists(path):
    with open(path) as f:
        data = json.load(f)
servers = data.setdefault("mcpServers", {})
if servers.get(name) == want:
    print("ok")
    sys.exit(0)
if check:
    print("would change")
    sys.exit(0)
servers[name] = want
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".claude.json.")
with os.fdopen(fd, "w") as f:
    json.dump(data, f, indent=2)
os.chmod(tmp, 0o600)
os.replace(tmp, path)
print("changed")
