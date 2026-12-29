//! `echo-linux offer`: puts files on the clipboard, and hands them over for as long as they are what was copied last.
//! `wl-copy` does so for one type a run, and offers a list of files as text too, so that a terminal would get their
//! addresses. It is a program of its own, as the copy outlives the session it came in.

use super::pasted::{LIST, hand_list, list};
use anyhow::{Context, Result};
use std::io::{self, Read};
use std::sync::Arc;
use std::thread::JoinHandle;
use std::time::{Duration, Instant};
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_registry, wl_seat};
use wayland_client::{Connection, Dispatch, QueueHandle, delegate_noop, event_created_child};
use wayland_protocols_wlr::data_control::v1::client::{
    zwlr_data_control_device_v1::{self, ZwlrDataControlDeviceV1},
    zwlr_data_control_manager_v1::ZwlrDataControlManagerV1,
    zwlr_data_control_offer_v1::ZwlrDataControlOfferV1,
    zwlr_data_control_source_v1::{self, ZwlrDataControlSourceV1},
};

// What GNOME's programs ask for first.
const GNOME: &str = "x-special/gnome-copied-files";

struct Offering {
    list: Arc<str>,
    gnome: Arc<str>,
    is_over: bool,
    // Who is handed the list.
    writing: Vec<JoinHandle<io::Result<()>>>,
}

// How long a program that is still reading the list has for the rest of it once something else is copied. Not
// measured: only one of some hundreds of files or more doesn't fit in its pipe at once.
const ENDS: Duration = Duration::from_secs(10);

/// Offers the files whose addresses are on the standard input, one a line. It writes a line and closes its output once
/// they are what is copied, and returns once something else is and who still reads the list has it.
pub fn run() -> Result<()> {
    let mut addresses = String::new();
    std::io::stdin().read_to_string(&mut addresses).context("reading the files' addresses")?;
    let addresses: Vec<&str> = addresses.lines().collect();
    let mut offering = Offering {
        list: list(&addresses),
        gnome: format!("copy\n{}", addresses.join("\n")).into(),
        is_over: false,
        writing: Vec::new(),
    };

    let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
    let (globals, mut queue) =
        registry_queue_init::<Offering>(&connection).context("reading the compositor's globals")?;
    let handle = queue.handle();
    let seat: wl_seat::WlSeat = globals.bind(&handle, 1..=1, ()).context("the compositor has no seat")?;
    let manager: ZwlrDataControlManagerV1 =
        globals.bind(&handle, 1..=1, ()).context("the compositor gives no hold of the clipboard")?;
    let source = manager.create_data_source(&handle, ());
    source.offer(LIST.to_owned());
    source.offer(GNOME.to_owned());
    let device = manager.get_data_device(&seat, &handle, ());
    device.set_selection(Some(&source));
    queue.roundtrip(&mut offering).context("offering the files")?;
    println!();
    rustix::stdio::dup2_stdout(std::fs::File::open("/dev/null")?)?;
    while !offering.is_over {
        queue.blocking_dispatch(&mut offering).context("reading the compositor's events")?;
    }
    let until = Instant::now() + ENDS;
    while Instant::now() < until && offering.writing.iter().any(|writer| !writer.is_finished()) {
        std::thread::sleep(Duration::from_millis(50));
    }
    Ok(())
}

impl Dispatch<ZwlrDataControlSourceV1, ()> for Offering {
    fn event(
        offering: &mut Self,
        _: &ZwlrDataControlSourceV1,
        event: zwlr_data_control_source_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            zwlr_data_control_source_v1::Event::Send { mime_type, fd } => {
                let text = if mime_type == GNOME { offering.gnome.clone() } else { offering.list.clone() };
                offering.writing.retain(|writer| !writer.is_finished());
                offering.writing.push(hand_list(fd, text));
            }
            zwlr_data_control_source_v1::Event::Cancelled => offering.is_over = true,
            _ => {}
        }
    }
}

impl Dispatch<ZwlrDataControlDeviceV1, ()> for Offering {
    fn event(
        offering: &mut Self,
        _: &ZwlrDataControlDeviceV1,
        event: zwlr_data_control_device_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            // What is copied here is of no interest.
            zwlr_data_control_device_v1::Event::DataOffer { id } => id.destroy(),
            zwlr_data_control_device_v1::Event::Finished => offering.is_over = true,
            _ => {}
        }
    }

    event_created_child!(Offering, ZwlrDataControlDeviceV1, [
        zwlr_data_control_device_v1::EVT_DATA_OFFER_OPCODE => (ZwlrDataControlOfferV1, ()),
    ]);
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Offering {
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

delegate_noop!(Offering: ignore wl_seat::WlSeat);
delegate_noop!(Offering: ZwlrDataControlManagerV1);
delegate_noop!(Offering: ignore ZwlrDataControlOfferV1);
