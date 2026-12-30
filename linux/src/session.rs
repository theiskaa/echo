//! A visit to another computer: its control, input and video lanes, and what the window asks of them.

mod control;

use crate::aim::{Aim, Start};
use crate::backlog::{self, Backlog, Step, Tries};
use crate::clipboard::{self, Copied, Crossed, Here, Shareable, Why};
use crate::decode::{DecodedPicture, HevcDecoder};
use crate::files::bring::{self, Brings, Offer};
use crate::files::{End, Pacing, Report, Transfers, What, pasted_folder};
use crate::sound::{Event, Hearing, Standing};
use crate::timing::{Arrival, ClockSample, Summary, Timing};
use crate::transport::{EchoLink, recv_control_known, recv_video, send_control, send_input};
use crate::wire::{
    ControlMessage, DisplayInfo, DragItem, InputMessage, Lane, Notice, PointerShape, VideoFrame, frame_flags,
};
use control::{Commands, Control, LetGoes};
use std::collections::VecDeque;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::{Duration, Instant};
use tokio::sync::{Notify, mpsc, oneshot, watch};
use tokio::task::JoinHandle;
use tracing::{debug, info, warn};

/// Monotonic nanosecond clock shared across FrameAck and InputMessage timestamps
/// so the Mac host's `InputFreshness` tracks latency cleanly without NTP.
#[derive(Clone)]
pub struct MonoClock {
    epoch: Instant,
}

impl MonoClock {
    pub fn new() -> Self {
        Self {
            epoch: Instant::now(),
        }
    }

    pub fn now_ns(&self) -> u64 {
        self.epoch.elapsed().as_nanos() as u64
    }
}

impl Default for MonoClock {
    fn default() -> Self {
        Self::new()
    }
}

/// How far apart the clock probes go, as every visit starts on a Mac: they keep the clocks aligned and time the link.
const PROBE_EVERY: Duration = Duration::from_millis(50);
/// The numbers of the visit are worked out once a second.
const PROBES_A_SECOND: u32 = 20;
/// This long without an answer, what is typed or clicked would come too late to land: as long as a Mac waits.
const SILENT: u64 = 1_000_000_000;
/// How long the end of a visit has to reach the other computer. Not measured: three round trips of a slow link.
const GOODBYE: Duration = Duration::from_millis(500);

/// Commands sent from the winit UI thread into the async QUIC session.
pub enum SessionCommand {
    Input(InputMessage),
    /// Requests a viewport size (`0, 0` requests full native Mac display pixels for 1:1 mode).
    Resize { width: u32, height: u32 },
    /// Shows the display with this id.
    ShowDisplay(u32),
    /// Asks for the picture again after it stopped.
    RetryPicture,
    /// Control begins: what was copied here goes ahead.
    TakesControl,
    /// ⌘V, by its key: what was copied here since goes with it, and else it pastes what the other computer holds.
    Paste { code: u16, modifiers: u8 },
    /// Control stops for a moment, as another window has the keys. These let up what is held there, where the let go
    /// waits for what was pasted to get there.
    Away(Vec<InputMessage>),
    /// Files let go on the picture, so far across it and down it, while it showed this place. They are offered only
    /// while `controls` still holds.
    Drop { paths: Vec<PathBuf>, at: (u16, u16), place: u32, controls: Arc<AtomicBool> },
    /// Control that had stopped for a moment isn't taken back.
    StaysAway,
    /// The files on their way there go no further.
    CancelFiles,
    /// What was copied there and is offered under this number comes here, or doesn't.
    Bring(u32),
    CancelBring(u32),
    /// What was dragged out of the picture under this number comes here, for the program it is let go on.
    Carry(u32, Vec<DragItem>),
    /// To hear the other computer, or to stop.
    Sound(bool),
    Disconnect,
}

/// Events sent from the async QUIC/decode pipeline back to the winit UI thread.
pub enum UiEvent {
    PictureReady,
    StatusUpdate(StatusInfo),
    PointerShape(PointerShape),
    /// Something to say over the picture for a moment.
    Note(String),
    /// How files that go to the other computer are getting on.
    Files(Report),
    /// How what was copied there and comes here is getting on.
    Brought(bring::Report),
    /// The press carried out of the picture carries these files of the other computer.
    DragOffered(u32, Vec<DragItem>),
    /// Another account came in front on the other computer, which ends the session next.
    OtherAccount,
    /// What the connection said, and whether it was lost: the other computer went without a word.
    Disconnected { reason: String, lost: bool },
}

