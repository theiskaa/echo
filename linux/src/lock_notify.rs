//! Hyprland's own protocol for telling a program that the screen was locked or unlocked, made from its description.

// The generated code looks for `wayland_client` beside it.
#![allow(clippy::single_component_path_imports)]

use self::__interfaces::*;
use wayland_client;

mod __interfaces {
    use wayland_client::backend as wayland_backend;
    wayland_scanner::generate_interfaces!("./protocols/hyprland-lock-notify-v1.xml");
}

wayland_scanner::generate_client_code!("./protocols/hyprland-lock-notify-v1.xml");
