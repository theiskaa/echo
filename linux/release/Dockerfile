# Echo's download for Omarchy, made on any computer that runs Docker: `build.sh` runs this. It holds the program built
# for each kind of processor Omarchy runs on: x86_64 (Intel and AMD) and aarch64 (Apple's, and other ARM).
#
# FFmpeg is linked in, with only the decoder and the encoder Echo uses. Omarchy's own changes its version with the
# system, and a program linked to it would stop starting at the next one. It is under the LGPL: this file and FFmpeg's
# source, which every release has beside the download, are all it takes to put another in.
#
# PipeWire and Opus are the system's own when Echo runs: Omarchy has both, and theirs keep working with a program that
# was built with an earlier one.
FROM rust:1.100.1-trixie@sha256:d8efef4176c256ac3b3a94cb964ce570e37906df5a818b4e8a0993a886b5932f AS build
ENV PROCESSORS="x86_64 aarch64"
RUN dpkg --add-architecture amd64 \
  && dpkg --add-architecture arm64 \
  && apt-get update \
  && apt-get install -y --no-install-recommends nasm jq pkgconf libwayland-bin wayland-protocols \
    gcc-x86-64-linux-gnu libc6-dev:amd64 libwayland-dev:amd64 libxkbcommon-dev:amd64 \
    libpipewire-0.3-dev:amd64 libopus-dev:amd64 \
    gcc-aarch64-linux-gnu libc6-dev:arm64 libwayland-dev:arm64 libxkbcommon-dev:arm64 \
    libpipewire-0.3-dev:arm64 libopus-dev:arm64 \
  && for processor in $PROCESSORS; do rustup target add "$processor-unknown-linux-gnu" || exit; done

WORKDIR /ffmpeg
# Newer headers would ask for a newer NVIDIA driver. These ask for 530.41 (2023) or later.
ADD --checksum=sha256:62b30ab37e4e9be0d0c5b37b8fee4b094e38e570984d56e1135a6b6c2c164c9f \
  https://github.com/FFmpeg/nv-codec-headers/releases/download/n12.1.14.0/nv-codec-headers-12.1.14.0.tar.gz headers.tar.gz
# Its signature was checked against FFmpeg's release key, FCF9 86EA 15E6 E293 A564 4F10 B432 2F04 D676 58D8.
ADD --checksum=sha256:ca9648b3add91f598ae8fecdddc18d8e58adc210efff22fd14a3ed39664aa7da \
  https://ffmpeg.org/releases/ffmpeg-9.0.3.tar.xz ffmpeg.tar.xz
RUN mkdir headers source \
  && tar xf headers.tar.gz -C headers --strip-components 1 \
  && tar xf ffmpeg.tar.xz -C source --strip-components 1 \
  && for processor in $PROCESSORS; do \
    make -C headers install PREFIX="/ffmpeg/$processor" \
      && mkdir "build-$processor" \
      && (cd "build-$processor" \
        && PKG_CONFIG_PATH="/ffmpeg/$processor/lib/pkgconfig" ../source/configure --prefix="/ffmpeg/$processor" \
          --pkg-config=pkg-config --enable-cross-compile --cross-prefix="$processor-linux-gnu-" --arch="$processor" \
          --target-os=linux --enable-pic --disable-programs --disable-doc --disable-autodetect --disable-everything \
          --disable-avdevice --disable-avfilter --disable-avformat --disable-swresample \
          --enable-ffnvcodec --enable-nvenc --enable-encoder=hevc_nvenc --enable-decoder=hevc \
        && make -j"$(nproc)" install) \
      || exit; \
  done

WORKDIR /echo/linux
COPY . /echo
ENV CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=x86_64-linux-gnu-gcc \
  CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc \
  PKG_CONFIG_ALLOW_CROSS=1 LIBAVCODEC_STATIC=1 LIBAVUTIL_STATIC=1 LIBSWSCALE_STATIC=1
# No target folder is kept for the next build: cargo goes by file times, and could take another checkout's as its own.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
  for processor in $PROCESSORS; do \
    TARGET_CC="$processor-linux-gnu-gcc" TARGET_AR="$processor-linux-gnu-ar" \
      PKG_CONFIG_LIBDIR="/ffmpeg/$processor/lib/pkgconfig:/usr/lib/$processor-linux-gnu/pkgconfig:/usr/share/pkgconfig" \
      cargo build --locked --release --target "$processor-unknown-linux-gnu" || exit; \
  done \
  && release/pack.sh /out $PROCESSORS

FROM scratch
COPY --from=build /out /
