use std::env;
use std::path::{Path, PathBuf};
use std::process::Command;

fn main() {
    println!("cargo:rerun-if-changed=csrc/hevc_decode.c");
    println!("cargo:rerun-if-changed=csrc/hevc_encode.c");
    println!("cargo:rerun-if-changed=csrc/sound.c");
    println!("cargo:rerun-if-changed=csrc/wayland_inhibit.c");

    // 1. FFmpeg HEVC 4:4:4 low-latency decoder shim
    let ffmpeg = ["libavcodec", "libswscale", "libavutil"];

    let mut dec_build = cc::Build::new();
    dec_build.file("csrc/hevc_decode.c");
    // The sharing side's encoder shim: libswscale for the colour conversion, libavcodec's hevc_nvenc for the GPU.
    dec_build.file("csrc/hevc_encode.c");
    dec_build.flag_if_supported("-O3");
    dec_build.flag_if_supported("-Wall");
    dec_build.flag_if_supported("-Wextra");
    for library in ffmpeg {
        let headers = pkg_config::Config::new().cargo_metadata(false).probe(library);
        dec_build.includes(headers.expect("FFmpeg's development headers not found via pkg-config").include_paths);
    }
    dec_build.compile("echo_hevc_decode");
    // These come after the code that needs them: from a library linked in, the linker takes only what was asked for
    // before it.
    for library in ffmpeg {
        pkg_config::probe_library(library).expect("found a moment ago");
    }

    // 2. Sound: PipeWire's streams, and Opus, which is called as it is
    let pipewire = pkg_config::Config::new().cargo_metadata(false).atleast_version("1.4").probe("libpipewire-0.3");
    cc::Build::new()
        .file("csrc/sound.c")
        .includes(pipewire.expect("PipeWire's headers, 1.4 or later, not found via pkg-config").include_paths)
        .flag_if_supported("-O3")
        .flag_if_supported("-Wall")
        .flag_if_supported("-Wextra")
        .compile("echo_sound");
    for library in ["libpipewire-0.3", "opus"] {
        pkg_config::probe_library(library).expect("PipeWire's and Opus's development files not found via pkg-config");
    }

    // 3. Wayland keyboard-shortcuts-inhibit-unstable-v1 shim (so Hyprland/Sway/GNOME
    //    pass Super+C / Super+V / Super+W / Super+Space / Super+Tab straight to the Mac)
    let out_dir = PathBuf::from(env::var("OUT_DIR").expect("OUT_DIR not set"));
    let xml = Path::new(
        "/usr/share/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml",
    );

    let mut wl_build = cc::Build::new();
    wl_build.file("csrc/wayland_inhibit.c");
    wl_build.flag_if_supported("-O3");
    wl_build.flag_if_supported("-Wall");
    wl_build.flag_if_supported("-Wextra");

    if xml.exists()
        && let Ok(wl_client) = pkg_config::Config::new().cargo_metadata(false).probe("wayland-client")
    {
        let proto_h = out_dir.join("keyboard-shortcuts-inhibit-unstable-v1-client-protocol.h");
        let proto_c = out_dir.join("keyboard-shortcuts-inhibit-unstable-v1-client-protocol.c");

        let ok_h = Command::new("wayland-scanner")
            .args(["client-header", xml.to_str().unwrap(), proto_h.to_str().unwrap()])
            .status()
            .is_ok_and(|s| s.success());
        let ok_c = Command::new("wayland-scanner")
            .args(["private-code", xml.to_str().unwrap(), proto_c.to_str().unwrap()])
            .status()
            .is_ok_and(|s| s.success());

        if ok_h && ok_c {
            wl_build.define("ECHO_HAVE_WAYLAND_INHIBIT", "1");
            wl_build.include(&out_dir);
            wl_build.file(&proto_c);
            for path in &wl_client.include_paths {
                wl_build.include(path);
            }
        }
    }

    wl_build.compile("echo_wayland_inhibit");
    // After the code that needs it, as above.
    _ = pkg_config::probe_library("wayland-client");
}
