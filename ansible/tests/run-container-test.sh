#!/usr/bin/env bash
# Start the test containers, run the test playbook twice, check the second run changed nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
PB="../.venv/bin/ansible-playbook -i inventory/hosts.yml -i tests/containers.yml tests/container-test.yml"
for v in 2604 2404; do
  docker rm -f homelab-test-$v >/dev/null 2>&1 || true
  docker run -d --name homelab-test-$v "ubuntu:${v:0:2}.${v:2:2}" sleep infinity >/dev/null
  docker exec homelab-test-$v bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq python3 sudo >/dev/null'
  docker exec homelab-test-$v useradd -m -s /bin/bash seanorourke 2>/dev/null || true
done
echo "== pass 1"; $PB | tail -6
echo "== pass 2 (must be changed=0)"; out=$($PB); echo "$out" | tail -6
if echo "$out" | grep -E '^ct-' | grep -vq 'changed=0'; then echo "NOT IDEMPOTENT"; echo "$out" | grep -B2 -E '^changed:' | head -40; exit 1; fi
[[ ${KEEP:-} ]] || docker rm -f homelab-test-2604 homelab-test-2404 >/dev/null
echo "idempotent on 26.04 and 24.04"
