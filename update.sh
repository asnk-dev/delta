#!/usr/bin/env bash
set -euo pipefail

sources_file=${1:-sources.json}
api_url=https://delta.dev/api/releases/stable
temp_file=

fail() {
  printf 'update: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [[ -n $temp_file ]]; then
    rm -f -- "$temp_file"
  fi
}
trap cleanup EXIT

printf 'Checking the latest stable Delta release.\n' >&2
latest=$(curl --fail --silent --show-error \
  "$api_url/latest/asset?asset=delta&os=linux&arch=x86_64") \
  || fail 'Cannot fetch the latest release metadata.'
version=$(jq -er '.version | select(type == "string" and length > 0)' <<< "$latest") \
  || fail 'The latest release metadata has no valid version.'

if [[ -e $sources_file ]]; then
  current_version=$(jq -er '.version | select(type == "string" and length > 0)' "$sources_file") \
    || fail "Cannot read the version from $sources_file."
  if [[ $current_version == "$version" ]]; then
    exit 0
  fi
fi

version_uri=$(jq -rn --arg version "$version" '$version | @uri')
urls=()
hashes=()
for arch in x86_64 aarch64; do
  printf 'Fetching Delta %s for %s-linux.\n' "$version" "$arch" >&2
  metadata=$(curl --fail --silent --show-error \
    "$api_url/$version_uri/asset?asset=delta&os=linux&arch=$arch") \
    || fail "Cannot fetch the $arch release metadata."
  url=$(jq -er --arg version "$version" \
    'select(.version == $version) | .url | select(type == "string" and length > 0)' \
    <<< "$metadata") \
    || fail "The $arch release metadata has a different version or no valid URL."
  prefetch=$(nix store prefetch-file --json \
    --name "delta-linux-$arch-$version.tar.gz" "$url") \
    || fail "Cannot download Delta $version for $arch-linux."
  hash=$(jq -er '.hash | select(type == "string" and length > 0)' <<< "$prefetch") \
    || fail "The $arch download returned no valid hash."
  urls+=("$url")
  hashes+=("$hash")
done

temp_file=$(mktemp "$(dirname -- "$sources_file")/.sources.json.XXXXXX") \
  || fail "Cannot create a temporary file beside $sources_file."
jq -n \
  --arg version "$version" \
  --arg x86_url "${urls[0]}" \
  --arg x86_hash "${hashes[0]}" \
  --arg arm_url "${urls[1]}" \
  --arg arm_hash "${hashes[1]}" \
  '{
    version: $version,
    systems: {
      "x86_64-linux": {url: $x86_url, hash: $x86_hash},
      "aarch64-linux": {url: $arm_url, hash: $arm_hash}
    }
  }' > "$temp_file" \
  || fail 'Cannot generate the sources JSON.'
mv -- "$temp_file" "$sources_file" \
  || fail "Cannot replace $sources_file."
temp_file=
printf '%s\n' "$version"
