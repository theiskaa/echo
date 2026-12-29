//! How many times something was copied on this computer, whatever it was: the same file copied again is another copy.
//! The compositor says so by itself, so nothing is asked for while nothing is copied.

use anyhow::{Context, Result};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Sender, channel};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::{Duration, Instant};
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_callback, wl_registry, wl_seat};
use wayland_client::{Connection, Dispatch, QueueHandle, delegate_noop, event_created_child};
use wayland_protocols_wlr::data_control::v1::client::{
    zwlr_data_control_device_v1::{self, ZwlrDataControlDeviceV1},
    zwlr_data_control_manager_v1::ZwlrDataControlManagerV1,
    zwlr_data_control_offer_v1::ZwlrDataControlOfferV1,
};

// How long the compositor is waited for. Not measured: it answers at once unless it hangs.
const LIMIT: Duration = Duration::from_millis(500);

/// A program that keeps copies past their window's end offers each once more, right after it. Not measured. What a
/// person copies within it of Echo's own copy is taken for that one.
pub const KEPT_AGAIN: Duration = Duration::from_secs(1);

/// The last time something was copied.
#[derive(Clone, Copy, Debug)]
pub struct Change {
    pub count: u64,
    pub at: Instant,
}

pub struct Changes {
    connection: Connection,
    handle: QueueHandle<Watch>,
    last: Arc<Mutex<Change>>,
    is_over: Arc<AtomicBool>,
}

struct Watch {
    last: Arc<Mutex<Change>>,
    changed: Box<dyn Fn() + Send>,
}

impl Changes {
    /// Counts from now on, and says each time.
    pub fn start(changed: impl Fn() + Send + 'static) -> Result<Self> {
        let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
        let (globals, mut queue) =
            registry_queue_init::<Watch>(&connection).context("reading the compositor's globals")?;
        let handle = queue.handle();
        let seat: wl_seat::WlSeat = globals.bind(&handle, 1..=1, ()).context("the compositor has no seat")?;
        let manager: ZwlrDataControlManagerV1 =
            globals.bind(&handle, 1..=1, ()).context("the compositor gives no hold of the clipboard")?;
        manager.get_data_device(&seat, &handle, ());
        let last = Arc::new(Mutex::new(Change { count: 0, at: Instant::now() }));
        let mut watch = Watch { last: last.clone(), changed: Box::new(|| ()) };
        // What is copied already is told of first.
        queue.roundtrip(&mut watch).context("reading what is copied")?;
        watch.changed = Box::new(changed);
        let is_over = Arc::new(AtomicBool::new(false));
        let ends = is_over.clone();
        std::thread::Builder::new()
            .name("echo-copies".into())
            .spawn(move || while !ends.load(Ordering::Relaxed) && queue.blocking_dispatch(&mut watch).is_ok() {})
            .context("starting the thread that counts copies")?;
        Ok(Self { connection, handle, last, is_over })
    }

    /// The last change this program heard of, without asking.
    pub fn heard(&self) -> Change {
        *self.last.lock().unwrap_or_else(PoisonError::into_inner)
    }

    /// The last change until now, of those the compositor knows.
    pub fn last(&self) -> Change {
        let (tell, told) = channel();
        self.ask(tell);
        let _ = told.recv_timeout(LIMIT);
        self.heard()
    }

    // It answers once it has told of all there was before.
    fn ask(&self, tell: Sender<()>) {
        self.connection.display().sync(&self.handle, tell);
        let _ = self.connection.flush();
    }
}

impl Drop for Changes {
    fn drop(&mut self) {
        self.is_over.store(true, Ordering::Relaxed);
        // Its answer wakes the thread, which sees that it is over.
        self.ask(channel().0);
    }
}

impl Dispatch<ZwlrDataControlDeviceV1, ()> for Watch {
    fn event(
        watch: &mut Self,
        _: &ZwlrDataControlDeviceV1,
        event: zwlr_data_control_device_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            zwlr_data_control_device_v1::Event::DataOffer { id } => id.destroy(),
            // A clipboard that is only emptied holds nothing newer.
            zwlr_data_control_device_v1::Event::Selection { id: Some(_) } => {
                let mut last = watch.last.lock().unwrap_or_else(PoisonError::into_inner);
                *last = Change { count: last.count + 1, at: Instant::now() };
                drop(last);
                (watch.changed)();
            }
            _ => {}
        }
    }

    event_created_child!(Watch, ZwlrDataControlDeviceV1, [
        zwlr_data_control_device_v1::EVT_DATA_OFFER_OPCODE => (ZwlrDataControlOfferV1, ()),
    ]);
}

impl Dispatch<wl_callback::WlCallback, Sender<()>> for Watch {
    fn event(
        _: &mut Self,
        _: &wl_callback::WlCallback,
        _: wl_callback::Event,
        tell: &Sender<()>,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        let _ = tell.send(());
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Watch {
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

delegate_noop!(Watch: ignore wl_seat::WlSeat);
delegate_noop!(Watch: ZwlrDataControlManagerV1);
delegate_noop!(Watch: ignore ZwlrDataControlOfferV1);
