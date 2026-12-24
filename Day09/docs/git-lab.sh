#!/usr/bin/env bash
# Disposable repository: perform an actual conflict without modifying past practice history.
set -eu
ROOT=$(mktemp -d)
trap 'rm -rf "$ROOT"' EXIT
cd "$ROOT"
git init -q -b main
git config user.name 'Practice lab'
git config user.email 'practice@example.invalid'
printf 'cooldown=0.5\n' > config.txt
git add config.txt; git commit -qm 'base: network settings'
git switch -qc feature/network
printf 'cooldown=1.0\n' > config.txt
git commit -qam 'feat: client dash interval'
printf 'server validation\n' > server.txt; git add server.txt; git commit -qm 'feat: server validation'
git switch -q main
printf 'cooldown=0.8\n' > config.txt; git commit -qam 'fix: adjust baseline cooldown'
git switch -q feature/network
if git merge main; then echo 'Expected conflict missing'; exit 1; fi
git status --short
printf 'cooldown=1.0\n' > config.txt; git add config.txt; git commit -qm 'merge: resolve cooldown using server policy'
git switch -q main; git merge --ff-only feature/network
printf 'build/\n' > .gitignore; git check-ignore -v build/game.exe
git lfs install --local; git lfs track '*.bin'; printf 'LFS test asset\n' > dummy.bin; git add .gitattributes dummy.bin .gitignore; git commit -qm 'chore: configure LFS'
git lfs ls-files; git lfs fsck; git log --oneline --graph --all
# Local clone verifies the real file can be restored from local LFS storage.
git clone -q . "$ROOT/clean"; git -C "$ROOT/clean" lfs install --local; git -C "$ROOT/clean" lfs pull; cmp dummy.bin "$ROOT/clean/dummy.bin"; echo 'PASS: merge, ignore, local LFS and clean clone'
