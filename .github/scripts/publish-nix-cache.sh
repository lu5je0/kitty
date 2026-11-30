#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
stage="$work/stage"
cache="$work/cache"
key="$work/signing-key"
branch="$NIX_CACHE_BRANCH"

(umask 077; printf '%s\n' "$NIX_CACHE_SIGNING_KEY" > "$key")
unset NIX_CACHE_SIGNING_KEY
nix copy --to "file://$stage?secret-key=$key&compression=zstd&parallel-compression=true&priority=50" "$@"
nix path-info --json --json-format 1 --recursive "$@" > "$work/paths.json"
jq -r '
  to_entries[]
  | select((.value.signatures // []) | any(startswith("cache.nixos.org-1:")) | not)
  | .key
' "$work/paths.json" > "$work/paths"

gh auth setup-git --hostname github.com
git init --quiet --initial-branch="$branch" "$cache"
git -C "$cache" remote add origin "https://github.com/$GITHUB_REPOSITORY.git"
if git -C "$cache" ls-remote --exit-code origin "refs/heads/$branch" > /dev/null; then
  git -C "$cache" fetch --depth=1 origin "refs/heads/$branch"
  git -C "$cache" switch -C "$branch" FETCH_HEAD
elif [ "$?" -ne 2 ]; then
  exit 1
fi

cp "$stage/nix-cache-info" "$cache/"
mkdir -p "$cache/nar"
while IFS= read -r path; do
  name=${path##*/}
  info="${name%%-*}.narinfo"
  nar=$(sed -n 's/^URL: //p' "$stage/$info")
  cp "$stage/$info" "$cache/"
  cp "$stage/$nar" "$cache/$nar"
done < "$work/paths"

git -C "$cache" add nix-cache-info '*.narinfo' nar/
if git -C "$cache" diff --cached --quiet; then
  exit 0
fi
git -C "$cache" -c user.name='github-actions[bot]' \
  -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
  commit -m "Cache $GITHUB_SHA"
git -C "$cache" push origin "HEAD:refs/heads/$branch"
