//! Files dragged over the window from another program here, and files of the computer that is open dragged out of its
//! picture. The window's own library knows neither on Wayland, so this does them itself, on the window's connection.

use crate::drags::OURS;
use crate::files::bring::Brought;
use crate::files::{addresses, paths};
use crate::output::read;
use crate::wire::DragItem;
use std::fs::File;
use std::io::{PipeReader, Write, pipe};
use std::os::fd::{AsFd, AsRawFd};
use std::path::PathBuf;
use std::time::{Duration, Instant};
use tokio::sync::oneshot;
use tracing::{info, warn};
use wayland_client::backend::Backend;
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{
    wl_data_device::{self, WlDataDevice},
    wl_data_device_manager::{DndAction, WlDataDeviceManager},
    wl_data_offer::{self, WlDataOffer},
    wl_data_source::{self, WlDataSource},
    wl_pointer::{self, ButtonState, WlPointer},
    wl_registry,
    wl_seat::{self, Capability, WlSeat},
    wl_surface::WlSurface,
};
use wayland_client::backend::ObjectId;
use wayland_client::{
    Connection, Dispatch, EventQueue, Proxy, QueueHandle, WEnum, delegate_noop, event_created_child,
};
use winit::raw_window_handle::{HasDisplayHandle, HasWindowHandle, RawDisplayHandle, RawWindowHandle};
use winit::window::Window;

/// The kind of what is dragged that says where files are.
pub const LIST: &str = "text/uri-list";
// The addresses of the most files a transfer carries, at 160 bytes each, and how long the program they are dragged from
// has to hand them over. Not measured: it is a list, not the files.
const LIST_MOST: usize = 16 << 20;
const LEFT: u32 = 0x110;
const LIMIT: Duration = Duration::from_secs(5);

/// What a drag of files does, with the place in points of the window.
#[derive(Debug)]
pub enum Dragged {
    Over(f64, f64),
    Left,
    /// Let go there: `take` gives the files.
    Dropped(f64, f64),
    /// The files that were carried out of the picture under this number are wanted: `bring` gives them.
    Asked(u32, Vec<DragItem>),
    /// What is carried out came back over the window, or moved there.
    Back(f64, f64),
    /// What was carried out was let go: in the window at this place, or where a program takes it, or nowhere.
    LetGo(Landed),
    /// The files of this number aren't wanted any more, though they haven't come.
    Unwanted(u32),
    /// Nor are these: the program they were let go on didn't wait for them.
    GaveUp(u32),
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Landed {
    Back(f64, f64),
    Taken,
    Nowhere,
}

pub struct Drops {
    queue: EventQueue<Drag>,
    connection: Connection,
    drag: Drag,
    device: WlDataDevice,
    manager: WlDataDeviceManager,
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
    // Whether it was carried out of this window, and what it is while it is back over it.
    is_own: bool,
    returned: Option<WlDataOffer>,
    over: Option<Over>,
    // Let go, and to be taken or left. The drag is said to leave the window right after.
    dropped: Option<Over>,
    // The window, as a drag may also be over the frame the desktop has it draw.
    window: Option<ObjectId>,
    seen: Vec<Dragged>,
    pointer: Option<WlPointer>,
    // The number of the press of the left button that is held.
    pressed: Option<u32>,
    // One that is carried, and those let go whose files are still to come.
    out: Vec<Out>,
}

// Files carried out of the picture, which are still to come from the other computer.
struct Out {
    id: u32,
    // Until they are asked for.
    items: Option<Vec<DragItem>>,
    source: WlDataSource,
    // Where the drag is over the window it came from.
    back: Option<(f64, f64)>,
    is_let_go: bool,
    is_over: bool,
    // Who waits to be told where they are, and what they are told.
    asked: Vec<File>,
    list: Option<String>,
    // Told once they are here and let go on a program.
    placed: Option<oneshot::Sender<()>>,
}

impl Out {
    fn tell(&mut self) {
        let Some(list) = &self.list else { return };
        for mut asked in self.asked.drain(..) {
            let list = list.clone();
            // Whoever asked reads it in its own time.
            std::thread::spawn(move || asked.write_all(list.as_bytes()));
        }
        if self.is_let_go {
            self.placed.take().map(|placed| placed.send(()));
        }
    }

