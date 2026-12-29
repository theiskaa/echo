//! Drags of files on this computer for the device that uses it: one posted where it let files go, so that the program
//! there takes them as from a person's hand, and what one it carries out of the picture holds. Both go by a transparent
//! cover over the display, shown for a moment: it takes the press that begins the first, and is told of the second.

use crate::drop::{self, LEFT};
use crate::files::{LIST, addresses, hand_list, list};
use crate::output::output;
use crate::screen;
use anyhow::{Context, Result};
use rustix::event::{PollFd, PollFlags, Timespec, poll};
use rustix::fs::{MemfdFlags, ftruncate, memfd_create};
use std::io::pipe;
use std::os::fd::AsFd;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::{Duration, Instant};
use wayland_client::globals::{GlobalList, GlobalListContents, registry_queue_init};
use wayland_client::protocol::{
    wl_buffer::WlBuffer,
    wl_compositor::WlCompositor,
    wl_data_device::{self, WlDataDevice},
    wl_data_device_manager::{DndAction, WlDataDeviceManager},
    wl_data_offer::{self, WlDataOffer},
    wl_data_source::{self, WlDataSource},
    wl_output::WlOutput,
    wl_pointer::{self, ButtonState, WlPointer},
    wl_region::WlRegion,
    wl_registry,
    wl_seat::WlSeat,
    wl_shm::{self, WlShm},
    wl_shm_pool::WlShmPool,
    wl_surface::WlSurface,
};
use wayland_client::{Connection, Dispatch, EventQueue, QueueHandle, delegate_noop, event_created_child};
use wayland_protocols::wp::viewporter::client::{wp_viewport::WpViewport, wp_viewporter::WpViewporter};
use wayland_protocols_wlr::layer_shell::v1::client::{
    zwlr_layer_shell_v1::{Layer, ZwlrLayerShellV1},
    zwlr_layer_surface_v1::{self, Anchor, ZwlrLayerSurfaceV1},
};
use wayland_protocols_wlr::virtual_pointer::v1::client::{
    zwlr_virtual_pointer_manager_v1::ZwlrVirtualPointerManagerV1, zwlr_virtual_pointer_v1::ZwlrVirtualPointerV1,
};

/// Said beside the files, so that Echo's own window, showing another computer here, doesn't send them on to it.
pub const OURS: &str = "application/x-echo-drop";
// How long the cover has to show, and then the press or the drag to reach it. In sway each took a few milliseconds.
const SHOWS: Duration = Duration::from_millis(300);
const BEGINS: Duration = Duration::from_millis(250);
// The pointer moves aside and back, in 65,535ths of the display, so that the place there sees it come and move: two
// frames of a 60 Hz display each. Five drops into Nautilus in sway took 81 to 86 ms each, all told.
const ASIDE: u16 = 200;
const STEP: Duration = Duration::from_millis(33);
// How long the place there has to say that it takes them, and then to have read where they are. GTK 3 and Nautilus did
// both within 5 ms in sway.
const TAKES: Duration = Duration::from_millis(250);
const READS: Duration = Duration::from_secs(10);
// How long a program has to say what the drag it began holds: the cover takes the pointer meanwhile. GTK 3 and
// Nautilus took a few milliseconds in sway.
const SAYS: Duration = Duration::from_secs(1);
// What Hyprland says of its windows and displays: some 700 bytes for each window.
const WINDOWS_MOST: usize = 1 << 20;
// How long it has to say it. Not measured: without an answer, files are saved and not let go.
const ANSWERS: Duration = Duration::from_millis(300);

/// Which windows there are here and where, to tell whether what files were let go on is still there: nothing where
/// Hyprland doesn't run, and none when it doesn't say.
pub fn windows() -> Option<String> {
    if std::env::var_os("HYPRLAND_INSTANCE_SIGNATURE").is_none() {
        return Some(String::new());
    }
    let said = |of| output("hyprctl", &[of], WINDOWS_MOST, ANSWERS).ok();
    let (windows, displays) = (said("clients")?, said("monitors")?);
    Some(places(&String::from_utf8_lossy(&windows)) + &places(&String::from_utf8_lossy(&displays)))
}

// Each window by its number, without its title, which changes under a person's eyes, its place, and what is shown.
fn places(said: &str) -> String {
    let place = |line: &str| {
        let line = line.trim();
        // Windows in a group are in one place, and all but one hidden.
        let told = ["at: ", "size: ", "hidden: ", "workspace: ", "active workspace: ", "special workspace: "];
        let window = line.starts_with("Window ").then(|| line.split(" -> ").next().unwrap_or(line));
        let place = window.or_else(|| told.iter().any(|name| line.starts_with(name)).then_some(line));
        place.map(|line| line.to_owned() + "\n")
    };
    said.lines().filter_map(place).collect()
}