#[derive(Debug, Clone, PartialEq)]
pub struct StatusInfo {
    pub mac_name: String,
    /// The link's round trip now.
    pub rtt_ms: Option<f64>,
    pub is_locked: bool,
    pub may_unlock: bool,
    pub lid_closed: bool,
    /// The other computer's displays as its viewer names them, and the one shown.
    pub displays: Vec<(u32, String)>,
    pub display_id: Option<u32>,
    /// It lets this viewer watch, not control: by its person's choice, or for want of Accessibility there.
    pub watch_only: bool,
    pub accessibility_off: bool,
    /// Why it can't show its picture, until a picture starts.
    pub screen_recording_off: bool,
    pub picture_failed: bool,
    /// This computer can't decode the picture that comes.
    pub cant_decode: bool,
    /// The picture was asked for again, until it starts or fails again.
    pub retrying: bool,
    /// The other computer hasn't answered for a moment.
    pub silent: bool,
    /// Whether the other computer is heard, and about how many bytes an hour of what plays takes.
    pub sound: Standing,
    pub sound_hourly: Option<u64>,
    /// All the data of the visit, both ways.
    pub total_bytes: u64,
    /// The pictures shown lately and where their time went, or none when none was shown in the last five seconds.
    pub shown: Option<Summary>,
}

/// How the visit stands, and the window that is told of it.
#[derive(Clone)]
struct Status {
    info: Arc<Mutex<StatusInfo>>,
    window: winit::event_loop::EventLoopProxy<crate::AppEvent>,
}

impl Status {
    /// Changes how it stands, and tells the window if that is new.
    fn change(&self, change: impl FnOnce(&mut StatusInfo)) {
        let mut info = self.info.lock().unwrap_or_else(PoisonError::into_inner);
        let before = info.clone();
        change(&mut info);
        if *info != before {
            self.tell(UiEvent::StatusUpdate(info.clone()));
        }
    }

    fn tell(&self, event: UiEvent) {
        let _ = self.window.send_event(crate::AppEvent::Ui(event));
    }
}

/// The names a viewer shows for the other computer's displays: each its own, a nameless one numbered by its place,
/// and those that share a name numbered apart in the order of their ids.
pub fn display_names(displays: &[DisplayInfo]) -> Vec<String> {
    let own: Vec<String> = displays
        .iter()
        .enumerate()
        .map(|(index, display)| {
            if display.name.is_empty() {
                format!("Display {}", index + 1)
            } else {
                display.name.clone()
            }
        })
        .collect();
    let mut names = own.clone();
    let mut order: Vec<usize> = (0..displays.len()).collect();
    order.sort_by_key(|index| displays[*index].id);
    for index in order {
        let name = &own[index];
        if own.iter().filter(|other| *other == name).count() < 2 {
            continue;
        }
        let mut number = 1;
        let numbered = loop {
            let numbered = format!("{name} {number}");
            if !own.contains(&numbered) && !names.contains(&numbered) {
                break numbered;
            }
            number += 1;
        };
        names[index] = numbered;
    }
    names
}

/// Latest-frame-wins slot shared between the decode thread and the wgpu UI renderer, with the clock the visit's times
/// are read by, the times of the pictures that reached the screen, and which display what is done on them lands on.
#[derive(Default)]
pub struct FrameSlot {
    latest: Mutex<Option<(DecodedPicture, Arrival)>>,
    clock: MonoClock,
    timing: Mutex<Timing>,
    aim: Mutex<Aim>,
}

impl FrameSlot {
    pub fn store(&self, pic: DecodedPicture, arrival: Arrival) {
        if let Ok(mut g) = self.latest.lock() {
            *g = Some((pic, arrival));
        }
    }

    pub fn take(&self) -> Option<(DecodedPicture, Arrival)> {
        self.latest.lock().ok().and_then(|mut g| g.take())
    }

    /// The picture taken is on the screen now.
    pub fn shown(&self, arrival: &Arrival, generation: u32) {
        let presented = self.clock.now_ns();
        self.aim.lock().unwrap_or_else(PoisonError::into_inner).shows(generation);
        if let Ok(mut timing) = self.timing.lock() {
            timing.shown(arrival, presented);
        }
    }

    /// Where what is done on the picture now lands on the other computer; none while it lands nowhere.
    pub fn place(&self) -> Option<u32> {
        self.aim.lock().unwrap_or_else(PoisonError::into_inner).place()
    }
}

/// What the other computer is asked to show: which display, and how large. Each ask is numbered, so that the picture
/// that answers it can be told.
struct Viewports {
    asked: Mutex<Asked>,
    slot: Arc<FrameSlot>,
    say: mpsc::UnboundedSender<ControlMessage>,
}

struct Asked {
    display: Option<u32>,
    size: (u32, u32),
    number: u32,
    /// Nothing is asked for while a drop is offered at a place on what is shown. What is to be asked for then, by the
    /// display that was asked for before.
    is_held: bool,
    due: Option<Option<u32>>,
}

