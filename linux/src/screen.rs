//! This computer's displays, and whether it is locked, as the compositor tells of them over Wayland: once as a
//! session begins, then at each change, with nothing asked in between.

use crate::lock_notify::hyprland_lock_notification_v1::{self, HyprlandLockNotificationV1};
use crate::lock_notify::hyprland_lock_notifier_v1::HyprlandLockNotifierV1;
use crate::upright::seen;
use anyhow::{Context, Result};
use rustix::event::{PollFd, PollFlags, Timespec, poll};
use std::collections::BTreeMap;
use std::os::fd::{AsFd, OwnedFd};
use tokio::io::Interest;
use tokio::io::unix::AsyncFd;
use wayland_client::globals::{GlobalList, GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_output, wl_registry};
use wayland_client::{Connection, Dispatch, EventQueue, QueueHandle, WEnum, delegate_noop};
use wayland_protocols::xdg::xdg_output::zv1::client::{zxdg_output_manager_v1, zxdg_output_v1};

/// One display: its number in the compositor's registry, its name, its size in pixels and in points as a person sees
/// it, and how its panel is turned to show that.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Display {
    pub id: u32,
    pub name: String,
    pub pixels: (u32, u32),
    pub points: (u32, u32),
    pub transform: wl_output::Transform,
}

/// The compositor's own handle on the display numbered `id`, if it still has it. The compositor's events are read
/// first, as the display may have come only now.
pub fn output<State>(
    globals: &GlobalList,
    id: u32,
    queue: &mut EventQueue<State>,
    state: &mut State,
) -> Result<Option<wl_output::WlOutput>>
where
    State: Dispatch<wl_output::WlOutput, ()> + 'static,
{
    queue.roundtrip(state).context("asking the compositor for its displays")?;
    let version = globals.contents().with_list(|list| {
        list.iter().find(|global| global.name == id && global.interface == "wl_output").map(|global| global.version)
    });
    Ok(version.map(|version| globals.registry().bind(id, version.min(4), &queue.handle(), ())))
}

/// The displays and the lock, followed for as long as this is held.
pub struct Screens {
    connection: Connection,
    queue: EventQueue<Told>,
    told: Told,
}

impl Screens {
    /// Lists the displays now, and learns whether this computer is locked.
    pub fn open() -> Result<Self> {
        let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
        let (globals, mut queue) =
            registry_queue_init::<Told>(&connection).context("reading the compositor's globals")?;
        let handle = queue.handle();
        let mut told = Told { sizes: globals.bind(&handle, 1..=3, ()).ok(), ..Told::default() };
        for global in globals.contents().clone_list() {
            if global.interface == "wl_output" {
                told.follow(globals.registry(), global.name, global.version, &handle);
            }
        }
        // Only Hyprland tells of its lock; on another compositor this computer never counts as locked.
        if let Ok(notifier) = globals.bind::<HyprlandLockNotifierV1, _, _>(&handle, 1..=1, ()) {
            notifier.get_lock_notification(&handle, ());
        }
        queue.roundtrip(&mut told).context("asking the compositor for its displays")?;
        Ok(Self { connection, queue, told })
    }

    /// The displays there are, in the compositor's order. A display's size in points is its size in pixels when the
    /// compositor doesn't say.
    pub fn displays(&self) -> Vec<Display> {
        self.told.displays.values().filter(|display| display.pixels != (0, 0)).map(Told::seen).collect()
    }

    pub fn is_locked(&self) -> bool {
        self.told.is_locked
    }

    /// Waits until a display came, went or changed, or this computer was locked or unlocked.
    pub async fn changed(&mut self) -> Result<()> {
        let socket: OwnedFd = self.connection.as_fd().try_clone_to_owned()?;
        // Safe: the socket is this one's own, and stays open until it is dropped.
        let socket = unsafe { AsyncFd::register_with_interest(socket, Interest::READABLE) }?;
        let before = (self.displays(), self.is_locked());
        loop {
            self.queue.dispatch_pending(&mut self.told).context("reading the compositor's events")?;
            self.queue.flush().context("writing to the compositor")?;
            if (self.displays(), self.is_locked()) != before {
                return Ok(());
            }
            let mut ready = socket.readable().await?;
            // The socket is asked itself, as `read` doesn't say when nothing is left. Left marked as ready, it would be
            // read in a loop that never pauses, and this task could not be ended.
            let mut now = [PollFd::new(&socket, PollFlags::IN)];
            if poll(&mut now, Some(&Timespec::default())) == Ok(0) {
                ready.clear_ready();
            } else if let Some(reading) = self.queue.prepare_read() {
                reading.read().context("reading from the compositor")?;
            }
        }
    }
}