    // Whether a program still waits to be told: one that gave up closed its end.
    fn is_awaited(&self) -> bool {
        self.asked.iter().any(|asked| {
            let mut fd = libc::pollfd { fd: asked.as_raw_fd(), events: 0, revents: 0 };
            // Safety: one descriptor, open for as long as this looks at it.
            unsafe { libc::poll(&mut fd, 1, 0) == 0 }
        })
    }

    fn asks(&mut self) -> Option<Dragged> {
        self.items.take().map(|items| Dragged::Asked(self.id, items))
    }
}

// The kind by which this window knows what it carried out itself.
fn own() -> String {
    format!("application/x-echo-out-{}", std::process::id())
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
            Some((manager.get_data_device(&seat, &handle, ()), manager, queue))
        });
        let Some((device, manager, queue)) = begun else {
            warn!("Files can't be dropped on the picture: the desktop doesn't say when they are");
            return None;
        };
        let drag = Drag { window: surface(window), ..Drag::default() };
        Some(Self { queue, connection, drag, device, manager, reading: Vec::new(), taken: 0 })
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

    /// Carries files that are still on the other computer, offered under this number, out of the picture, under the
    /// press that is held: whether that began.
    pub fn carry(&mut self, id: u32, items: Vec<DragItem>) -> bool {
        let Some(press) = self.drag.pressed else { return false };
        let window = self.drag.window.clone().and_then(|window| WlSurface::from_id(&self.connection, window).ok());
        let Some(window) = window else { return false };
        let source = self.manager.create_data_source(&self.queue.handle(), ());
        source.offer(LIST.to_owned());
        source.offer(own());
        source.set_actions(DndAction::Copy);
        self.device.start_drag(Some(&source), &window, None, press);
        let _ = self.connection.flush();
        self.drag.out.push(Out {
            id,
            items: Some(items),
            source,
            back: None,
            is_let_go: false,
            is_over: false,
            asked: Vec::new(),
            list: None,
            placed: None,
        });
        true
    }

    /// Gives the files that were carried out under this number, once they have come: none when they won't.
    pub fn bring(&mut self, id: u32, here: Option<Brought>) {
        let Some(out) = self.drag.out.iter_mut().find(|out| out.id == id) else { return };
        let (files, placed) = here.map(|here| (here.files, here.placed)).unzip();
        // Whoever asked reads to the end of nothing when there are none.
        let addresses = addresses(&files.unwrap_or_default());
        out.list = Some(addresses.into_iter().map(|address| address + "\r\n").collect());
        out.placed = placed;
        out.tell();
        if out.is_over {
            self.drag.end(id);
        }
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
        self.drag.out.drain(..).for_each(|out| out.source.destroy());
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

impl Drag {
    // Forgets a drag that is over: whether its files were asked for and are still to come.
    fn end(&mut self, id: u32) -> bool {
        let ended = self.out.extract_if(.., |out| out.id == id);
        let is_wanted = |out: Out| {
            out.source.destroy();
            out.items.is_none() && out.list.is_none()
        };
        ended.map(is_wanted).fold(false, |any, is_wanted| any | is_wanted)
    }

    fn is_back(&mut self, at: Option<(f64, f64)>) {
        if let Some(out) = self.out.iter_mut().find(|out| !out.is_let_go) {
            out.back = at;
            self.seen.extend(at.map(|(x, y)| Dragged::Back(x, y)));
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
            wl_data_device::Event::DataOffer { id } => {
                (drag.coming, drag.is_ours, drag.is_own) = (Some((id, false)), false, false);
            }
            // Taken anywhere in the window it came from, so that letting go of it there is told from nowhere.
            wl_data_device::Event::Enter { serial, x, y, id: Some(offer), .. } if drag.is_own => {
                drag.coming = None;
                offer.accept(serial, Some(own()));
                offer.set_actions(DndAction::Copy, DndAction::Copy);
                drag.returned = Some(offer);
                drag.is_back(Some((x, y)));
            }
            wl_data_device::Event::Motion { x, y, .. } if drag.returned.is_some() => drag.is_back(Some((x, y))),
            wl_data_device::Event::Leave | wl_data_device::Event::Drop if drag.returned.is_some() => {
                // Its place counts until it was let go there, which the source may be told of only after.
                if matches!(event, wl_data_device::Event::Leave) {
                    drag.is_back(None);
                }
                drag.returned.take().into_iter().for_each(|offer| offer.destroy());
            }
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
            drag.is_own |= mime_type == own();
        }
    }
}

impl Dispatch<WlDataSource, ()> for Drag {
    fn event(
        drag: &mut Self,
        source: &WlDataSource,
        event: wl_data_source::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        let Some(out) = drag.out.iter_mut().find(|out| out.source == *source) else { return };
        let id = out.id;
        match event {
            wl_data_source::Event::Send { mime_type, fd } if mime_type == LIST => {
                drag.seen.extend(out.asks());
                out.asked.push(File::from(fd));
                out.tell();
            }
            wl_data_source::Event::DndDropPerformed => {
                if let Some((x, y)) = out.back {
                    drag.seen.push(Dragged::LetGo(Landed::Back(x, y)));
                    let is_unwanted = drag.end(id);
                    return drag.seen.extend(is_unwanted.then_some(Dragged::Unwanted(id)));
                }
                out.is_let_go = true;
                // Whoever takes them asks for them. They are asked for already, before anything else is there.
                drag.seen.extend(out.asks());
                drag.seen.push(Dragged::LetGo(Landed::Taken));
                out.tell();
            }
            // Cancelled also comes once a program is done with what it took.
            wl_data_source::Event::Cancelled | wl_data_source::Event::DndFinished => {
                // sway also ends one that was let go as the next begins, while a program still waits for its files.
                out.is_over = out.is_let_go && out.is_awaited();
                if out.is_over {
                    return;
                }
                let said = if out.is_let_go { Dragged::GaveUp } else { Dragged::Unwanted };
                drag.seen.extend((!out.is_let_go).then_some(Dragged::LetGo(Landed::Nowhere)));
                let is_unwanted = drag.end(id);
                drag.seen.extend(is_unwanted.then(|| said(id)));
            }
            _ => {}
        }
    }
}

impl Dispatch<WlSeat, ()> for Drag {
    fn event(
        drag: &mut Self,
        seat: &WlSeat,
        event: wl_seat::Event,
        _: &(),
        _: &Connection,
        handle: &QueueHandle<Self>,
    ) {
        let wl_seat::Event::Capabilities { capabilities: WEnum::Value(capabilities) } = event else { return };
        if !capabilities.contains(Capability::Pointer) {
            // It hears nothing more, also once there is a mouse again.
            (drag.pointer, drag.pressed) = (None, None);
        } else if drag.pointer.is_none() {
            // Asked for where there is none, it would end the window's connection.
            drag.pointer = Some(seat.get_pointer(handle, ()));
        }
    }
}

impl Dispatch<WlPointer, ()> for Drag {
    fn event(
        drag: &mut Self,
        _: &WlPointer,
        event: wl_pointer::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let wl_pointer::Event::Button { serial, button: LEFT, state, .. } = event {
            drag.pressed = (state == WEnum::Value(ButtonState::Pressed)).then_some(serial);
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

delegate_noop!(Drag: WlDataDeviceManager);
