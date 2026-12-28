#!/bin/bash
# pack.sh <folder> <processor>...: the download and FFmpeg's source, in that folder. The Dockerfile runs it, so they are
# the same whatever computer they are made on: a Mac's own tar puts in what Linux's warns about, file by file.
set -euo pipefail

out=$1
shift
version=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml | head -1)
name=Echo-$version-omarchy
put=$(mktemp -d)/$name
mkdir -p "$put" "$out"
cp -R omarchy/. "$put/"
rm "$put/README.md"
for processor; do
  install -m755 "target/$processor-unknown-linux-gnu/release/echo-linux" "$put/echo-linux-$processor"
done
release/licenses.sh "$@" > "$put/LICENSES.txt"
printf '%s\n' "$version" > "$put/version"
tar -C "${put%/*}" --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -c "$name" | gzip -9n > "$out/$name.tar.gz"
cp /ffmpeg/ffmpeg.tar.xz "$out/$name-ffmpeg-source.tar.xz"
