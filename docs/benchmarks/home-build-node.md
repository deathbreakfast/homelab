# Home build node benchmark plan

The question: how much swarm work does the EPYC server (forge-01) do with 4 build slots,
cold and warm, compared with the AWS c7a boxes it replaces, the Zen 4/Zen 5 instances from
the build-node study, and the desktop (the i7-11700KF)?

The workload and commits are the ones the AWS build-node study used (uf-live-cloud-lab
`workstation/reports/build-node-sim-20261202/` and `build-node-sim-2-20261203/`), so every
number here lines up with a row there. The harness is that study's scripts (`bns-run.sh`,
`bns-round.sh`, `bns-worker.sh`, `bns-kbuild.sh`), installed by the `bench` role, plus
`home-bench.sh`, which strings them into the blocks below.

- Job: the swarm's full test job, `tachyon-ci --scope full`.
- Repos and commits: Magnon `0c4df935` → `0dbc3a7c`, Polaron `07ae177` → `9bae891`, Valence `22af989` → `f4a9d34`.
- Cold: empty target. Warm: the same worktree moved to the next commit, on the cold run's target (how a swarm box runs its next task).
- Each worker: its own systemd scope with a hard memory cap (44 GiB) and no swap, pinned to whole cores.
- Nothing else running: `make swarm ACTION=stop` first (the driver refuses to start while swarm containers run).

## Blocks

| Block | What | Time | Compare against |
|---|---|---|---|
| H0 | lscpu, DIMMs, drives; Linux 6.6 defconfig build on 8 cores and on all cores; fio (sequential, random 70/30, 100 GiB sustained) on `/srv/tachyon` | ~45 min | Block D kernel build: Cascade Lake 192.4 s, Zen 4 153.5 s, Zen 5 105.1 s (8 cores) |
| H1 | One worker, 8 cores, 44 GiB: Magnon, Polaron, Valence cold + warm; Magnon e2e server startup on 1 idle core | ~3 h | Block D per-worker table; c7a swarm 14-day medians (1 BE) |
| H2 | Four workers at once (the 4-slot layout): Magnon, Polaron, Valence ×2, cold then warm, cores split evenly (max 8 each) | ~2 h | Block A/C 4-worker rounds; the 4-box AWS fleet (2.75 BE average load, 4 peak) |
| H3 | LAN sccache: Polaron cold with an empty cache, then a fresh target with the warm cache; hit rate | ~1.5 h | AWS S3 sccache: site build 6.5 → 1.7 min, 1,409/1,409 hits |
| H4 | The real swarm on 4 tokens for a week | 7 days | `swarm.db` `jobs`/`step_metrics` filtered `ci_scope='full'` by `hardware_id`; Health › "Test performance by box" |
| L1 | The desktop on its new Ubuntu, before the swarm starts there: Polaron + Valence cold + warm, `-j 4`, nothing else running | ~2 h | Gives "this machine" a controlled number (today only mixed swarm averages exist) |

Run them:

```bash
make bench HOST=forge-01 BLOCK=H0      # then H1, H2, H3 (or BLOCK=all, ~7 h)
make bench HOST=forge-01 BLOCK=fetch   # copies results to ./bench-results/forge-01/
```

L1 on the desktop (Ubuntu, after step 5 of the "Desktop" tab), from `~/unified-field`, once, with nothing else building:

```bash
S=~/unified-field/uf-live-cloud-lab/workstation/reports/build-node-sim-2-20261203/scripts
mkdir -p ~/bns-laptop && cd ~/bns-laptop
$S/bns-round.sh polaron polaron "polaron 07ae177 9bae891 2 --repo $HOME/unified-field/L3-zone-products/polaron --root $HOME/bns-laptop/w --jobs 4 --mem 20"
$S/bns-round.sh valence valence "valence 22af989 f4a9d34 2 --repo $HOME/unified-field/L0-upstream-cores/valence --root $HOME/bns-laptop/w --jobs 4 --mem 20"
```

## Comparison table (fill in from the runs)

Minutes, `tachyon-ci --scope full`, one worker on 8 cores unless noted. AWS columns are copied
from the build-node study; the desktop's current figure is the mixed swarm average.

| Job | Cascade Lake 8c (m5d) | Zen 4 8c (c7a/r7a) | Zen 5 8c (m8a) | forge-01 8c | forge-01, 4 at once | Laptop (i7-11700KF, WSL) |
|---|---|---|---|---|---|---|
| Kernel build (s) | 192.4 | 153.5 | 105.1 | | — | |
| Polaron cold / warm | 35.0 / 13.7 | 28.0 / 11.5 | 21.7 / 9.1 | | | |
| Magnon cold / warm | 36.0 / 24.0 ¹ | 38.7 / 28.7 | 25.7 / 18.7 | | | |
| Valence cold / warm | 19.7 / 14.4 ² | — | — | | | |
| Magnon e2e startup, 1 core (s) | 308 | 205 | 128 | | — | |
| Swarm job average (all repos, mixed) | — | 11.9–13.4 ³ | — | | | 23.7 ³ |
| Per-worker speed (BE, c7a = 1.0) | 0.75 | 1.0 | 1.1–1.3 | | | |

¹ e2e lane failed on Cascade Lake (server start over 300 s), so this is cargo lanes only.
² From Block A (4 workers sharing drives), not a lone worker.
³ `swarm.db`, 2026-11-30 to 12-16, mixed scopes and cache states: a rough figure only.

sccache (H3): cold with empty cache ___ min → fresh target, warm cache ___ min, hit rate ___ %
(AWS S3 reference: 6.5 → 1.7 min on the site build).

Throughput (H2): ___ jobs/hour at 4 slots vs ___ for 4 × c7a.

## What the results decide

- `tachyon_build_slots` for forge-01 (4 planned) and forge-02 (1 planned), and `heavy_job_tokens`.
- `CARGO_BUILD_JOBS` per slot (the AWS boxes used 4; Magnon's prebuild wants MemAvailable ÷ 5 GiB).
- Whether the shared LAN cache earns its keep before the NAS exists, which decides whether
  wiring `RUSTC_WRAPPER=sccache` into swarm 0.2's job containers is worth doing (0.2 ships
  sccache in the image but nothing turns it on yet).
- Whether one drive is enough or the second NVMe should go in now (Block A found 4 workers per
  drive fine; endurance is the real limit: about 3.4–7.9 TiB written a day across the fleet).

Write the finished report to uf-live-cloud-lab `workstation/reports/home-build-node-<date>/`
(README, matrix.tsv, runs/) like the earlier phases.