/// How far a pointer goes along a display for a place the device sent. Hyprland takes the very end for the first point
/// of the display beside it.
pub fn along(place: u16) -> u32 {
    u32::from(place.min(u16::MAX - 1))
}

/// One drag's connection to the compositor, on the display the device is shown.
pub struct Drags {
    queue: EventQueue<Told>,
    told: Told,
    globals: GlobalList,
    seat: WlSeat,
    pointer: ZwlrVirtualPointerV1,
    output: Option<WlOutput>,
    connection: Connection,
    began: Instant,
}

#[derive(Default)]
struct Told {
    // The cover's size, once it has one.
    size: Option<(u32, u32)>,
    is_under: bool,
    pressed: Option<u32>,
    list: Arc<str>,
    is_taken: bool,
    // Let go where it is taken, or not.
    dropped: Option<bool>,
    is_over: bool,
    // Whether what is dragged or copied, told of last, is files.
    is_files: bool,
    // The drag over the cover.
    over: Option<WlDataOffer>,
}

struct Cover {
    surface: WlSurface,
    layer: ZwlrLayerSurfaceV1,
    viewport: WpViewport,
}

impl Drags {
    pub fn on(display: u32) -> Result<Self> {
        let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
        let (globals, mut queue) = registry_queue_init(&connection).context("reading the compositor's globals")?;
        let (handle, mut told) = (queue.handle(), Told::default());
        let seat: WlSeat = globals.bind(&handle, 1..=1, ())?;
        let pointers: ZwlrVirtualPointerManagerV1 = globals.bind(&handle, 2..=2, ())?;
        let output = screen::output(&globals, display, &mut queue, &mut told)?;
        let pointer = pointers.create_virtual_pointer_with_output(Some(&seat), output.as_ref(), &handle, ());
        // The seat has a pointer from here on, whatever is plugged in.
        queue.roundtrip(&mut told)?;
        Ok(Self { queue, told, globals, seat, pointer, output, connection, began: Instant::now() })
    }

    /// Lets files go at a point of the display, so far across it and down it, for as long as it `goes`: whether the
    /// program there took them.
    pub fn drop(mut self, files: &[PathBuf], at: (u16, u16), goes: impl Fn() -> bool) -> Result<bool> {
        let handle = self.queue.handle();
        let manager: WlDataDeviceManager = self.globals.bind(&handle, 3..=3, ())?;
        let compositor: WlCompositor = self.globals.bind(&handle, 1..=1, ())?;
        let device = manager.get_data_device(&self.seat, &handle, ());
        // Told of the press, whose number begins the drag.
        let _hand = self.seat.get_pointer(&handle, ());
        self.moved(at);
        let cover = self.cover()?;
        let is_posted = self.wait(SHOWS, |told| told.is_under)? && goes();
        if is_posted {
            self.button(true);
        }
        if is_posted && self.wait(BEGINS, |told| told.pressed.is_some())? {
            self.told.list = list(addresses(files));
            let source = manager.create_data_source(&handle, ());
            source.offer(LIST.to_owned());
            source.offer(OURS.to_owned());
            source.set_actions(DndAction::Copy);
            device.start_drag(Some(&source), &cover.surface, None, self.told.pressed.unwrap_or_default());
            // What is under the cover gets the drag from here on.
            cover.surface.set_input_region(Some(&compositor.create_region(&handle, ())));
            cover.surface.commit();
            for x in [at.0.checked_add(ASIDE).unwrap_or_else(|| at.0 - ASIDE), at.0] {
                self.moved((x, at.1));
                self.wait(STEP, |_| false)?;
            }
            self.wait(TAKES, |told| told.is_taken)?;
            if !goes() {
                // Nothing is let go then: the drag ends with what it holds.
                source.destroy();
                self.told.dropped = Some(false);
            }
            self.button(false);
            self.wait(TAKES, |told| told.dropped.is_some())?;
        } else if is_posted {
            self.button(false);
        }
        self.uncover(cover)?;
        let is_dropped = self.told.dropped == Some(true);
        if is_dropped {
            // Whoever took them reads where they are in its own time.
            std::thread::spawn(move || self.wait(READS, |told| told.is_over));
        }
        Ok(is_dropped)
    }

