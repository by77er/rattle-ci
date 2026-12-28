#!/usr/bin/env bash
set -euo pipefail

case "$MODE" in
  prove|prechecked|antt) ;;
  *) echo "::error::Expected mode prove, prechecked or antt"; exit 1 ;;
esac
if [[ $(uname -sm) != 'Linux x86_64' ]] || ! grep -qw avx2 /proc/cpuinfo; then
  echo "::error::Rattle needs x86-64 Linux with AVX2"
  exit 1
fi

# Change the source, tools and optional upstream proofs together.
revision=3237c1496bb7566637d2bacf51c67d8c984d4e56
release="https://github.com/suryarajendhran/rattle-builds/releases/download/rattle-${revision:0:9}"
tools=rattle-x86_64-unknown-linux-musl
tools_sha=509ed75e6e466a3a7220822d75ddd119bac5bd3feea1ca69dd84c620b00d9859
checked_sha=5e7eba556b6e8ea40790132df99c77328b25a58ea0beb02f2bbf1f9613d0f785

# MODULE.bazel resolves Rattle relative to the caller's checkout.
root="$(dirname "$GITHUB_WORKSPACE")/ext/rattle"
mkdir -p "$(dirname "$root")"
mkdir "$root" || { echo "::error::Need a fresh directory at $root"; exit 1; }
git init -q "$root"
git -C "$root" fetch --no-tags --depth=1 https://github.com/anthropics/rattle.git "$revision"
git -C "$root" checkout --quiet --detach "$revision"

build="$root/rattle/build"
mkdir -p "$build"
archive=$(mktemp "$RUNNER_TEMP/rattle.XXXXXXXX")
trap 'rm -f "$archive"' EXIT
download() {
  curl --proto '=https' --fail --silent --show-error --location --retry 3 \
    --output "$archive" "$release/$1.tar.gz"
  echo "$2  $archive" | sha256sum --check --strict
}

download "$tools" "$tools_sha"
tar -xzf "$archive" -C "$build" --strip-components=1 "$tools/rattle" "$tools/antt"
chmod 755 "$build/rattle" "$build/antt"

if [[ $MODE == prechecked ]]; then
  download checked "$checked_sha"
  tar -xzf "$archive" -C "$build" checked
fi

echo "$build" >> "$GITHUB_PATH"
{
  echo "RATTLE=$root/rattle"
  echo "ANTT=$build/antt"
  echo "ANTT_HOME=$root/antt"
} >> "$GITHUB_ENV"