impl Viewports {
    fn new(size: (u32, u32), slot: Arc<FrameSlot>, say: mpsc::UnboundedSender<ControlMessage>) -> Self {
        Self { asked: Mutex::new(Asked { display: None, size, number: 0, is_held: false, due: None }), slot, say }
    }

    fn display(&self) -> Option<u32> {
        self.asked.lock().unwrap_or_else(PoisonError::into_inner).display
    }

    fn show(&self, display: u32) {
        self.ask(|asked| asked.display = Some(display));
    }

    fn resize(&self, size: (u32, u32)) {
        self.ask(|asked| asked.size = size);
    }

    /// The same once more, after its picture stopped.
    fn again(&self) {
        self.ask(|_| {});
    }

    // The lock is held until it is sent, so the asks go in the order of their numbers.
    fn ask(&self, change: impl FnOnce(&mut Asked)) {
        let mut asked = self.asked.lock().unwrap_or_else(PoisonError::into_inner);
        let was = asked.display;
        change(&mut asked);
        if asked.is_held {
            asked.due.get_or_insert(was);
            return;
        }
        self.send(&mut asked, was);
    }

    /// Keeps the display shown until it is let go of. False when it isn't the one at `place`, or another is asked for.
    fn hold(&self, place: u32) -> bool {
        let mut asked = self.asked.lock().unwrap_or_else(PoisonError::into_inner);
        asked.is_held = self.slot.aim.lock().unwrap_or_else(PoisonError::into_inner).stays_at(place);
        asked.is_held
    }

    fn let_go(&self) {
        let mut asked = self.asked.lock().unwrap_or_else(PoisonError::into_inner);
        asked.is_held = false;
        if let Some(was) = asked.due.take() {
            self.send(&mut asked, was);
        }
    }

    fn send(&self, asked: &mut Asked, was: Option<u32>) {
        let Some(display) = asked.display else { return };
        asked.number = asked.number.wrapping_add(1);
        let (ask, (width, height)) = (asked.number, asked.size);
        let mut aim = self.slot.aim.lock().unwrap_or_else(PoisonError::into_inner);
        if was == Some(display) {
            aim.asks_again(ask);
        } else {
            aim.switches(display, ask);
        }
        let _ = self.say.send(ControlMessage::Viewport { display, width, height, region: None, ask });
    }
}

/// Why a paste pasted nothing.
fn not_pasted(why: Why, name: &str) -> String {
    match why {
        Why::Private => format!("Your copy is private, so nothing was pasted on {name}."),
        Why::TooLong => format!("Your copy is too long to send to {name}. Copy a smaller part."),
        Why::TooBig => format!("That picture is too big to paste on {name}."),
        Why::Unreadable => format!("Echo couldn't read your copy, so nothing was pasted on {name}. Copy it again."),
    }
}

/// What is said as the wish to hear the other computer comes to stand somewhere else, where the button alone doesn't
/// say why.
fn said_of_sound(was: Standing, is: Standing, name: &str) -> Option<String> {
    match is {
        _ if was == is => None,
        Standing::Asking => Some(format!("Waiting for {name} to allow sound")),
        Standing::Denied if was == Standing::Asking => Some(format!("{name} didn't allow sound")),
        Standing::Denied => Some(format!("{name} doesn't allow sound. Turn on Sound for this computer there.")),
        Standing::Unavailable => Some(format!("{name}'s sound isn't available. Try again.")),
        Standing::CantPlay => Some("This computer can't play sound. Check its sound output.".to_owned()),
        Standing::Off | Standing::Starting | Standing::On => None,
    }
}

/// Coalescing input outbox matching `Sources/EchoViewer/Session/InputOutbox.swift`:
/// a queued `Pointer` move is replaced by a newer move instead of building lag,
/// while keys, clicks, scrolls, ACKs, and clipboard messages stay strictly ordered.
struct InputOutbox {
    queue: Mutex<VecDeque<InputMessage>>,
    notify: Notify,
}

impl InputOutbox {
    fn new() -> Self {
        Self {
            queue: Mutex::new(VecDeque::with_capacity(64)),
            notify: Notify::new(),
        }
    }

    fn push(&self, msg: InputMessage) {
        if let Ok(mut q) = self.queue.lock() {
            if matches!(msg, InputMessage::Pointer { .. })
                && let Some(last) = q.back_mut()
                && matches!(last, InputMessage::Pointer { .. })
            {
                *last = msg;
                return;
            }
            q.push_back(msg);
        }
        self.notify.notify_one();
    }

    async fn next(&self) -> InputMessage {
        loop {
            if let Some(msg) = self.queue.lock().ok().and_then(|mut q| q.pop_front()) {
                return msg;
            }
            self.notify.notified().await;
        }
    }
}