    /// The files the drag under way on the display holds: none when it holds anything else, or there is none. It goes
    /// on after.
    pub fn held(mut self) -> Result<Option<Vec<PathBuf>>> {
        let cover = self.cover_drag()?;
        let mut files = None;
        if let Some(offer) = self.told.over.as_ref().filter(|_| self.told.is_files) {
            let (list, write) = pipe()?;
            offer.receive(LIST.to_owned(), write.as_fd());
            self.connection.flush()?;
            drop(write);
            files = drop::files(list, SAYS);
        }
        self.uncover(cover)?;
        Ok(files)
    }

    /// Ends the drag under way on the display with nothing taking what it holds, as the button is `let_go`.
    pub fn leave(mut self, let_go: impl FnOnce()) -> Result<()> {
        let cover = self.cover_drag()?;
        let_go();
        self.wait(BEGINS, |told| told.over.is_none())?;
        self.uncover(cover)
    }

    // Covers the display, and waits for the drag under way to be over the cover. In Hyprland one that begins only now
    // stays where it began until the pointer moves again.
    fn cover_drag(&mut self) -> Result<Cover> {
        let handle = self.queue.handle();
        let manager: WlDataDeviceManager = self.globals.bind(&handle, 3..=3, ())?;
        manager.get_data_device(&self.seat, &handle, ());
        let cover = self.cover()?;
        let until = Instant::now() + BEGINS;
        while !self.wait(STEP, |told| told.over.is_some())? && Instant::now() < until {
            self.nudge();
        }
        Ok(cover)
    }

    fn cover(&mut self) -> Result<Cover> {
        let handle = self.queue.handle();
        let compositor: WlCompositor = self.globals.bind(&handle, 1..=1, ())?;
        let shell: ZwlrLayerShellV1 = self.globals.bind(&handle, 1..=1, ())?;
        let viewports: WpViewporter = self.globals.bind(&handle, 1..=1, ())?;
        let surface = compositor.create_surface(&handle, ());
        let layer =
            shell.get_layer_surface(&surface, self.output.as_ref(), Layer::Overlay, "echo-drag".into(), &handle, ());
        layer.set_anchor(Anchor::all());
        layer.set_exclusive_zone(-1);
        surface.commit();
        let viewport = viewports.get_viewport(&surface, &handle, ());
        self.wait(SHOWS, |told| told.size.is_some())?;
        let (wide, high) = self.told.size.context("the compositor didn't show the cover")?;
        // One clear pixel, as large as the display.
        viewport.set_destination(wide as i32, high as i32);
        surface.attach(Some(&self.pixel()?), 0, 0);
        surface.damage(0, 0, i32::MAX, i32::MAX);
        surface.commit();
        // The pointer isn't told of what shows under it until it moves.
        self.queue.roundtrip(&mut self.told)?;
        self.nudge();
        Ok(Cover { surface, layer, viewport })
    }

    fn nudge(&self) {
        for by in [1.0, -1.0] {
            self.pointer.motion(self.time(), by, 0.0);
            self.pointer.frame();
        }
    }

    fn uncover(&mut self, cover: Cover) -> Result<()> {
        cover.viewport.destroy();
        cover.layer.destroy();
        cover.surface.destroy();
        self.queue.roundtrip(&mut self.told)?;
        Ok(())
    }

    fn pixel(&self) -> Result<WlBuffer> {
        let handle = self.queue.handle();
        let memory: WlShm = self.globals.bind(&handle, 1..=1, ())?;
        let clear = memfd_create("echo-drag", MemfdFlags::CLOEXEC)?;
        ftruncate(&clear, 4)?;
        let pool = memory.create_pool(clear.as_fd(), 4, &handle, ());
        let pixel = pool.create_buffer(0, 1, 1, 4, wl_shm::Format::Argb8888, &handle, ());
        pool.destroy();
        Ok(pixel)
    }

    fn time(&self) -> u32 {
        self.began.elapsed().as_millis() as u32
    }

    fn moved(&self, (x, y): (u16, u16)) {
        self.pointer.motion_absolute(self.time(), along(x), along(y), 65_535, 65_535);
        self.pointer.frame();
    }

    fn button(&self, is_down: bool) {
        let state = if is_down { ButtonState::Pressed } else { ButtonState::Released };
        self.pointer.button(self.time(), LEFT, state);
        self.pointer.frame();
    }

