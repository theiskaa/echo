//! This computer's picture, from the screen to encoded frames, on a thread of its own. The compositor copies the
//! display into shared memory only once something on it has changed (`wlr-screencopy`'s copy with damage), so a
//! still screen makes no frame; the first picture of a stream, and one the viewer asks for, is copied at once,
//! changed or not. One frame is out at a time: the next picture is taken once the viewer has acknowledged the last,
//! so it is always the newest, and a slow link lowers the frame rate instead of building a lag.

use crate::encode::{HevcEncoder, PixelOrder};
use crate::screen;
use crate::session::MonoClock;
use crate::turn::Turn;
use crate::upright::{Stored, seen};
use crate::wire::{ControlMessage, Notice, Region, VideoFrame, frame_flags};
use anyhow::{Context, Result, bail};
use std::os::fd::{AsFd, AsRawFd, BorrowedFd, FromRawFd, OwnedFd};
use std::sync::Arc;
use std::sync::mpsc::{Receiver, Sender, TryRecvError, channel};
use std::time::{Duration, Instant};
use tokio::sync::mpsc;
use tracing::{debug, info, warn};
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_buffer, wl_output, wl_registry, wl_shm, wl_shm_pool};
use wayland_client::{Connection, Dispatch, QueueHandle, WEnum, delegate_noop};
use wayland_protocols_wlr::screencopy::v1::client::{zwlr_screencopy_frame_v1, zwlr_screencopy_manager_v1};

// Sharp text at 4:4:4 (40 dB in Echo's codec probe on a Mac). One quantizer for every frame until the pacing rules
// that choose one per frame are ported.
const QP: u8 = 22;
// A frame not acknowledged in a second counts as gone, and the picture no longer waits on it, as `Pacer.overdue`.
const OVERDUE: Duration = Duration::from_secs(1);
// How soon a capture the compositor refused is tried again, as while the display is off.
const RETRY: Duration = Duration::from_millis(200);
// How long the viewer waits for the picture it asked for before it is told there is none. Not measured: a display that
// was off takes a second or two to come on.
const PATIENCE: Duration = Duration::from_secs(5);

// The most new pictures a second, until the viewer asks for fewer.
const CAP: u8 = 60;

/// What the session asks of the picture.
pub enum Ask {
    /// The viewer shows this. The start that answers names the viewport's number and the display's place.
    Show { shown: Shown, ask: u32, place: u32 },
    /// The next frame of this generation must decode alone.
    KeyFrame(u32),
    /// The most new pictures a second the viewer asks for.
    Cap(u8),
    /// The viewer received this frame.
    Acknowledged(u32),
    Stop,
}

/// The picture's thread, and the way to ask things of it. Dropping it stops the thread.
pub struct Picture {
    asks: Sender<Ask>,
    wake: Arc<OwnedFd>,
}

impl Picture {
    /// Starts the picture's thread. Frames go to `frames` and each new stream's announcement to `say`; nothing is
    /// captured until the session says what the viewer shows. A picture that stops is said to have failed, and is
    /// started again as the viewer next asks for one. The thread begins at the session's `turn`, and holds it until
    /// it ends.
    pub fn start(
        clock: MonoClock,
        frames: mpsc::Sender<VideoFrame>,
        say: mpsc::UnboundedSender<ControlMessage>,
        turn: Arc<Turn>,
    ) -> Result<Self> {
        let raw = unsafe { libc::eventfd(0, libc::EFD_CLOEXEC | libc::EFD_NONBLOCK) };
        if raw < 0 {
            bail!("no eventfd for the picture's thread");
        }
        let wake = Arc::new(unsafe { OwnedFd::from_raw_fd(raw) });
        let (asks, asked) = channel();
        let woken = wake.clone();
        std::thread::Builder::new()
            .name("echo-picture".into())
            .spawn(move || {
                turn.wait();
                let mut run = Run::new();
                while let Err(error) = follow(&asked, &woken, &clock, &frames, &say, &mut run) {
                    warn!("The picture stopped: {error:#}");
                    let _ = say.send(ControlMessage::Notice(Notice::PictureFailed));
                    if !run.waits_to_be_asked(&asked) {
                        break;
                    }
                }
            })
            .context("starting the picture's thread")?;
        Ok(Self { asks, wake })
    }