/// Runs the visit. It takes commands until it is over, which its handle waits for.
pub fn spawn_session(
    link: EchoLink,
    mac_name: String,
    initial_size: (u32, u32),
    frame_slot: Arc<FrameSlot>,
    event_proxy: winit::event_loop::EventLoopProxy<crate::AppEvent>,
    rt: &tokio::runtime::Handle,
) -> (mpsc::UnboundedSender<SessionCommand>, JoinHandle<()>) {
    let (cmd_tx, cmd_rx) = mpsc::unbounded_channel();
    let session = rt.spawn(run_session(
        link,
        mac_name,
        initial_size,
        frame_slot,
        event_proxy,
        cmd_rx,
    ));
    (cmd_tx, session)
}

async fn run_session(
    link: EchoLink,
    mac_name: String,
    initial_size: (u32, u32),
    frame_slot: Arc<FrameSlot>,
    event_proxy: winit::event_loop::EventLoopProxy<crate::AppEvent>,
    cmd_rx: mpsc::UnboundedReceiver<SessionCommand>,
) {
    let clock = frame_slot.clock.clone();
    let outbox = Arc::new(InputOutbox::new());
    let (ctrl_tx_ch, mut ctrl_tx_rx) = mpsc::unbounded_channel::<ControlMessage>();
    // Each picture goes to the decoder with when it was received, by the visit's clock.
    let backlog = Arc::new(Backlog::<(VideoFrame, u64)>::new());
    // The bytes of every picture that has arrived so far, shown or not.
    let bytes_arrived = Arc::new(AtomicU64::new(0));
    if let Ok(mut timing) = frame_slot.timing.lock() {
        timing.begin(clock.now_ns(), 0);
    }
    let info = StatusInfo {
        mac_name: mac_name.clone(),
        rtt_ms: None,
        is_locked: false,
        may_unlock: false,
        lid_closed: false,
        displays: Vec::new(),
        display_id: None,
        watch_only: false,
        accessibility_off: false,
        screen_recording_off: false,
        picture_failed: false,
        cant_decode: false,
        retrying: false,
        silent: false,
        sound: Standing::Off,
        sound_hourly: None,
        total_bytes: 0,
        shown: None,
    };
    let status = Status { info: Arc::new(Mutex::new(info)), window: event_proxy };

    let EchoLink {
        endpoint,
        connection,
        mut control_tx,
        mut control_rx,
        mut input_tx,
        mut video_rx,
        ..
    } = link;

    // 1) Dedicated OS thread for HEVC 4:4:4 decoding so decode never blocks Tokio or UI.
    let decode_slot = frame_slot.clone();
    let decode_ctrl = ctrl_tx_ch.clone();
    let decode_backlog = backlog.clone();
    let decode_status = status.clone();
    let decode_clock = clock.clone();
    let decode_thread = std::thread::Builder::new()
        .name("echo-hevc-decode".into())
        .spawn(move || {
            // Until a key frame decodes, or the picture is asked for again.
            let cant_decode = |cant: bool| {
                decode_status.change(|s| {
                    if s.cant_decode != cant {
                        s.cant_decode = cant;
                        s.retrying &= !cant;
                    }
                });
            };
            let mut decoder = match HevcDecoder::new(4) {
                Ok(d) => d,
                Err(e) => {
                    warn!("failed to create HEVC decoder: {e:#}");
                    // Said of each picture that starts, as it may be asked for again.
                    while let Some(((frame, _), _)) = decode_backlog.next() {
                        if frame.is_key_frame() {
                            cant_decode(true);
                        }
                    }
                    return;
                }
            };
            let mut tries = Tries::default();
            let mut asked_key = false;
            let mut drawn: Option<Instant> = None;

            while let Some(((frame, received), behind)) = decode_backlog.next() {
                let ask_key = || {
                    let generation = frame.generation;
                    let _ = decode_ctrl.send(ControlMessage::KeyFrameRequest { generation });
                };
                let is_key = frame.is_key_frame();
                tries.arrived(frame.generation);
                if backlog::overruns(behind) && !asked_key {
                    info!("pictures come faster than they decode, {behind} waiting: asked for a key frame");
                    asked_key = true;
                    ask_key();
                } else if behind == 0 || is_key {
                    asked_key = false;
                }
                let draws = backlog::draws(behind, drawn.map(|at| at.elapsed())) && tries.draws(is_key);
                match decoder.decode(&frame, draws) {
                    Ok(pic) => {
                        tries.decoded(is_key);
                        if is_key {
                            cant_decode(false);
                        }
                        let Some(pic) = pic else { continue };
                        let arrival = Arrival {
                            captured_at: frame.captured_at,
                            encoded_at: frame.encoded_at,
                            received,
                            decoded: decode_clock.now_ns(),
                            qp: frame.qp,
                            sharpening: frame.flags & frame_flags::SHARPENING != 0,
                        };
                        drawn = Some(Instant::now());
                        decode_slot.store(pic, arrival);
                        decode_status.tell(UiEvent::PictureReady);
                    }
                    Err(e) => {
                        warn!("HEVC decode error on frame {}: {e:#}", frame.id);
                        match tries.failed(is_key) {
                            Step::Wait => {}
                            Step::Ask => ask_key(),
                            Step::GiveUp => cant_decode(true),
                        }
                    }
                }
            }
        })
        .ok();

    // 2) Control writer task
    let ctrl_writer = tokio::spawn(async move {
        while let Some(msg) = ctrl_tx_rx.recv().await {
            if let Err(e) = send_control(&mut control_tx, &msg).await {
                return Err(e);
            }
        }
        Ok(())
    });

    // 3) Input writer task
    let input_outbox = outbox.clone();
    let input_writer = tokio::spawn(async move {
        loop {
            let msg = input_outbox.next().await;
            if let Err(e) = send_input(&mut input_tx, &msg).await {
                return Err(e);
            }
        }
    });

    // 4) Video reader task — sends FrameAck IMMEDIATELY before handing frame to decoder!
    let vid_outbox = outbox.clone();
    let vid_clock = clock.clone();
    let vid_backlog = backlog.clone();
    let vid_bytes = bytes_arrived.clone();
    let vid_ctrl = ctrl_tx_ch.clone();
    let video_reader: JoinHandle<anyhow::Result<()>> = tokio::spawn(async move {
        loop {
            let frame = recv_video(&mut video_rx).await?;
            let received = vid_clock.now_ns();
            let size = frame.units.len() + frame.parameter_sets.iter().map(Vec::len).sum::<usize>();
            vid_bytes.fetch_add(size as u64, Ordering::Relaxed);
            vid_outbox.push(InputMessage::FrameAck {
                id: frame.id,
                received,
            });
            let (generation, is_key) = (frame.generation, frame.is_key_frame());
            if vid_backlog.put((frame, received), is_key) {
                warn!("the decoder stopped: asked for a key frame");
                let _ = vid_ctrl.send(ControlMessage::KeyFrameRequest { generation });
            }
        }
    });

    // 5) Control reader task
    let viewports = Arc::new(Viewports::new(initial_size, frame_slot.clone(), ctrl_tx_ch.clone()));
    let crossed = Arc::new(Mutex::new(Crossed::default()));
    let let_goes = Arc::new(watch::Sender::new(LetGoes::default()));
    let here = Here::new();
    // How many copies were made here as of the newest let go.
    let at_let_go = Arc::new(Mutex::new(None::<u64>));
    // The probes go all along, so it asks for none.
    let pacing = Arc::new(Pacing::new(clock.clone(), None));
    let tells = status.clone();
    let (transfers, sending) =
        Transfers::new(connection.clone(), pacing.clone(), move |report| tells.tell(UiEvent::Files(report)));
    let sending = tokio::spawn(sending);
    let tells = status.clone();
    let brings =
        Brings::new(here.clone(), crossed.clone(), pasted_folder(), move |report| tells.tell(UiEvent::Brought(report)));
    let bringing = tokio::spawn(brings.clone().run(connection.clone()));
    // When the other computer last answered a probe.
    let last_answer = Arc::new(AtomicU64::new(clock.now_ns()));
    let ctrl_clock = clock.clone();
    let ctrl_tx_for_reader = ctrl_tx_ch.clone();
    let ctrl_slot = frame_slot.clone();
    let ctrl_status = status.clone();
    let ctrl_viewports = viewports.clone();
    let ctrl_crossed = crossed.clone();
    let ctrl_let_goes = let_goes.clone();
    let ctrl_at_let_go = at_let_go.clone();
    let (ctrl_here, ctrl_brings) = (here.clone(), brings.clone());
    let ctrl_last_answer = last_answer.clone();
    let (sound, sound_events) = mpsc::unbounded_channel();
    let ctrl_sound = sound.clone();
    let sound_status = status.clone();
    let hearing = Hearing {
        name: mac_name.clone(),
        connection: connection.clone(),
        say: ctrl_tx_ch.clone(),
        stands: Box::new(move |standing, hourly| {
            sound_status.change(|s| {
                let was = std::mem::replace(&mut s.sound, standing);
                s.sound_hourly = hourly;
                if let Some(note) = said_of_sound(was, standing, &s.mac_name) {
                    sound_status.tell(UiEvent::Note(note));
                }
            });
        }),
    };
    let hearing = tokio::spawn(hearing.serve(sound_events));
    let control_reader: JoinHandle<anyhow::Result<()>> = tokio::spawn(async move {
        loop {
            let msg = recv_control_known(&mut control_rx, Lane::Control.max_body_len()).await?;
            match msg {
                ControlMessage::Displays(list) => {
                    // Keep current display if it still exists; otherwise pick the primary (first).
                    let chosen_idx = ctrl_viewports
                        .display()
                        .and_then(|id| list.iter().position(|d| d.id == id))
                        .unwrap_or(0);
                    if let Some(chosen) = list.get(chosen_idx) {
                        info!(
                            "Mac displays ({}): using '{}' ({}x{} px)",
                            list.len(),
                            chosen.name,
                            chosen.pixel_width,
                            chosen.pixel_height
                        );
                        ctrl_status.change(|s| {
                            s.displays = list.iter().map(|d| d.id).zip(display_names(&list)).collect();
                            s.display_id = Some(chosen.id);
                        });
                        ctrl_viewports.show(chosen.id);
                    }
                }
                ControlMessage::StreamStarted {
                    generation,
                    display: display_id,
                    width,
                    height,
                    answers,
                    place,
                    ..
                } => {
                    let start = Start { generation, display: display_id, answers, place };
                    ctrl_slot.aim.lock().unwrap_or_else(PoisonError::into_inner).started(start);
                    info!(
                        "Stream started: gen={generation} display={display_id} place={place} {width}x{height} (HEVC 4:4:4)"
                    );
                    ctrl_status.change(|s| {
                        // A picture started: whatever stopped it before is over.
                        s.screen_recording_off = false;
                        s.picture_failed = false;
                        s.retrying = false;
                    });
                }
                ControlMessage::PointerShape(shape) => {
                    ctrl_status.tell(UiEvent::PointerShape(shape));
                }
                ControlMessage::ClockProbe { id, sent } => {
                    let received = ctrl_clock.now_ns();
                    let replied = ctrl_clock.now_ns();
                    let _ = ctrl_tx_for_reader.send(ControlMessage::ClockReply {
                        id,
                        sent,
                        received,
                        replied,
                    });
                }
                ControlMessage::ClockReply {
                    sent,
                    received,
                    replied,
                    ..
                } => {
                    let back = ctrl_clock.now_ns();
                    ctrl_last_answer.store(back, Ordering::Relaxed);
                    pacing.heard(sent, received, replied);
                    if let Ok(mut timing) = ctrl_slot.timing.lock() {
                        timing.replied(ClockSample { sent, received, replied, back });
                    }
                }
                ControlMessage::Clipboard(text) => {
                    debug!("{} bytes of text copied there came", text.len());
                    ctrl_brings.text_copied();
                    let since = ctrl_at_let_go.lock().unwrap_or_else(PoisonError::into_inner).take();
                    let (here, crossed, let_goes) = (ctrl_here.clone(), ctrl_crossed.clone(), ctrl_let_goes.clone());
                    let answers = let_goes.borrow().sent;
                    tokio::task::spawn_blocking(move || {
                        // Something copied here since the let go is newer than what was copied there before it.
                        let since = since.unwrap_or_else(|| here.made());
                        here.put(since, || true, || clipboard::write_text(&text));
                        // Noted only after it is written: a look meanwhile finds the older copy, which must still
                        // count as crossed.
                        let copy = Copied::Goes(Shareable::Text(text));
                        crossed.lock().unwrap_or_else(PoisonError::into_inner).take(&copy, here.made());
                        let_goes.send_modify(|let_goes| let_goes.answered(answers));
                    });
                }
                ControlMessage::Notice(notice) => {
                    info!("Mac notice: {notice:?}");
                    if notice == Notice::Ended {
                        return Err(anyhow::anyhow!("Session ended by Mac"));
                    }
                    ctrl_status.change(|s| {
                        match notice {
                            Notice::Locked => s.is_locked = true,
                            Notice::Unlocked => {
                                s.is_locked = false;
                                s.may_unlock = false;
                            }
                            Notice::ScreenRecordingOff => {
                                s.screen_recording_off = true;
                                s.picture_failed = false;
                                s.retrying = false;
                            }
                            Notice::PictureFailed => {
                                s.picture_failed = true;
                                s.screen_recording_off = false;
                                s.retrying = false;
                            }
                            Notice::AccessibilityOff => {
                                s.accessibility_off = true;
                                s.watch_only = false;
                            }
                            Notice::WatchOnly => {
                                s.watch_only = true;
                                s.accessibility_off = false;
                            }
                            Notice::ControlBack => {
                                s.watch_only = false;
                                s.accessibility_off = false;
                            }
                            Notice::ClipboardNotAllowed => {
                                ctrl_let_goes.send_modify(|let_goes| let_goes.answered(let_goes.sent));
                                ctrl_status.tell(UiEvent::Note(format!(
                                    "To copy from {}, set Echo to Allow in Paste from Other Apps there.",
                                    s.mac_name
                                )));
                            }
                            Notice::FilesUnreadable => {
                                ctrl_let_goes.send_modify(|let_goes| let_goes.answered(let_goes.sent));
                                ctrl_status.tell(UiEvent::Note(format!(
                                    "{} couldn't read the files copied there. If it is a Mac, check Files & \
                                     Folders for Echo there, in Privacy & Security.",
                                    s.mac_name
                                )));
                            }
                            Notice::Ended => {}
                        }
                    });
                }
                ControlMessage::MayUnlock(allowed) => {
                    info!("Mac lets this computer unlock it: {allowed}");
                    ctrl_status.change(|s| {
                        s.may_unlock = allowed;
                    });
                }
                ControlMessage::Lid(closed) => {
                    info!("Mac lid closed: {closed}");
                    ctrl_status.change(|s| {
                        s.lid_closed = closed;
                    });
                }
                ControlMessage::OtherAccount => {
                    info!("Another account came in front on the Mac");
                    ctrl_status.tell(UiEvent::OtherAccount);
                }
                ControlMessage::NothingCopied { heard } => {
                    ctrl_let_goes.send_modify(|let_goes| let_goes.answered(heard));
                }
                ControlMessage::FilesOffered { id, purpose, items, bytes, name } => {
                    ctrl_let_goes.send_modify(|let_goes| let_goes.answered(let_goes.sent));
                    ctrl_brings.offered(Offer { id, purpose, items, bytes, name });
                }
                ControlMessage::DragOffered { id, items } => {
                    info!("Offered {} dragged items", items.len());
                    ctrl_brings.drag_offered();
                    ctrl_status.tell(UiEvent::DragOffered(id, items));
                }
                ControlMessage::Welcome { .. } => _ = ctrl_sound.send(Event::Welcomed),
                ControlMessage::SoundState { request, answer } => {
                    let _ = ctrl_sound.send(Event::Answered { request, answer });
                }
                other => {
                    debug!("Ignoring a control message of kind {}", other.kind());
                }
            }
        }
    });

    // 6) Periodic ClockProbe + 1s stats publisher
    let probe_tx = ctrl_tx_ch.clone();
    let probe_clock = clock.clone();
    let probe_slot = frame_slot.clone();
    let probe_status = status.clone();
    let probe_bytes = bytes_arrived.clone();
    let probe_conn = connection.clone();
    let probe_last_answer = last_answer.clone();
    let probe_task = tokio::spawn(async move {
        let mut id = 0u32;
        let mut ticks = 0u32;
        let mut interval = tokio::time::interval(PROBE_EVERY);
        loop {
            interval.tick().await;
            id = id.wrapping_add(1);
            if probe_tx
                .send(ControlMessage::ClockProbe {
                    id,
                    sent: probe_clock.now_ns(),
                })
                .is_err()
            {
                break;
            }
            let silent = probe_clock.now_ns().saturating_sub(probe_last_answer.load(Ordering::Relaxed)) > SILENT;
            probe_status.change(|s| {
                if s.silent != silent {
                    info!("The other computer {}", if silent { "stopped answering" } else { "answers again" });
                    s.silent = silent;
                }
            });
            ticks += 1;
            if ticks.is_multiple_of(PROBES_A_SECOND) {
                let arrived = probe_bytes.load(Ordering::Relaxed);
                let (shown, round_trip) = match probe_slot.timing.lock() {
                    Ok(mut timing) => (timing.summary(probe_clock.now_ns(), arrived), timing.round_trip()),
                    Err(_) => (None, None),
                };
                let carried = probe_conn.stats();
                probe_status.change(|s| {
                    s.shown = shown;
                    s.rtt_ms = round_trip.map(|ns| ns as f64 / 1_000_000.0);
                    s.total_bytes = carried.udp_tx.bytes + carried.udp_rx.bytes;
                });
            }
        }
    });

    // 7) UI command forwarder
    let cmd_viewports = viewports.clone();
    let cmd_status = status.clone();
    let cmd_conn = connection.clone();
    let mut control = Control {
        outbox: outbox.clone(),
        clock: clock.clone(),
        crossed: crossed.clone(),
        here: here.clone(),
        let_goes: let_goes.clone(),
        at_let_go: at_let_go.clone(),
        transfers,
        brings,
        held: Arc::default(),
        controlled: false,
        has_controlled: false,
        unsent: None,
        ahead: None,
        owed: None,
    };
    let cmd_task = tokio::spawn(async move {
        let mut commands = Commands { sent: cmd_rx, later: VecDeque::new() };
        while let Some(command) = control.next(&mut commands).await {
            match command {
                SessionCommand::Input(input) => control.input(input, &mut commands).await,
                SessionCommand::Away(ups) => control.away(ups),
                SessionCommand::StaysAway => control.stays_away(),
                SessionCommand::TakesControl => control.takes(),
                SessionCommand::Paste { code, modifiers } => {
                    if let Some(why) = control.paste(code, modifiers, &mut commands).await {
                        cmd_status.tell(UiEvent::Note(not_pasted(why, &mac_name)));
                    }
                }
                SessionCommand::Drop { paths, at, place, controls } => {
                    let viewports = cmd_viewports.clone();
                    let aim = move |holds| match holds {
                        true if !controls.load(Ordering::Relaxed) => Err(End::NotControlled),
                        true if !viewports.hold(place) => Err(End::DisplayChanged),
                        true => Ok(()),
                        false => {
                            viewports.let_go();
                            Ok(())
                        }
                    };
                    control.transfers.send(What::Dropped { paths, at, aim: Box::new(aim) }, |_| {});
                }
                SessionCommand::CancelFiles => control.transfers.cancel(),
                SessionCommand::Bring(id) => control.brings.bring(id),
                SessionCommand::CancelBring(id) => control.brings.cancel(id),
                SessionCommand::Carry(id, items) => {
                    let (hand, handed) = oneshot::channel();
                    control.brings.carry(id, items, hand);
                    let window = cmd_status.window.clone();
                    tokio::spawn(async move {
                        let _ = window.send_event(crate::AppEvent::Carried(id, handed.await.ok()));
                    });
                }
                SessionCommand::Sound(wanted) => _ = sound.send(Event::Pressed(wanted)),
                SessionCommand::Resize { width, height } => cmd_viewports.resize((width, height)),
                SessionCommand::ShowDisplay(id) => {
                    cmd_status.change(|s| {
                        if s.displays.iter().any(|(display, _)| *display == id) {
                            info!("Showing display {id}");
                            s.display_id = Some(id);
                            cmd_viewports.show(id);
                        }
                    });
                }
                SessionCommand::RetryPicture => {
                    // The same picture asked for again: the other computer answers with its start, or with the
                    // failure again.
                    cmd_status.change(|s| {
                        s.picture_failed = false;
                        s.cant_decode = false;
                        s.retrying = true;
                    });
                    cmd_viewports.again();
                }
                SessionCommand::Disconnect => {
                    let _ = sound.send(Event::Pressed(false));
                    control.leaves().await;
                    cmd_conn.close(0u32.into(), b"user closed");
                    break;
                }
            }
        }
    });

    let reason = tokio::select! {
        res = control_reader => format_exit("control lane", res),
        res = video_reader => format_exit("video lane", res),
        res = input_writer => format_exit("input lane", res),
        res = ctrl_writer => format_exit("control send", res),
        _ = cmd_task => "closed".to_owned(),
    };

    let lost = matches!(
        connection.close_reason(),
        Some(quinn::ConnectionError::TimedOut | quinn::ConnectionError::Reset)
    );
    probe_task.abort();
    sending.abort();
    bringing.abort();
    hearing.abort();
    backlog.end();
    connection.close(0u32.into(), b"session ended");
    status.tell(UiEvent::Disconnected { reason, lost });
    drop(decode_thread);
    let _ = tokio::time::timeout(GOODBYE, endpoint.wait_idle()).await;
}

