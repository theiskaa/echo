//! Files dragged over the window from another program here. The window's own library says nothing of them on Wayland,
//! so this hears of them itself, on the window's connection.

use crate::drags::OURS;
use crate::files::paths;
use crate::output::read;
use std::io::{PipeReader, pipe};
use std::os::fd::AsFd;
use std::path::PathBuf;
use std::time::{Duration, Instant};
use tracing::{info, warn};
use wayland_client::backend::Backend;
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{
    wl_data_device::{self, WlDataDevice},
    wl_data_device_manager::{DndAction, WlDataDeviceManager},
    wl_data_offer::{self, WlDataOffer},
    wl_registry,
    wl_seat::WlSeat,
    wl_surface::WlSurface,
};
use wayland_client::backend::ObjectId;
use wayland_client::{Connection, Dispatch, EventQueue, Proxy, QueueHandle, delegate_noop, event_created_child};
use winit::raw_window_handle::{HasDisplayHandle, HasWindowHandle, RawDisplayHandle, RawWindowHandle};
use winit::window::Window;

/// The kind of what is dragged that says where files are.
pub const LIST: &str = "text/uri-list";
// The addresses of the most files a transfer carries, at 160 bytes each, and how long the program they are dragged from
// has to hand them over. Not measured: it is a list, not the files.
const LIST_MOST: usize = 16 << 20;
const LIMIT: Duration = Duration::from_secs(5);

/// What a drag of files does, with the place in points of the window.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Dragged {
    Over(f64, f64),
    Left,
    /// Let go there: `take` gives the files.
    Dropped(f64, f64),
}

pub struct Drops {
    queue: EventQueue<Drag>,
    connection: Connection,
    drag: Drag,
    device: WlDataDevice,
    // Let go, and read on threads of their own, by their numbers. What they came from waits to be told.
    reading: Vec<(u32, WlDataOffer)>,
    taken: u32,
}

#[derive(Default)]
struct Drag {
    // One just told of, and whether it is of files.
    coming: Option<(WlDataOffer, bool)>,
    // Whether Echo posted it here for a device: that is for other programs, not to be sent on.
    is_ours: bool,
    over: Option<Over>,
    // Let go, and to be taken or left. The drag is said to leave the window right after.
    dropped: Option<Over>,
    // The window, as a drag may also be over the frame the desktop has it draw.
    window: Option<ObjectId>,
    seen: Vec<Dragged>,
}

struct Over {
    offer: WlDataOffer,
    serial: u32,
    at: (f64, f64),
    // What the other program was told last.
    is_taken: Option<bool>,
}

impl Drops {
    pub fn for_window(window: &Window) -> Option<Self> {
        let RawDisplayHandle::Wayland(handle) = window.display_handle().ok()?.as_raw() else { return None };
        // Safety: the display is winit's, which outlives the window, and this goes before the window does. Nothing of
        // it is handed to another thread.
        let backend = unsafe { Backend::from_foreign_display(handle.display.as_ptr().cast()) };
        let connection = Connection::from_backend(backend);
        let begun = registry_queue_init::<Drag>(&connection).ok().and_then(|(globals, queue)| {
            let handle = queue.handle();
            let seat: WlSeat = globals.bind(&handle, 1..=1, ()).ok()?;
            // The third is the first that says what becomes of a drag.
            let manager: WlDataDeviceManager = globals.bind(&handle, 3..=3, ()).ok()?;
            Some((manager.get_data_device(&seat, &handle, ()), queue))
        });
        let Some((device, queue)) = begun else {
            warn!("Files can't be dropped on the picture: the desktop doesn't say when they are");
            return None;
        };
        let drag = Drag { window: surface(window), ..Drag::default() };
        Some(Self { queue, connection, drag, device, reading: Vec::new(), taken: 0 })
    }

    /// What a drag did since the last look. The window's library reads the connection, so this only takes what came.
    pub fn look(&mut self) -> Vec<Dragged> {
        if let Err(error) = self.queue.dispatch_pending(&mut self.drag) {
            warn!("A drag couldn't be followed: {error}");
        }
        std::mem::take(&mut self.drag.seen)
    }

    /// Whether files let go where they are now would be taken, which the pointer then shows.
    pub fn answer(&mut self, is_taken: bool) {
        let Some(over) = self.drag.over.as_mut().filter(|over| over.is_taken != Some(is_taken)) else { return };
        over.is_taken = Some(is_taken);
        over.offer.accept(over.serial, is_taken.then(|| LIST.to_owned()));
        let action = if is_taken { DndAction::Copy } else { DndAction::None };
        over.offer.set_actions(action, action);
        let _ = self.connection.flush();
    }

