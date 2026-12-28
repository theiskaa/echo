//! This computer's displays, as the compositor lists them over Wayland.

use anyhow::{Context, Result};
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_output, wl_registry};
use wayland_client::{Connection, Dispatch, QueueHandle, WEnum, delegate_noop};
use wayland_protocols::xdg::xdg_output::zv1::client::{zxdg_output_manager_v1, zxdg_output_v1};

/// One display: its number in the compositor's registry, its name, and its size in pixels and in points.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Display {
    pub id: u32,
    pub name: String,
    pub pixels: (u32, u32),
    pub points: (u32, u32),
}

#[derive(Default)]
struct Listing {
    displays: Vec<Display>,
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Listing {
    fn event(
        _: &mut Self,
        _: &wl_registry::WlRegistry,
        _: wl_registry::Event,
        _: &GlobalListContents,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}

// Each output's data is its place in `displays`.
impl Dispatch<wl_output::WlOutput, usize> for Listing {
    fn event(
        listing: &mut Self,
        _: &wl_output::WlOutput,
        event: wl_output::Event,
        at: &usize,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        let display = &mut listing.displays[*at];
        match event {
            wl_output::Event::Mode { flags, width, height, .. } => {
                let current = matches!(flags, WEnum::Value(mode) if mode.contains(wl_output::Mode::Current));
                if current {
                    display.pixels = (width.max(0) as u32, height.max(0) as u32);
                }
            }
            wl_output::Event::Name { name } => display.name = name,
            _ => {}
        }
    }
}

impl Dispatch<zxdg_output_v1::ZxdgOutputV1, usize> for Listing {
    fn event(
        listing: &mut Self,
        _: &zxdg_output_v1::ZxdgOutputV1,
        event: zxdg_output_v1::Event,
        at: &usize,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let zxdg_output_v1::Event::LogicalSize { width, height } = event {
            listing.displays[*at].points = (width.max(0) as u32, height.max(0) as u32);
        }
    }
}

delegate_noop!(Listing: ignore zxdg_output_manager_v1::ZxdgOutputManagerV1);

/// Lists the displays now. A display's size in points is its size in pixels when the compositor doesn't say.
pub fn displays() -> Result<Vec<Display>> {
    let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
    let (globals, mut queue) = registry_queue_init::<Listing>(&connection).context("reading the compositor's globals")?;
    let handle = queue.handle();
    let mut listing = Listing::default();

    let outputs: Vec<(u32, u32)> = globals.contents().with_list(|list| {
        list.iter()
            .filter(|global| global.interface == "wl_output")
            .map(|global| (global.name, global.version))
            .collect()
    });
    let manager: Option<zxdg_output_manager_v1::ZxdgOutputManagerV1> = globals.bind(&handle, 1..=3, ()).ok();
    for (at, (name, version)) in outputs.into_iter().enumerate() {
        listing.displays.push(Display {
            id: name,
            name: String::new(),
            pixels: (0, 0),
            points: (0, 0),
        });
        let output: wl_output::WlOutput = globals.registry().bind(name, version.min(4), &handle, at);
        if let Some(manager) = &manager {
            manager.get_xdg_output(&output, &handle, at);
        }
    }
    queue.roundtrip(&mut listing).context("asking the compositor for its displays")?;

    for display in &mut listing.displays {
        if display.points == (0, 0) {
            display.points = display.pixels;
        }
        if display.name.is_empty() {
            display.name = format!("Display {}", display.id);
        }
    }
    listing.displays.retain(|display| display.pixels.0 > 0 && display.pixels.1 > 0);
    Ok(listing.displays)
}