    pub fn ask(&self, ask: Ask) {
        if self.asks.send(ask).is_ok() {
            let one = 1u64.to_ne_bytes();
            unsafe { libc::write(self.wake.as_raw_fd(), one.as_ptr().cast(), one.len()) };
        }
    }
}

impl Drop for Picture {
    fn drop(&mut self) {
        self.ask(Ask::Stop);
    }
}

/// The size of the picture sent: the display's pixels, made smaller only to fit what the viewer shows, never larger,
/// with even sides as the encoder needs. `StreamSize.swift`'s rule.
fn stream_size(display: (u32, u32), viewport: (u32, u32)) -> (u32, u32) {
    // A window locked to the display's shape is off it by a pixel or two from rounding; within this, the stream takes
    // the window's own pixels.
    const SLACK: u64 = 2;
    let even = |length: u64| (length / 2 * 2).max(2) as u32;
    let (dw, dh, vw, vh) = (display.0 as u64, display.1 as u64, viewport.0 as u64, viewport.1 as u64);
    if vw == 0 || vh == 0 || dw == 0 || dh == 0 || (vw >= dw && vh >= dh) {
        return (even(dw), even(dh));
    }
    if vw * dh <= vh * dw {
        let fitted = vw * dh / dw;
        (even(vw), even(if fitted + SLACK >= vh { vh } else { fitted }))
    } else {
        let fitted = vh * dw / dh;
        (even(if fitted + SLACK >= vw { vw } else { fitted }), even(vh))
    }
}

/// The part of a display of `whole` pixels a region names, as its left, top, width and height in pixels: cut to the
/// display, with even sides as the encoder needs. No region is all of it.
fn part(region: Option<Region>, whole: (u32, u32)) -> (u32, u32, u32, u32) {
    let Some(region) = region else {
        return (0, 0, whole.0, whole.1);
    };
    let along = |share: u16, length: u32| (f64::from(share) / 65_535.0 * f64::from(length)).round() as u32;
    let even = |length: u32, room: u32| (length.min(room) / 2 * 2).max(2);
    let (x, y) = (along(region.x, whole.0), along(region.y, whole.1));
    let (x, y) = (x.min(whole.0.saturating_sub(2)), y.min(whole.1.saturating_sub(2)));
    (x, y, even(along(region.width, whole.0), whole.0 - x), even(along(region.height, whole.1), whole.1 - y))
}

/// What the viewer shows: the display, how its panel is turned, the part of it, and its size there in the viewer's own
/// pixels, zeros for a size it doesn't know.
#[derive(Clone, Copy, PartialEq, Eq)]
pub struct Shown {
    pub display: u32,
    pub transform: wl_output::Transform,
    pub viewport: (u32, u32),
    pub region: Option<Region>,
}

/// What the compositor says a capture's buffer must be.
#[derive(Clone, Copy, PartialEq, Eq)]
struct BufferSpec {
    format: wl_shm::Format,
    width: u32,
    height: u32,
    stride: u32,
}

/// One capture's progress, as the compositor's events report it.
#[derive(Default)]
struct Capture {
    spec: Option<BufferSpec>,
    described: bool,
    flipped: bool,
    ready: bool,
    failed: bool,
}