    /// Takes the files that were let go, under a number to say `done` with once `hand` has them: where they are, none
    /// when they couldn't be read or aren't on this computer. They are read on a thread of its own, as the program they
    /// come from hands them over in its own time. False, leaving them, when what was answered last isn't a yes.
    pub fn take(&mut self, hand: impl FnOnce(u32, Option<Vec<PathBuf>>) + Send + 'static) -> bool {
        // Whoever says it is done with files it last said no to loses its connection, and the window with it.
        if self.drag.dropped.as_ref().is_none_or(|over| over.is_taken != Some(true)) {
            self.leave();
            return false;
        }
        let (Some(Over { offer, .. }), Ok((list, write))) = (self.drag.dropped.take(), pipe()) else { return false };
        offer.receive(LIST.to_owned(), write.as_fd());
        let _ = self.connection.flush();
        drop(write);
        self.taken += 1;
        let number = self.taken;
        self.reading.push((number, offer));
        std::thread::spawn(move || hand(number, files(list, LIMIT)));
        true
    }

    /// Tells the program files came from that they were read, which it waits for.
    pub fn done(&mut self, number: u32) {
        for (_, offer) in self.reading.extract_if(.., |(other, _)| *other == number) {
            offer.finish();
            offer.destroy();
        }
        let _ = self.connection.flush();
    }

    /// Leaves what was let go.
    pub fn leave(&mut self) {
        if let Some(over) = self.drag.dropped.take() {
            over.offer.destroy();
        }
    }
}

fn surface(window: &Window) -> Option<ObjectId> {
    let RawWindowHandle::Wayland(handle) = window.window_handle().ok()?.as_raw() else { return None };
    // Safety: the surface is winit's, of the window this is called with.
    unsafe { ObjectId::from_ptr(WlSurface::interface(), handle.surface.as_ptr().cast()) }.ok()
}

impl Drop for Drops {
    fn drop(&mut self) {
        self.leave();
        self.reading.drain(..).for_each(|(_, offer)| offer.destroy());
        self.device.release();
        let _ = self.connection.flush();
    }
}

/// The files a program says are dragged from it, when it does within so long.
pub fn files(list: PipeReader, limit: Duration) -> Option<Vec<PathBuf>> {
    match read(list, LIST_MOST, Instant::now() + limit) {
        Ok(list) => paths(&list),
        Err(_) => {
            info!("What is dragged couldn't be read");
            None
        }
    }
}

impl Dispatch<WlDataDevice, ()> for Drag {
    fn event(
        drag: &mut Self,
        _: &WlDataDevice,
        event: wl_data_device::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            wl_data_device::Event::DataOffer { id } => (drag.coming, drag.is_ours) = (Some((id, false)), false),
            wl_data_device::Event::Enter { serial, surface, x, y, id: Some(offer) } => {
                let is_files = drag.coming.take().is_some_and(|(_, is_files)| is_files) && !drag.is_ours;
                if is_files && drag.window.as_ref().is_none_or(|window| *window == surface.id()) {
                    drag.over = Some(Over { offer, serial, at: (x, y), is_taken: None });
                    drag.seen.push(Dragged::Over(x, y));
                } else {
                    offer.destroy();
                }
            }
            wl_data_device::Event::Motion { x, y, .. } => {
                let Some(over) = &mut drag.over else { return };
                over.at = (x, y);
                // Only where it is now counts.
                if let Some(Dragged::Over(..)) = drag.seen.last() {
                    drag.seen.pop();
                }
                drag.seen.push(Dragged::Over(x, y));
            }
            wl_data_device::Event::Leave => {
                if let Some(over) = drag.over.take() {
                    over.offer.destroy();
                    drag.seen.push(Dragged::Left);
                }
            }
            wl_data_device::Event::Drop => {
                if let Some(over) = drag.over.take() {
                    drag.seen.push(Dragged::Dropped(over.at.0, over.at.1));
                    drag.dropped = Some(over);
                }
            }
            // What is copied is looked at elsewhere.
            wl_data_device::Event::Selection { id } => {
                drag.coming = None;
                if let Some(offer) = id {
                    offer.destroy();
                }
            }
            _ => {}
        }
    }

    event_created_child!(Drag, WlDataDevice, [
        wl_data_device::EVT_DATA_OFFER_OPCODE => (WlDataOffer, ()),
    ]);
}

impl Dispatch<WlDataOffer, ()> for Drag {
    fn event(
        drag: &mut Self,
        offer: &WlDataOffer,
        event: wl_data_offer::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let wl_data_offer::Event::Offer { mime_type } = event
            && let Some((coming, is_files)) = &mut drag.coming
            && coming == offer
        {
            *is_files |= mime_type == LIST;
            drag.is_ours |= mime_type == OURS;
        }
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Drag {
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

delegate_noop!(Drag: ignore WlSeat);
delegate_noop!(Drag: WlDataDeviceManager);
