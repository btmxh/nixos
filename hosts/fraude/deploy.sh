#!/usr/bin/env bash
# Evaluates here, builds on the box, then activates with sudo on the box.
# Extra arguments go to `nix build`, e.g. --override-input.
set -euo pipefail

repo=$(realpath "$(dirname "${BASH_SOURCE[0]}")/../..")
host=${FRAUDE_HOST:-fraude}

out=$(nix build --eval-store auto --store "ssh-ng://$host" \
  --no-link --print-out-paths "$@" "$repo#systemConfigs.fraude")
[[ $out == /nix/store/*-system-manager ]] || {
  echo "unexpected build result: $out" >&2
  exit 1
}

ssh -t "$host" "sudo sh -c '$out/bin/register-profile && $out/bin/activate'"