/// What the compositor has told so far.
#[derive(Default)]
struct Told {
    // Each as its panel is, not yet as a person sees it, by its number: numbers go up as displays come.
    displays: BTreeMap<u32, Display>,
    is_locked: bool,
    sizes: Option<zxdg_output_manager_v1::ZxdgOutputManagerV1>,
}

impl Told {
    fn follow(&mut self, registry: &wl_registry::WlRegistry, id: u32, version: u32, handle: &QueueHandle<Self>) {
        let transform = wl_output::Transform::Normal;
        self.displays.insert(id, Display { id, name: String::new(), pixels: (0, 0), points: (0, 0), transform });
        let output: wl_output::WlOutput = registry.bind(id, version.min(4), handle, id);
        if let Some(sizes) = &self.sizes {
            sizes.get_xdg_output(&output, handle, id);
        }
    }

    // A display as a person sees it, from what was told of its panel.
    fn seen(panel: &Display) -> Display {
        let mut display = panel.clone();
        display.pixels = seen(display.pixels, display.transform);
        if display.points == (0, 0) {
            display.points = display.pixels;
        }
        if display.name.is_empty() {
            display.name = format!("Display {}", display.id);
        }
        display
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Told {
    fn event(
        told: &mut Self,
        registry: &wl_registry::WlRegistry,
        event: wl_registry::Event,
        _: &GlobalListContents,
        _: &Connection,
        handle: &QueueHandle<Self>,
    ) {
        match event {
            wl_registry::Event::Global { name, interface, version } if interface == "wl_output" => {
                told.follow(registry, name, version, handle);
            }
            wl_registry::Event::GlobalRemove { name } => {
                told.displays.remove(&name);
            }
            _ => {}
        }
    }
}

// Each output's data is its number.
impl Dispatch<wl_output::WlOutput, u32> for Told {
    fn event(
        told: &mut Self,
        _: &wl_output::WlOutput,
        event: wl_output::Event,
        id: &u32,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        let Some(display) = told.displays.get_mut(id) else {
            return;
        };
        match event {
            wl_output::Event::Mode { flags: WEnum::Value(mode), width, height, .. }
                if mode.contains(wl_output::Mode::Current) =>
            {
                display.pixels = (width.max(0) as u32, height.max(0) as u32);
            }
            wl_output::Event::Geometry { transform: WEnum::Value(transform), .. } => display.transform = transform,
            wl_output::Event::Name { name } => display.name = name,
            _ => {}
        }
    }
}

impl Dispatch<zxdg_output_v1::ZxdgOutputV1, u32> for Told {
    fn event(
        told: &mut Self,
        _: &zxdg_output_v1::ZxdgOutputV1,
        event: zxdg_output_v1::Event,
        id: &u32,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let (Some(display), zxdg_output_v1::Event::LogicalSize { width, height }) =
            (told.displays.get_mut(id), event)
        {
            display.points = (width.max(0) as u32, height.max(0) as u32);
        }
    }
}

impl Dispatch<HyprlandLockNotificationV1, ()> for Told {
    fn event(
        told: &mut Self,
        _: &HyprlandLockNotificationV1,
        event: hyprland_lock_notification_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        told.is_locked = matches!(event, hyprland_lock_notification_v1::Event::Locked);
    }
}

delegate_noop!(Told: ignore zxdg_output_manager_v1::ZxdgOutputManagerV1);
delegate_noop!(Told: ignore HyprlandLockNotifierV1);

#[cfg(test)]
mod tests {
    use super::{Display, Told};
    use wayland_client::protocol::wl_output::Transform;

    #[test]
    fn a_display_is_listed_as_a_person_sees_it_with_a_size_in_points_and_a_name() {
        let pixels = (1920, 1080);
        let panel = Display { id: 7, name: String::new(), pixels, points: (0, 0), transform: Transform::_90 };
        let (pixels, points, name) = ((1080, 1920), (1080, 1920), "Display 7".to_owned());
        assert_eq!(Told::seen(&panel), Display { pixels, points, name, ..panel });
    }
}
