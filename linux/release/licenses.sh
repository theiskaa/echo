#!/bin/bash
# licenses.sh <processor>...: the licences of everything that is in the program for these, on standard output: they ask
# to be passed on with it.
set -euo pipefail

title() { printf '\n\n======== %s\n\n' "$1"; }

cat ../LICENSE

title "What is built into Echo for Omarchy, each under its own licence"

ffmpeg=$(cat /ffmpeg/source/RELEASE)
title "FFmpeg $ffmpeg, https://ffmpeg.org/releases/ffmpeg-$ffmpeg.tar.xz, unchanged, under the LGPL 2.1 or later"
echo "Its source is beside this download at https://github.com/theiskaa/echo/releases, and linux/release/Dockerfile there"
echo "builds Echo with it, or with another in its place."
echo
cat /ffmpeg/source/COPYING.LGPLv2.1

title "nv-codec-headers"
sed -n '1,/\*\//p' /ffmpeg/headers/include/ffnvcodec/nvEncodeAPI.h

title "PipeWire's headers, https://pipewire.org, under the MIT licence: what Debian says of all of PipeWire"
cat /usr/share/doc/libspa-0.2-dev/copyright

title "Hyprland's lock notify protocol, https://github.com/hyprwm/hyprland-protocols"
sed -n '/<copyright>/,/<\/copyright>/p' protocols/hyprland-lock-notify-v1.xml | sed '1d;$d'

rust=$(rustc --print sysroot)/share/doc/rust
title "Rust's standard library, MIT OR Apache-2.0"
sed 's/<[^>]*>//g' "$rust/COPYRIGHT-library.html" | cat -s
title "Apache-2.0, for what names it below and has no text of its own"
cat "$rust/licenses/Apache-2.0.txt"

cargo metadata --locked --format-version 1 $(printf -- '--filter-platform %s-unknown-linux-gnu ' "$@") \
  | jq -r '.packages[] | select(.source != null) | [.name, .version, .license // "", .manifest_path] | @tsv' \
  | sort \
  | while IFS=$'\t' read -r name version license manifest; do
    title "$name $version, $license"
    find "$(dirname "$manifest")" -maxdepth 1 -type f \( -iname 'licen[sc]e*' -o -iname 'copying*' -o -iname 'notice*' \) \
      | sort | xargs -r -d '\n' cat
  done