    // Hears the compositor until this is so, or for so long: whether it is.
    fn wait(&mut self, limit: Duration, is_so: impl Fn(&Told) -> bool) -> Result<bool> {
        let until = Instant::now() + limit;
        loop {
            self.queue.dispatch_pending(&mut self.told)?;
            let left = until.saturating_duration_since(Instant::now());
            if is_so(&self.told) || left.is_zero() {
                return Ok(is_so(&self.told));
            }
            self.connection.flush()?;
            let Some(guard) = self.queue.prepare_read() else { continue };
            let is_said = {
                let mut said = [PollFd::from_borrowed_fd(guard.connection_fd(), PollFlags::IN)];
                poll(&mut said, Some(&Timespec::try_from(left)?)).is_ok_and(|count| count > 0)
            };
            if is_said {
                guard.read()?;
            }
        }
    }
}

impl Dispatch<ZwlrLayerSurfaceV1, ()> for Told {
    fn event(
        told: &mut Self,
        layer: &ZwlrLayerSurfaceV1,
        event: zwlr_layer_surface_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let zwlr_layer_surface_v1::Event::Configure { serial, width, height } = event {
            layer.ack_configure(serial);
            told.size = Some((width, height));
        }
    }
}

impl Dispatch<WlPointer, ()> for Told {
    fn event(
        told: &mut Self,
        _: &WlPointer,
        event: wl_pointer::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            wl_pointer::Event::Enter { .. } => told.is_under = true,
            wl_pointer::Event::Leave { .. } => told.is_under = false,
            wl_pointer::Event::Button { serial, .. } => told.pressed = Some(serial),
            _ => {}
        }
    }
}

impl Dispatch<WlDataSource, ()> for Told {
    fn event(
        told: &mut Self,
        _: &WlDataSource,
        event: wl_data_source::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            wl_data_source::Event::Send { mime_type, fd } => {
                hand_list(fd, if mime_type == LIST { told.list.clone() } else { "".into() });
            }
            wl_data_source::Event::Action { dnd_action } => {
                told.is_taken = dnd_action.into_result().is_ok_and(|action| action == DndAction::Copy);
            }
            wl_data_source::Event::DndDropPerformed => told.dropped = Some(true),
            wl_data_source::Event::DndFinished => told.is_over = true,
            // Also said once one that was dropped is over.
            wl_data_source::Event::Cancelled => {
                told.dropped.get_or_insert(false);
            }
            _ => {}
        }
    }
}

impl Dispatch<WlDataDevice, ()> for Told {
    fn event(
        told: &mut Self,
        _: &WlDataDevice,
        event: wl_data_device::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            wl_data_device::Event::DataOffer { .. } => told.is_files = false,
            wl_data_device::Event::Enter { id, .. } => told.over = id,
            wl_data_device::Event::Leave | wl_data_device::Event::Drop => told.over = None,
            _ => {}
        }
    }

    event_created_child!(Told, WlDataDevice, [
        wl_data_device::EVT_DATA_OFFER_OPCODE => (WlDataOffer, ()),
    ]);
}

impl Dispatch<WlDataOffer, ()> for Told {
    fn event(
        told: &mut Self,
        _: &WlDataOffer,
        event: wl_data_offer::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let wl_data_offer::Event::Offer { mime_type } = event {
            told.is_files |= mime_type == LIST;
        }
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Told {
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

delegate_noop!(Told: ignore WlSeat);
delegate_noop!(Told: ignore WlOutput);
delegate_noop!(Told: ignore WlSurface);
delegate_noop!(Told: ignore WlShm);
delegate_noop!(Told: ignore WlBuffer);
delegate_noop!(Told: WlCompositor);
delegate_noop!(Told: WlRegion);
delegate_noop!(Told: WlShmPool);
delegate_noop!(Told: WlDataDeviceManager);
delegate_noop!(Told: ZwlrLayerShellV1);
delegate_noop!(Told: WpViewporter);
delegate_noop!(Told: WpViewport);
delegate_noop!(Told: ZwlrVirtualPointerManagerV1);
delegate_noop!(Told: ZwlrVirtualPointerV1);

#[cfg(test)]
mod tests {
    use super::places;

    #[test]
    fn windows_are_as_they_were_until_one_moves_or_another_is_shown() {
        let windows = |title: &str, at: &str| {
            places(&format!("Window 5a -> {title}:\n\tmapped: 1\n\tat: {at}\n\tsize: 800,600\n\tworkspace: 1 (1)\n"))
        };
        assert_eq!(windows("Files", "0,0"), windows("Home", "0,0"));
        assert_ne!(windows("Files", "0,0"), windows("Files", "0,26"));
        assert_ne!(places("Window 5a -> a:\n\thidden: 0\n"), places("Window 5a -> a:\n\thidden: 1\n"));
        let shown = |workspace: &str| places(&format!("Monitor DP-1 (ID 0):\n\tactive workspace: {workspace}\n"));
        assert_ne!(shown("1 (1)"), shown("2 (2)"));
    }
}