fn format_exit(
    name: &str,
    res: Result<Result<(), anyhow::Error>, tokio::task::JoinError>,
) -> String {
    match res {
        Ok(Ok(())) => format!("{name} closed"),
        Ok(Err(e)) => format!("{name}: {e:#}"),
        Err(e) => format!("{name} panicked: {e}"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn another_display_isnt_asked_for_while_a_drop_is_offered_on_the_one_shown() {
        let (say, mut said) = mpsc::unbounded_channel();
        let slot = Arc::new(FrameSlot::default());
        let viewports = Viewports::new((10, 10), slot.clone(), say);
        let mut asked = || match said.try_recv() {
            Ok(ControlMessage::Viewport { display, ask, .. }) => Some((display, ask)),
            _ => None,
        };
        viewports.show(1);
        assert_eq!(asked(), Some((1, 1)));
        slot.aim.lock().unwrap().started(Start { generation: 1, display: 1, answers: 1, place: 7 });
        slot.aim.lock().unwrap().shows(1);
        assert!(!viewports.hold(6) && viewports.hold(7));
        viewports.show(2);
        viewports.resize((20, 20));
        assert!(asked().is_none() && slot.place() == Some(7));
        viewports.let_go();
        assert_eq!((asked(), asked()), (Some((2, 2)), None));
        assert!(slot.place().is_none() && !viewports.hold(7));
    }
}