impl Dispatch<zwlr_screencopy_frame_v1::ZwlrScreencopyFrameV1, ()> for Capture {
    fn event(
        capture: &mut Self,
        _: &zwlr_screencopy_frame_v1::ZwlrScreencopyFrameV1,
        event: zwlr_screencopy_frame_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        use zwlr_screencopy_frame_v1::{Event, Flags};
        match event {
            Event::Buffer { format: WEnum::Value(format), width, height, stride } => {
                capture.spec = Some(BufferSpec { format, width, height, stride });
            }
            Event::BufferDone => capture.described = true,
            Event::Flags { flags: WEnum::Value(flags) } => capture.flipped = flags.contains(Flags::YInvert),
            Event::Ready { .. } => capture.ready = true,
            Event::Failed => capture.failed = true,
            _ => {}
        }
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Capture {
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

delegate_noop!(Capture: ignore wl_output::WlOutput);
delegate_noop!(Capture: ignore wl_shm::WlShm);
delegate_noop!(Capture: ignore wl_shm_pool::WlShmPool);
delegate_noop!(Capture: ignore wl_buffer::WlBuffer);
delegate_noop!(Capture: ignore zwlr_screencopy_manager_v1::ZwlrScreencopyManagerV1);

/// Shared memory the compositor copies the display into.
struct Shared {
    spec: BufferSpec,
    pool: wl_shm_pool::WlShmPool,
    buffer: wl_buffer::WlBuffer,
    map: *mut u8,
    length: usize,
}

impl Shared {
    fn make(shm: &wl_shm::WlShm, spec: BufferSpec, handle: &QueueHandle<Capture>) -> Result<Self> {
        let length = spec.stride as usize * spec.height as usize;
        let raw = unsafe { libc::memfd_create(c"echo-capture".as_ptr(), libc::MFD_CLOEXEC) };
        if raw < 0 {
            bail!("no memory file for the capture");
        }
        let file = unsafe { OwnedFd::from_raw_fd(raw) };
        if unsafe { libc::ftruncate(file.as_raw_fd(), length as libc::off_t) } != 0 {
            bail!("the capture's memory couldn't be sized to {length} bytes");
        }
        let map = unsafe {
            libc::mmap(
                std::ptr::null_mut(),
                length,
                libc::PROT_READ | libc::PROT_WRITE,
                libc::MAP_SHARED,
                file.as_raw_fd(),
                0,
            )
        };
        if map == libc::MAP_FAILED {
            bail!("the capture's memory couldn't be mapped");
        }
        let pool = shm.create_pool(file.as_fd(), length as i32, handle, ());
        let buffer = pool.create_buffer(
            0,
            spec.width as i32,
            spec.height as i32,
            spec.stride as i32,
            spec.format,
            handle,
            (),
        );
        Ok(Self {
            spec,
            pool,
            buffer,
            map: map.cast(),
            length,
        })
    }

    fn pixels(&self) -> &[u8] {
        unsafe { std::slice::from_raw_parts(self.map, self.length) }
    }
}

impl Drop for Shared {
    fn drop(&mut self) {
        self.buffer.destroy();
        self.pool.destroy();
        unsafe { libc::munmap(self.map.cast(), self.length) };
    }
}

/// The stream being sent: its encoder, and what it was made for.
struct Stream {
    encoder: HevcEncoder,
    generation: u32,
    display: u32,
    source: BufferSpec,
    transform: wl_output::Transform,
    // The part of the display encoded, as a person sees it: its left, top, width and height.
    part: (u32, u32, u32, u32),
    size: (u32, u32),
}

/// What changes from one frame to the next, and stays when the picture is started again.
struct Run {
    shown: Option<Shown>,
    // The newest viewport's number and its display's place, said with each start.
    answers: (u32, u32),
    // A viewport waits for its start.
    announce: bool,
    // Since when the viewer waits for a picture it asked for, until it is told that none comes.
    waits_since: Option<Instant>,
    generation: u32,
    next_id: u32,
    key_next: bool,
    // The time from one picture to the next, at the most a second the viewer asked for.
    gap: Duration,
    // A picture turned upright, where the panel isn't.
    upright: Vec<u8>,
}

impl Run {
    fn new() -> Self {
        Self {
            shown: None,
            answers: (0, 0),
            announce: false,
            waits_since: None,
            generation: 0,
            next_id: 1,
            key_next: true,
            gap: Duration::from_secs(1) / u32::from(CAP),
            upright: Vec::new(),
        }
    }

    fn show(&mut self, next: Shown, answers: (u32, u32)) {
        // The very same viewport told again asks for the same picture again, whole.
        if self.shown == Some(next) {
            self.key_next = true;
        }
        self.shown = Some(next);
        self.answers = answers;
        self.announce = true;
        // A viewer still waiting asks again meanwhile, which doesn't begin its wait anew.
        self.waits_since.get_or_insert_with(Instant::now);
    }

    fn cap(&mut self, cap: u8) {
        self.gap = Duration::from_secs(1) / u32::from(cap.clamp(1, CAP));
    }

    // Waits for the viewer to ask for a picture again after one stopped. False once the session is over.
    fn waits_to_be_asked(&mut self, asked: &Receiver<Ask>) -> bool {
        self.waits_since = None;
        loop {
            match asked.recv() {
                Ok(Ask::Show { shown, ask, place }) => {
                    self.show(shown, (ask, place));
                    return true;
                }
                Ok(Ask::Cap(cap)) => self.cap(cap),
                Ok(Ask::KeyFrame(_) | Ask::Acknowledged(_)) => {}
                Ok(Ask::Stop) | Err(_) => return false,
            }
        }
    }
}

// Waits until the compositor has something to read, the session asks something, or the time runs out.
fn wait(compositor: BorrowedFd<'_>, wake: BorrowedFd<'_>, limit: Option<Duration>) -> bool {
    let mut fds = [
        libc::pollfd { fd: compositor.as_raw_fd(), events: libc::POLLIN, revents: 0 },
        libc::pollfd { fd: wake.as_raw_fd(), events: libc::POLLIN, revents: 0 },
    ];
    let timeout = limit.map_or(-1, |limit| limit.as_millis().min(i32::MAX as u128) as i32);
    unsafe { libc::poll(fds.as_mut_ptr(), fds.len() as libc::nfds_t, timeout) };
    if fds[1].revents & libc::POLLIN != 0 {
        let mut count = [0u8; 8];
        unsafe { libc::read(wake.as_raw_fd(), count.as_mut_ptr().cast(), count.len()) };
    }
    fds[0].revents & (libc::POLLIN | libc::POLLERR | libc::POLLHUP) != 0
}

// Sends the picture until the session is over.
fn follow(
    asked: &Receiver<Ask>,
    wake: &OwnedFd,
    clock: &MonoClock,
    frames: &mpsc::Sender<VideoFrame>,
    say: &mpsc::UnboundedSender<ControlMessage>,
    run: &mut Run,
) -> Result<()> {
    let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
    let (globals, mut queue) = registry_queue_init::<Capture>(&connection).context("reading the compositor's globals")?;
    let handle = queue.handle();
    let shm: wl_shm::WlShm = globals.bind(&handle, 1..=1, ()).context("the compositor has no shared memory")?;
    // Version 3 says when a capture's buffer is fully described, and version 2 copies only once something changed.
    let manager: zwlr_screencopy_manager_v1::ZwlrScreencopyManagerV1 = globals
        .bind(&handle, 3..=3, ())
        .context("the compositor doesn't let a program copy the screen (wlr-screencopy version 3)")?;

    let mut output: Option<(u32, wl_output::WlOutput)> = None;
    let mut capture = Capture::default();
    let mut pending: Option<zwlr_screencopy_frame_v1::ZwlrScreencopyFrameV1> = None;
    let mut copying = false;
    let mut shared: Option<Shared> = None;
    let mut stream: Option<Stream> = None;
    let mut in_flight: Option<(u32, Instant)> = None;
    let mut retry_at: Option<Instant> = None;
    // No picture is taken before this, so no more are made a second than the viewer asked for.
    let mut paced_at: Option<Instant> = None;

    loop {
        loop {
            match asked.try_recv() {
                Ok(Ask::Show { shown, ask, place }) => {
                    run.show(shown, (ask, place));
                    // Its start goes with a picture taken now, which a still screen wouldn't bring.
                    if let Some(frame) = pending.take() {
                        frame.destroy();
                    }
                    capture = Capture::default();
                    copying = false;
                    in_flight = None;
                    paced_at = None;
                }
                Ok(Ask::KeyFrame(generation)) => {
                    // One asked of a stream that has ended is no longer needed.
                    if stream.as_ref().is_some_and(|stream| stream.generation == generation) && !run.key_next {
                        run.key_next = true;
                        if let Some(frame) = pending.take() {
                            frame.destroy();
                        }
                        capture = Capture::default();
                        copying = false;
                        in_flight = None;
                    }
                }
                Ok(Ask::Cap(cap)) => run.cap(cap),
                Ok(Ask::Acknowledged(id)) => {
                    if in_flight.is_some_and(|(out, _)| out <= id) {
                        in_flight = None;
                    }
                }
                Ok(Ask::Stop) | Err(TryRecvError::Disconnected) => return Ok(()),
                Err(TryRecvError::Empty) => break,
            }
        }

        let now = Instant::now();
        if in_flight.is_some_and(|(_, sent)| now.duration_since(sent) >= OVERDUE) {
            in_flight = None;
        }
        if retry_at.is_some_and(|at| now >= at) {
            retry_at = None;
        }
        if paced_at.is_some_and(|at| now >= at) {
            paced_at = None;
        }
        if let (Some(shown), None, None, None, None) = (run.shown, &pending, in_flight, retry_at, paced_at) {
            if output.as_ref().is_none_or(|(id, _)| *id != shown.display) {
                let found = screen::output(&globals, shown.display, &mut queue, &mut capture)?;
                output = found.map(|output| (shown.display, output));
            }
            if let Some((_, output)) = &output {
                // Without the pointer: a viewer that controls draws its own.
                pending = Some(manager.capture_output(0, output, &handle, ()));
                capture = Capture::default();
                copying = false;
                paced_at = Some(now + run.gap);
            } else {
                retry_at = Some(now + RETRY);
            }
        }

        if run.waits_since.is_some_and(|since| now.duration_since(since) >= PATIENCE) {
            run.waits_since = None;
            warn!("No picture came in {} s, as when the display is off", PATIENCE.as_secs());
            let _ = say.send(ControlMessage::Notice(Notice::PictureFailed));
        }

        if let Some(frame) = &pending {
            if capture.failed {
                frame.destroy();
                pending = None;
                retry_at = Some(now + RETRY);
            } else if capture.ready {
                let made = send(&capture, shared.as_ref(), &mut stream, run, clock, frames, say)?;
                frame.destroy();
                pending = None;
                match made {
                    Sent::Frame(id) => {
                        in_flight = Some((id, Instant::now()));
                        run.waits_since = None;
                    }
                    Sent::Nothing => {}
                    Sent::Closed => return Ok(()),
                }
                continue;
            } else if capture.described && !copying {
                let spec = capture.spec.context("the compositor described no buffer for the capture")?;
                if shared.as_ref().is_none_or(|shared| shared.spec != spec) {
                    shared = Some(Shared::make(&shm, spec, &handle)?);
                }
                if let Some(shared) = &shared {
                    // A picture that starts a stream, answers a viewport or must decode alone is copied at once,
                    // changed or not. Scratch switch: every picture is, to measure the most the picture can do.
                    let at_once = run.key_next || run.announce || stream.is_none();
                    if at_once || std::env::var_os("ECHO_NO_DAMAGE").is_some() {
                        frame.copy(&shared.buffer);
                    } else {
                        frame.copy_with_damage(&shared.buffer);
                    }
                    copying = true;
                }
            }
        }

        queue.flush().context("writing to the compositor")?;
        let patience = run.waits_since.map(|since| since + PATIENCE);
        let limit = [in_flight.map(|(_, sent)| sent + OVERDUE), retry_at, paced_at, patience]
            .into_iter()
            .flatten()
            .min()
            .map(|at| at.saturating_duration_since(Instant::now()));
        if let Some(guard) = queue.prepare_read() {
            if wait(guard.connection_fd(), wake.as_fd(), limit) {
                guard.read().context("reading from the compositor")?;
            }
        }
        queue.dispatch_pending(&mut capture).context("reading the compositor's events")?;
    }
}

enum Sent {
    Frame(u32),
    Nothing,
    Closed,
}

// Encodes the picture the compositor just copied and hands it to the session, starting a new stream first when the
// display, its size, or the part or size the viewer shows changed, and saying the start a viewport waits for.
fn send(
    capture: &Capture,
    shared: Option<&Shared>,
    stream: &mut Option<Stream>,
    run: &mut Run,
    clock: &MonoClock,
    frames: &mpsc::Sender<VideoFrame>,
    say: &mpsc::UnboundedSender<ControlMessage>,
) -> Result<Sent> {
    let (Some(shared), Some(shown)) = (shared, run.shown) else {
        return Ok(Sent::Nothing);
    };
    let captured_at = clock.now_ns();
    let spec = shared.spec;
    let part = part(shown.region, seen((spec.width, spec.height), shown.transform));
    let size = stream_size((part.2, part.3), shown.viewport);
    let goes_on = stream.as_ref().is_some_and(|stream| {
        stream.display == shown.display
            && stream.source == spec
            && stream.transform == shown.transform
            && stream.part == part
            && stream.size == size
    });
    if !goes_on {
        let order = match spec.format {
            wl_shm::Format::Xrgb8888 | wl_shm::Format::Argb8888 => PixelOrder::Bgrx,
            wl_shm::Format::Xbgr8888 | wl_shm::Format::Abgr8888 => PixelOrder::Rgbx,
            wl_shm::Format::Bgr888 => PixelOrder::Rgb,
            wl_shm::Format::Rgb888 => PixelOrder::Bgr,
            other => bail!("the compositor copies the screen as {other:?}, which isn't read yet"),
        };
        run.generation += 1;
        let starting = Instant::now();
        // The encoder before is ended first: the GPU's driver crashes, some of the time, when one is ended while
        // another made after it runs.
        *stream = None;
        *stream = Some(Stream {
            encoder: HevcEncoder::new((part.2, part.3), order, size, QP)?,
            generation: run.generation,
            display: shown.display,
            source: spec,
            transform: shown.transform,
            part,
            size,
        });
        info!(
            "The encoder for {}x{} at ({}, {}) of {}x{}, sent at {}x{}, started in {} ms",
            part.2,
            part.3,
            part.0,
            part.1,
            spec.width,
            spec.height,
            size.0,
            size.1,
            starting.elapsed().as_millis()
        );
        run.key_next = true;
    }
    if !goes_on || run.announce {
        run.announce = false;
        let started = ControlMessage::StreamStarted {
            generation: run.generation,
            display: shown.display,
            width: size.0,
            height: size.1,
            region: shown.region,
            answers: run.answers.0,
            place: run.answers.1,
        };
        if say.send(started).is_err() {
            return Ok(Sent::Closed);
        }
    }
    let Some(stream) = stream.as_mut() else {
        return Ok(Sent::Nothing);
    };
    let encoded = if shown.transform == wl_output::Transform::Normal {
        stream.encoder.encode_part(
            shared.pixels(),
            spec.stride as usize,
            spec.height as usize,
            (part.0 as usize, part.1 as usize),
            capture.flipped,
            run.key_next,
        )?
    } else {
        let stored = Stored {
            pixels: shared.pixels(),
            each: stream.encoder.pixel_bytes(),
            stride: spec.stride as usize,
            size: (spec.width, spec.height),
            flipped: capture.flipped,
            transform: shown.transform,
        };
        stored.upright(part, &mut run.upright);
        let stride = part.2 as usize * stored.each;
        stream.encoder.encode_part(&run.upright, stride, part.3 as usize, (0, 0), false, run.key_next)?
    };
    let Some(encoded) = encoded else {
        return Ok(Sent::Nothing);
    };
    run.key_next = false;
    let id = run.next_id;
    debug!(
        "Frame {id}: {} bytes, converted and encoded in {:.1} ms",
        encoded.units.len(),
        (clock.now_ns() - captured_at) as f64 / 1_000_000.0
    );
    run.next_id = run.next_id.wrapping_add(1);
    let frame = VideoFrame {
        id,
        generation: stream.generation,
        flags: if encoded.key { frame_flags::KEY_FRAME } else { 0 },
        qp: QP,
        captured_at,
        encoded_at: clock.now_ns(),
        // Parameter sets go with key frames only, which decode alone.
        parameter_sets: if encoded.key { encoded.parameter_sets } else { Vec::new() },
        units: encoded.units,
    };
    if frames.blocking_send(frame).is_err() {
        return Ok(Sent::Closed);
    }
    Ok(Sent::Frame(id))
}

#[cfg(test)]
mod tests {
    use super::{Ask, Run, Shown, part, stream_size};
    use crate::wire::Region;
    use std::sync::mpsc::channel;
    use std::time::Duration;
    use wayland_client::protocol::wl_output::Transform;

    #[test]
    fn a_stopped_picture_starts_again_only_when_the_viewer_asks_for_one() {
        let shown = Shown { display: 1, transform: Transform::Normal, viewport: (0, 0), region: None };
        let (asks, asked) = channel();
        for ask in [Ask::KeyFrame(1), Ask::Cap(30), Ask::Acknowledged(1), Ask::Show { shown, ask: 2, place: 1 }] {
            asks.send(ask).unwrap();
        }
        let mut run = Run::new();
        assert!(run.waits_to_be_asked(&asked));
        assert!(run.shown == Some(shown) && run.announce);
        assert_eq!(run.gap, Duration::from_secs(1) / 30, "a cap asked for meanwhile is kept");
        for ask in [Ask::KeyFrame(1), Ask::Stop] {
            asks.send(ask).unwrap();
        }
        assert!(!run.waits_to_be_asked(&asked));
    }

    #[test]
    fn a_viewer_that_asks_again_doesnt_begin_its_wait_anew() {
        let shown = Shown { display: 1, transform: Transform::Normal, viewport: (0, 0), region: None };
        let mut run = Run::new();
        run.show(shown, (1, 1));
        let since = run.waits_since;
        run.show(shown, (2, 1));
        assert_eq!(run.waits_since, since);
    }

    #[test]
    fn a_region_is_its_part_of_the_display_in_even_pixels_cut_to_the_display() {
        assert_eq!(part(None, (3440, 1440)), (0, 0, 3440, 1440));
        // The middle half each way.
        let middle = Region { x: 16_384, y: 16_384, width: 32_768, height: 32_768 };
        assert_eq!(part(Some(middle), (3440, 1440)), (860, 360, 1720, 720));
        // One that reaches the far corner goes no further than the display.
        let corner = Region { x: 60_000, y: 60_000, width: 5_535, height: 5_535 };
        assert_eq!(part(Some(corner), (3440, 1440)), (3149, 1318, 290, 122));
    }

    #[test]
    fn the_stream_is_the_display_made_smaller_only_to_fit_the_viewer_never_larger() {
        // No size known, or a viewer larger than the display: the display's own pixels.
        assert_eq!(stream_size((3440, 1440), (0, 0)), (3440, 1440));
        assert_eq!(stream_size((3440, 1440), (5000, 3000)), (3440, 1440));
        // A smaller viewer: fitted to it in the display's shape, with even sides.
        assert_eq!(stream_size((3440, 1440), (1720, 1000)), (1720, 720));
        assert_eq!(stream_size((3440, 1440), (3000, 601)), (1434, 600));
        // A window off the display's shape by a pixel from rounding takes its own pixels.
        assert_eq!(stream_size((3456, 2234), (1728, 1118)), (1728, 1118));
    }
}
