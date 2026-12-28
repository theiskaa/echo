#!/bin/bash
# pack.sh <program> <folder>: the download and FFmpeg's source, in that folder. The Dockerfile runs it, so that they are
# the same whatever computer they are made on: a Mac's own tar puts in what Linux's warns about, file by file.
set -euo pipefail

version=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml | head -1)
name=Echo-$version-omarchy-x86_64
put=$(mktemp -d)/$name
mkdir -p "$put" "$2"
cp -R omarchy/. "$put/"
rm "$put/README.md"
install -m755 "$1" "$put/echo-linux"
release/licenses.sh > "$put/LICENSES.txt"
printf '%s\n' "$version" > "$put/version"
tar -C "${put%/*}" --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -c "$name" | gzip -9n > "$2/$name.tar.gz"
cp /ffmpeg/ffmpeg.tar.xz "$2/Echo-$version-omarchy-ffmpeg-source.tar.xz"
