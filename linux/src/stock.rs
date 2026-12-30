//! Scratch test tool: a viewer with no window that does what Echo's own viewers do, in their order, and says which
//! of the things they count on the sharing computer did. Each check prints PASS, FAIL or SKIP.

use crate::clipboard::{self, Copied, Here, Shareable};
use crate::decode::HevcDecoder;
use crate::files::bring::{self, Brings, Offer};
use crate::files::{End, Pacing, Stage, Transfers, What, pasted_folder};
use crate::identity::{Identity, default_viewer_name};
use crate::session::MonoClock;
use crate::sound::{Decoder, Stream, Way, cookie};
use crate::transport::{
    EchoLink, recv_control, recv_control_known, recv_file, recv_video, send_control, send_file, send_input,
};
use crate::wire::{
    ControlMessage, DragItemKind, FileFailure, FileItem, FileMessage, FileOffer, FileOutcome, FilePurpose, FileRefusal,
    InputMessage, Invite, InviteSpent, Lane, Notice, Region, SoundAnswer, SoundPacket, SoundProfile, SystemAction,
    TailnetRouteKind, ViewerKind, modifiers,
};
use anyhow::{Context, Result, anyhow, bail};
use quinn::{RecvStream, SendStream};
use sha2::{Digest, Sha256};
use std::fmt::Display;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::{Duration, Instant};
use tokio::sync::{mpsc, oneshot};

/// The desktop the sharing computer runs on, when it is this one: how the test sees what its input did.
#[derive(Debug, Clone, Copy, PartialEq, Eq, clap::ValueEnum)]
pub enum Desk {
    None,
    Sway,
    Hyprland,
}

pub struct Options {
    pub target: String,
    pub desk: Desk,
    /// The file a window of class `sink_class` writes what is typed into it.
    pub sink: Option<PathBuf>,
    pub sink_class: String,
    pub other_class: String,
    /// Where the desk's shortcuts leave a file as they fire.
    pub fired: Option<PathBuf>,
    /// The data directory of a second viewer, which takes the first one's place.
    pub second_data: Option<PathBuf>,
    /// Where the sharing computer saves files, when it is this one.
    pub saved: Option<PathBuf>,
    /// Where the window files are dragged from and to says what became of them.
    pub drags: Option<PathBuf>,
    pub cap: bool,
    pub copies: bool,
    pub quiet: bool,
    /// The command that locks the desk, empty for the viewer to lock it with Omarchy's shortcut, and the password that
    /// unlocks it: only what a lock screen takes is checked.
    pub lock: Option<Vec<String>>,
    /// The commands that play a tone, stop what this viewer hears, and let it hear no more: only sound is checked.
    pub sound: Option<Vec<String>>,
}

// What a viewer gives a sharing computer to start a stream before it asks again.
const STREAM_LIMIT: Duration = Duration::from_millis(1500);
const ANSWER_LIMIT: Duration = Duration::from_secs(2);
const SETTLE: Duration = Duration::from_millis(250);

enum Event {
    Control(ControlMessage),
    Frame { generation: u32, key: bool, size: Option<(u32, u32)>, bytes: usize, qp: u8 },
    Ended(String),
}

#[derive(Debug, Clone, Copy)]
struct Started {
    generation: u32,
    width: u32,
    height: u32,
    region: Option<Region>,
    place: u32,
}

#[derive(Default)]
struct Report {
    passed: u32,
    failed: u32,
    skipped: u32,
}

impl Report {
    fn check(&mut self, what: &str, ok: bool, detail: impl Display) {
        if ok {
            self.passed += 1;
        } else {
            self.failed += 1;
        }
        println!("{} {what}: {detail}", if ok { "PASS" } else { "FAIL" });
        std::io::stdout().flush().ok();
    }

    fn skip(&mut self, what: &str, why: impl Display) {
        self.skipped += 1;
        println!("SKIP {what}: {why}");
    }
}

struct Session {
    connection: quinn::Connection,
    log: Arc<Mutex<Vec<(Instant, Event)>>>,
    control: mpsc::UnboundedSender<ControlMessage>,
    input: mpsc::UnboundedSender<InputMessage>,
    clock: MonoClock,
    asks_time: Arc<AtomicBool>,
    asked: Arc<AtomicU32>,
    let_goes: AtomicU32,
    // When each answer to an ask came, and how long after it.
    replies: Arc<Mutex<Vec<(Instant, Duration)>>>,
    pacing: Arc<Pacing>,
    host: String,
}

impl Session {
    async fn open(target: &str, identity: &Identity, name: &str) -> Result<Self> {
        let mut link = EchoLink::dial(target, identity, None, Duration::from_secs(5)).await?;
        let host = link
            .admit(name, true, |host, code| async move {
                println!("VIEWER CODE for {host}: {code}");
                std::io::stdout().flush().ok();
                true
            })
            .await?;
        let EchoLink { connection, mut control_tx, mut control_rx, mut input_tx, mut video_rx, .. } = link;
        let clock = MonoClock::new();
        let log = Arc::new(Mutex::new(Vec::new()));
        let replies = Arc::new(Mutex::new(Vec::new()));
        let (control, mut control_said) = mpsc::unbounded_channel::<ControlMessage>();
        let (input, mut input_said) = mpsc::unbounded_channel::<InputMessage>();

        tokio::spawn(async move {
            while let Some(message) = control_said.recv().await {
                if send_control(&mut control_tx, &message).await.is_err() {
                    break;
                }
            }
        });
        tokio::spawn(async move {
            while let Some(message) = input_said.recv().await {
                if send_input(&mut input_tx, &message).await.is_err() {
                    break;
                }
            }
        });

        let pacing = Arc::new(Pacing::new(clock.clone(), None));
        let (heard, heard_replies, heard_pacing) = (log.clone(), replies.clone(), pacing.clone());
        let (answers, reply_clock) = (control.clone(), clock.clone());
        tokio::spawn(async move {
            loop {
                match recv_control_known(&mut control_rx, Lane::Control.max_body_len()).await {
                    Ok(ControlMessage::ClockReply { sent, received, replied, .. }) => {
                        heard_pacing.heard(sent, received, replied);
                        let trip = reply_clock.now_ns().saturating_sub(sent + (replied - received));
                        heard_replies.lock().unwrap().push((Instant::now(), Duration::from_nanos(trip)));
                    }
                    Ok(ControlMessage::ClockProbe { id, sent }) => {
                        let now = reply_clock.now_ns();
                        let _ = answers.send(ControlMessage::ClockReply { id, sent, received: now, replied: now });
                    }
                    Ok(message) => heard.lock().unwrap().push((Instant::now(), Event::Control(message))),
                    Err(error) => {
                        heard.lock().unwrap().push((Instant::now(), Event::Ended(format!("{error:#}"))));
                        break;
                    }
                }
            }
        });

        let (seen, acks, frame_clock) = (log.clone(), input.clone(), clock.clone());
        tokio::spawn(async move {
            let Ok(mut decoder) = HevcDecoder::new(4) else { return };
            while let Ok(frame) = recv_video(&mut video_rx).await {
                let _ = acks.send(InputMessage::FrameAck { id: frame.id, received: frame_clock.now_ns() });
                let size = decoder.decode(&frame, true).ok().flatten().map(|picture| (picture.width, picture.height));
                let bytes = frame.units.len() + frame.parameter_sets.iter().map(Vec::len).sum::<usize>();
                let event =
                    Event::Frame { generation: frame.generation, key: frame.is_key_frame(), size, bytes, qp: frame.qp };
                seen.lock().unwrap().push((Instant::now(), event));
            }
        });

        // A viewer asks the time twenty times a second; the answers are all that tell it the computer is there.
        let asks_time = Arc::new(AtomicBool::new(true));
        let asked = Arc::new(AtomicU32::new(0));
        let (asks, count, probes, probe_clock) = (asks_time.clone(), asked.clone(), control.clone(), clock.clone());
        tokio::spawn(async move {
            let mut every = tokio::time::interval(Duration::from_millis(50));
            loop {
                every.tick().await;
                if asks.load(Ordering::Relaxed) {
                    let id = count.fetch_add(1, Ordering::Relaxed) + 1;
                    if probes.send(ControlMessage::ClockProbe { id, sent: probe_clock.now_ns() }).is_err() {
                        break;
                    }
                }
            }
        });

        let let_goes = AtomicU32::new(0);
        Ok(Self { connection, log, control, input, clock, asks_time, asked, let_goes, replies, pacing, host })
    }

    fn mark(&self) -> usize {
        self.log.lock().unwrap().len()
    }

    fn say(&self, message: ControlMessage) {
        let _ = self.control.send(message);
    }

    fn post(&self, message: InputMessage) {
        self.let_goes.fetch_add(u32::from(message == InputMessage::LetGo), Ordering::Relaxed);
        let _ = self.input.send(message);
    }

    fn now(&self) -> u64 {
        self.clock.now_ns()
    }

    /// The first event from `from` on that `find` takes, with its place in the log and when it came.
    async fn wait<T>(
        &self,
        from: usize,
        limit: Duration,
        find: impl Fn(&Event) -> Option<T>,
    ) -> Option<(T, usize, Instant)> {
        let until = Instant::now() + limit;
        let mut at = from;
        loop {
            {
                let log = self.log.lock().unwrap();
                while at < log.len() {
                    if let Some(found) = find(&log[at].1) {
                        return Some((found, at, log[at].0));
                    }
                    at += 1;
                }
            }
            if Instant::now() >= until {
                return None;
            }
            tokio::time::sleep(Duration::from_millis(5)).await;
        }
    }

    async fn control_within<T>(
        &self,
        from: usize,
        limit: Duration,
        find: impl Fn(&ControlMessage) -> Option<T>,
    ) -> Option<(T, usize, Instant)> {
        self.wait(from, limit, |event| match event {
            Event::Control(message) => find(message),
            _ => None,
        })
        .await
    }

    fn frames_since(&self, from: usize) -> usize {
        self.log.lock().unwrap()[from..].iter().filter(|(_, event)| matches!(event, Event::Frame { .. })).count()
    }

    fn close(&self) {
        self.connection.close(0u32.into(), b"done");
    }
}

fn tree() -> Option<serde_json::Value> {
    let out = Command::new("swaymsg").args(["-t", "get_tree"]).output().ok()?;
    serde_json::from_slice(&out.stdout).ok()
}

fn each_window(node: &serde_json::Value, found: &mut Vec<serde_json::Value>) {
    if node["app_id"].is_string() {
        found.push(node.clone());
    }
    for children in ["nodes", "floating_nodes"] {
        for child in node[children].as_array().into_iter().flatten() {
            each_window(child, found);
        }
    }
}

/// The class of the window that has the keyboard.
fn focused(desk: Desk) -> Option<String> {
    match desk {
        Desk::Sway => {
            let mut windows = Vec::new();
            each_window(&tree()?, &mut windows);
            let window = windows.into_iter().find(|window| window["focused"].as_bool() == Some(true))?;
            window["app_id"].as_str().map(str::to_owned)
        }
        Desk::Hyprland => {
            let out = Command::new("hyprctl").args(["activewindow", "-j"]).output().ok()?;
            let window: serde_json::Value = serde_json::from_slice(&out.stdout).ok()?;
            window["class"].as_str().map(str::to_owned)
        }
        Desk::None => None,
    }
}

/// The middle of the window of this class, in 65,535ths of the display.
fn middle(class: &str) -> Option<(u16, u16)> {
    let tree = tree()?;
    let (width, height) = (tree["rect"]["width"].as_f64()?, tree["rect"]["height"].as_f64()?);
    let mut windows = Vec::new();
    each_window(&tree, &mut windows);
    let window = windows.into_iter().find(|window| window["app_id"].as_str() == Some(class))?;
    let rect = &window["rect"];
    let x = (rect["x"].as_f64()? + rect["width"].as_f64()? / 2.0) / width;
    let y = (rect["y"].as_f64()? + rect["height"].as_f64()? / 2.0) / height;
    Some(((x * 65535.0).round() as u16, (y * 65535.0).round() as u16))
}

fn cursor() -> Option<(f64, f64)> {
    let out = Command::new("hyprctl").arg("cursorpos").output().ok()?;
    let text = String::from_utf8_lossy(&out.stdout);
    let (x, y) = text.trim().split_once(',')?;
    Some((x.trim().parse().ok()?, y.trim().parse().ok()?))
}

// The first monitor's place and size in the layout, in the units `hyprctl cursorpos` reports.
fn monitor() -> Option<(f64, f64, f64, f64)> {
    let out = Command::new("hyprctl").args(["monitors", "-j"]).output().ok()?;
    let all: serde_json::Value = serde_json::from_slice(&out.stdout).ok()?;
    let first = all.get(0)?;
    let scale = first.get("scale")?.as_f64()?;
    Some((
        first.get("x")?.as_f64()?,
        first.get("y")?.as_f64()?,
        first.get("width")?.as_f64()? / scale,
        first.get("height")?.as_f64()? / scale,
    ))
}

fn copied() -> Option<String> {
    let out = Command::new("wl-paste").args(["--no-newline", "--type", "text/plain;charset=utf-8"]).output().ok()?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).into_owned())
}

fn copy(text: &str) {
    let _ = Command::new("wl-copy").args(["--type", "text/plain;charset=utf-8", "--", text]).status();
}

fn even(n: u32) -> u32 {
    (n / 2 * 2).max(2)
}

// Whether this viewer says it is an iPhone or iPad, by the variable the connection's hello goes by.
fn is_handheld() -> bool {
    matches!(std::env::var("ECHO_VIEWER_KIND").as_deref(), Ok("iphone" | "ipad"))
}

fn key(session: &Session, code: u16, down: bool, modifiers: u8) {
    session.post(InputMessage::Key { code, down, modifiers, sent: session.now() });
}

fn text(session: &Session, text: &str) {
    session.post(InputMessage::TypedText { text: text.to_owned(), sent: session.now() });
}

/// Shows a viewport and waits for what a viewer does: the stream's start that answers it, then a key frame of it.
async fn show(
    session: &Session,
    report: &mut Report,
    what: &str,
    display: u32,
    size: (u32, u32),
    region: Option<Region>,
    ask: u32,
) -> Option<Started> {
    let from = session.mark();
    let sent = Instant::now();
    session.say(ControlMessage::Viewport { display, width: size.0, height: size.1, region, ask });
    let started = session
        .control_within(from, STREAM_LIMIT, |message| match message {
            ControlMessage::StreamStarted { generation, width, height, region, answers, place, .. }
                if *answers == ask =>
            {
                Some(Started { generation: *generation, width: *width, height: *height, region: *region, place: *place })
            }
            _ => None,
        })
        .await;
    let Some((started, at, started_at)) = started else {
        report.check(what, false, format!("no StreamStarted answered viewport {ask} in {STREAM_LIMIT:?}"));
        return None;
    };
    let left = STREAM_LIMIT.saturating_sub(sent.elapsed());
    let key = session
        .wait(at, left, |event| match event {
            Event::Frame { generation, key: true, size, bytes, qp } if *generation == started.generation => {
                Some((*size, *bytes, *qp))
            }
            _ => None,
        })
        .await;
    let Some(((decoded, bytes, qp), _, key_at)) = key else {
        report.check(what, false, format!("{started:?} but no key frame of it within {STREAM_LIMIT:?}"));
        return None;
    };
    let sized = decoded == Some((started.width, started.height));
    report.check(
        what,
        sized,
        format!(
            "StreamStarted after {:.0} ms (generation {}, {}x{}, place {}), key frame after {:.0} ms ({bytes} bytes, qp {qp}, decodes to {decoded:?})",
            started_at.duration_since(sent).as_secs_f64() * 1e3,
            started.generation,
            started.width,
            started.height,
            started.place,
            key_at.duration_since(sent).as_secs_f64() * 1e3,
        ),
    );
    Some(started)
}

async fn settle() {
    tokio::time::sleep(SETTLE).await;
}

async fn picture(session: &Session, report: &mut Report, options: &Options) -> Result<(u32, Started)> {
    let displays = session
        .control_within(0, ANSWER_LIMIT, |message| match message {
            ControlMessage::Displays(displays) => Some(displays.clone()),
            _ => None,
        })
        .await;
    let Some((displays, ..)) = displays else {
        report.check("displays", false, "none came unasked");
        bail!("no displays");
    };
    report.check("displays", !displays.is_empty(), format!("{displays:?}"));
    let Some(first) = displays.first() else { bail!("no display") };
    let (display, whole) = (first.id, (first.pixel_width, first.pixel_height));

    let Some(one) = show(session, report, "first viewport", display, (0, 0), None, 1).await else {
        bail!("no stream");
    };
    report.check(
        "first stream",
        one.place == 1 && (one.width, one.height) == (even(whole.0), even(whole.1)) && one.region.is_none(),
        format!("place {} (1 wanted), {}x{} ({}x{} wanted)", one.place, one.width, one.height, even(whole.0), even(whole.1)),
    );

    if let Some(again) = show(session, report, "same viewport again", display, (0, 0), None, 2).await {
        report.check(
            "same viewport keeps its stream",
            again.generation == one.generation && again.place == one.place,
            format!("generation {} then {}, place {}", one.generation, again.generation, again.place),
        );
    }

    let half = (even(whole.0 / 2), even(whole.1 / 2));
    let smaller = show(session, report, "smaller viewport", display, half, None, 3).await;
    if let Some(smaller) = smaller {
        report.check(
            "smaller viewport is a new stream at its size",
            smaller.generation != one.generation && (smaller.width, smaller.height) == half && smaller.place == 1,
            format!("generation {}, {}x{} ({}x{} wanted)", smaller.generation, smaller.width, smaller.height, half.0, half.1),
        );
    }

    let middle = Region { x: 16384, y: 16384, width: 32768, height: 32768 };
    let zoomed = show(session, report, "region viewport", display, (0, 0), Some(middle), 4).await;
    if let Some(zoomed) = zoomed {
        let near = |a: u32, b: u32| a.abs_diff(b) <= 2;
        report.check(
            "region is echoed and is its part of the display",
            zoomed.region == Some(middle) && near(zoomed.width, whole.0 / 2) && near(zoomed.height, whole.1 / 2),
            format!("region {:?}, {}x{} (about {}x{} wanted)", zoomed.region, zoomed.width, zoomed.height, whole.0 / 2, whole.1 / 2),
        );
        if let Some(smaller) = smaller {
            report.check(
                "region is a new stream",
                zoomed.generation != smaller.generation,
                format!("generation {} then {}", smaller.generation, zoomed.generation),
            );
        }

        settle().await;
        let from = session.mark();
        session.say(ControlMessage::KeyFrameRequest { generation: zoomed.generation });
        let key = session
            .wait(from, STREAM_LIMIT, |event| match event {
                Event::Frame { generation, key: true, .. } if *generation == zoomed.generation => Some(()),
                _ => None,
            })
            .await;
        report.check(
            "key frame when asked for this stream",
            key.is_some(),
            key.map_or("none came".to_owned(), |(_, _, at)| format!("came after {:?}", at.elapsed())),
        );
        settle().await;
        let from = session.mark();
        session.say(ControlMessage::KeyFrameRequest { generation: one.generation });
        let key = session
            .wait(from, Duration::from_millis(700), |event| match event {
                Event::Frame { key: true, .. } => Some(()),
                _ => None,
            })
            .await;
        report.check("no key frame when asked for a stream that is over", key.is_none(), "700 ms watched");
    }

    let Some(whole_again) = show(session, report, "whole display again", display, (0, 0), None, 5).await else {
        bail!("no stream");
    };

    if options.cap {
        session.say(ControlMessage::FrameCap(15));
        tokio::time::sleep(Duration::from_millis(400)).await;
        let from = session.mark();
        tokio::time::sleep(Duration::from_secs(2)).await;
        let capped = session.frames_since(from) as f64 / 2.0;
        session.say(ControlMessage::FrameCap(60));
        tokio::time::sleep(Duration::from_millis(400)).await;
        let from = session.mark();
        tokio::time::sleep(Duration::from_secs(1)).await;
        let free = session.frames_since(from) as f64;
        report.check(
            "frame cap",
            (11.0..=16.0).contains(&capped) && free > 20.0,
            format!("{capped:.1} frames a second capped at 15, {free:.0} at 60"),
        );
    } else {
        report.skip("frame cap", "run with --cap on a host that copies every frame");
    }
    Ok((display, whole_again))
}

async fn asks(session: &Session, report: &mut Report) {
    let from = 0;
    session.say(ControlMessage::KeyRepeatWanted);
    session.say(ControlMessage::TailnetWanted);
    session.say(ControlMessage::KeepsSentFilesWanted);
    let pace = session
        .control_within(from, ANSWER_LIMIT, |message| match message {
            ControlMessage::KeyRepeatPace { delay_us, interval_us } => Some((*delay_us, *interval_us)),
            _ => None,
        })
        .await;
    let pace = pace.map(|found| found.0);
    let (told, wanted) = if is_handheld() {
        let repeats = pace.is_none_or(|(delay, interval)| delay > 0 && interval > 0);
        (repeats, "how this computer's keys repeat, if its seat has any")
    } else {
        (pace == Some((0, 0)), "0, 0: a Mac then repeats no key itself")
    };
    report.check("the pace keys repeat at", told, format!("KeyRepeatPace {pace:?} ({wanted})"));
    let routes = session
        .control_within(from, Duration::from_secs(4), |message| match message {
            ControlMessage::Routes(routes) => Some(
                routes
                    .iter()
                    .map(|route| match (route.kind, route.bytes.as_slice()) {
                        (TailnetRouteKind::Name, bytes) => String::from_utf8_lossy(bytes).into_owned(),
                        (TailnetRouteKind::Ipv4, [a, b, c, d]) => format!("{a}.{b}.{c}.{d}"),
                        (_, bytes) => <[u8; 16]>::try_from(bytes)
                            .map(|bytes| std::net::Ipv6Addr::from(bytes).to_string())
                            .unwrap_or_else(|_| format!("{bytes:?}")),
                    })
                    .collect::<Vec<_>>(),
            ),
            _ => None,
        })
        .await;
    match &routes {
        Some((routes, ..)) => report.check("tailnet routes", !routes.is_empty(), format!("{routes:?}")),
        None => report.skip("tailnet routes", "none came (no Tailscale on the sharing computer?)"),
    }
    let macs = session
        .control_within(from, Duration::from_secs(4), |message| match message {
            ControlMessage::TailnetMacs(macs) => Some(macs.len()),
            _ => None,
        })
        .await;
    let after = match (&routes, &macs) {
        (Some((_, routes_at, _)), Some((_, macs_at, _))) => routes_at < macs_at,
        _ => true,
    };
    report.check(
        "tailnet's Macs answered, after the routes",
        macs.is_some() && after,
        format!("TailnetMacs with {:?} names", macs.map(|found| found.0)),
    );
    let keeps = session
        .control_within(from, Duration::from_millis(400), |message| {
            matches!(message, ControlMessage::KeepsSentFiles).then_some(())
        })
        .await;
    report.check("says that it keeps sent files", keeps.is_some(), "or a phone doesn't offer to send any");

    for (request, profile, wanted) in
        [(1, Some(SoundProfile::Local), SoundAnswer::Denied), (2, None, SoundAnswer::Off)]
    {
        let answer = ask_sound(session, request, profile).await;
        report.check("sound no one here allowed", answer.as_ref() == Some(&wanted), format!("{profile:?}: {answer:?}"));
    }
}

async fn ask_sound(session: &Session, request: u32, profile: Option<SoundProfile>) -> Option<SoundAnswer> {
    let from = session.mark();
    session.say(ControlMessage::SoundWanted { request, profile });
    sound_said(session, from, request).await
}

async fn sound_said(session: &Session, from: usize, request: u32) -> Option<SoundAnswer> {
    let said = session.control_within(from, ANSWER_LIMIT, |message| match message {
        ControlMessage::SoundState { request: answered, answer } if *answered == request => Some(answer.clone()),
        _ => None,
    });
    said.await.map(|found| found.0)
}

fn shell(command: &str) -> Command {
    let mut shell = Command::new("sh");
    shell.args(["-c", command]);
    shell
}

/// The packets that come until none has for so long, each with how many milliseconds after it was played.
async fn sound_until_quiet(session: &Session, quiet: Duration) -> Vec<(SoundPacket, f64)> {
    let mut came = Vec::new();
    while let Ok(Ok(datagram)) = tokio::time::timeout(quiet, session.connection.read_datagram()).await {
        let mut now = libc::timespec { tv_sec: 0, tv_nsec: 0 };
        // Safe: it only writes the time, by the clock PipeWire times sound by.
        unsafe { libc::clock_gettime(libc::CLOCK_MONOTONIC, &mut now) };
        let now = now.tv_sec as f64 * 1e3 + now.tv_nsec as f64 / 1e6;
        if let Ok(packet) = SoundPacket::decode(&datagram) {
            let late = now - packet.first_sample as f64 / 1e6;
            came.push((packet, late));
        }
    }
    came
}

/// How loud the tone of 440 Hz in sound is, of one channel, and how much in the worst 10 ms isn't it, against the tone.
/// The tone is taken for one wave in every so many samples: in all of them, one lost or doubled anywhere shows.
fn tone_in(sound: &[f64], one_wave: usize) -> (f64, f64) {
    let (mut least, mut rest) = (f64::MAX, 0.0_f64);
    for stretch in sound.chunks(one_wave.min(sound.len()).max(1)).filter(|stretch| stretch.len() >= 480) {
        // The sine and the cosine that together are nearest to it.
        let [mut ss, mut cc, mut sc, mut xs, mut xc] = [0.0; 5];
        for (at, sample) in stretch.iter().enumerate() {
            let (s, c) = wave(at);
            (ss, cc, sc, xs, xc) = (ss + s * s, cc + c * c, sc + s * c, xs + sample * s, xc + sample * c);
        }
        let apart = ss * cc - sc * sc;
        let (sine, cosine) = ((xs * cc - xc * sc) / apart, (xc * ss - xs * sc) / apart);
        least = least.min(sine.hypot(cosine));
        for (block, samples) in stretch.chunks(480).enumerate() {
            let off = samples.iter().enumerate().map(|(at, sample)| {
                let (s, c) = wave(block * 480 + at);
                (sample - sine * s - cosine * c).powi(2)
            });
            rest = rest.max((off.sum::<f64>() / samples.len() as f64).sqrt());
        }
    }
    (least, rest / (least / std::f64::consts::SQRT_2))
}

/// The tone at one of its samples: its sine and its cosine.
fn wave(at: usize) -> (f64, f64) {
    (at as f64 * std::f64::consts::TAU * 440.0 / 48_000.0).sin_cos()
}

/// (scratch) Plays a tone of 440 Hz as another computer's sound is played, for a second as it is and for two at a speed.
pub fn play_tone(speed: f64) -> Result<()> {
    let mut at = 0;
    let fills = move |chunk: &mut [f32], _| {
        for frame in chunk.chunks_mut(2) {
            frame.fill((0.25 * wave(at).0) as f32);
            at += 1;
        }
        if at < 48_000 { 1.0 } else { speed }
    };
    let _playing = Stream::open(Way::Plays, 2, "Tone", fills, || ()).context("PipeWire has no speaker")?;
    std::thread::sleep(Duration::from_secs(3));
    Ok(())
}

/// (scratch) Says as JSON what tone was recorded in a file of 48 kHz floats in stereo: from when and how long, in
/// seconds, how loud, what percentage of the worst 10 ms isn't it, for how many milliseconds it was silent, how many
/// millionths its last second was too high, and how far, in millionths of its loudness, a sample was from where the two
/// beside it say it is: a tone has none, at any pitch, and a click is one.
pub fn tone(file: &std::path::Path) -> Result<()> {
    let bytes = std::fs::read(file)?;
    let left = |&[a, b, c, d, ..]: &[u8; 8]| f64::from(f32::from_le_bytes([a, b, c, d]));
    let left: Vec<f64> = bytes.as_chunks().0.iter().map(left).collect();
    let loud = |sample: &f64| sample.abs() > 0.01;
    let (Some(from), Some(to)) = (left.iter().position(loud), left.iter().rposition(loud)) else {
        println!("null");
        return Ok(());
    };
    let sound = &left[from..=to];
    // Where nothing is heard for as long as a wave takes to come round, the tone was broken.
    let gaps = sound.chunks(110).filter(|wave| !wave.iter().any(loud)).count();
    let edge = 2400.min(sound.len() / 2);
    let sound = &sound[edge..sound.len() - edge];
    // The speaker follows the other computer's clock, so it is one wave only in short stretches.
    let (level, rest) = tone_in(sound, 480);
    let next = 2.0 * wave(1).1;
    let steps = sound.windows(3).map(|three| (three[0] + three[2] - next * three[1]).abs());
    let step = steps.fold(0.0, f64::max) / level * 1e6;
    // Where in its wave the tone is, against one that never strays, in a tenth of a second from a place.
    let phase = |from: usize| {
        let stretch = sound.iter().enumerate().skip(from).take(4_800);
        let (sine, cosine) = stretch.fold((0.0, 0.0), |(sine, cosine), (at, sample)| {
            let (s, c) = wave(at);
            (sine + sample * s, cosine + sample * c)
        });
        cosine.atan2(sine)
    };
    let end = sound.len().saturating_sub(4_800);
    let strays = phase(end) - phase(end.saturating_sub(43_200));
    let turns = (strays / std::f64::consts::TAU + 0.5).rem_euclid(1.0) - 0.5;
    let off = turns / (440.0 * 0.9) * 1e6;
    let round = |number: f64| (number * 1000.0).round() / 1000.0;
    println!(
        "{}",
        serde_json::json!({ "seconds": round((to - from) as f64 / 48e3), "from": round(from as f64 / 48e3),
            "level": round(level), "else": round(rest * 100.0), "silent": gaps * 110 / 48, "high": off.round(),
            "step": step.round() })
    );
    Ok(())
}

/// Whether the sharing computer lets this viewer hear it, asked for and readied as its own viewers do.
async fn hears(session: &Session, request: u32) -> bool {
    let Some(SoundAnswer::Configured(setup)) = ask_sound(session, request, Some(SoundProfile::Tailnet)).await else {
        return false;
    };
    let from = session.mark();
    session.say(ControlMessage::SoundReady { request, epoch: setup.epoch });
    sound_said(session, from, request).await == Some(SoundAnswer::Listening)
}

/// What Echo's own viewers do to hear a computer, in each profile, while it plays a tone and while it doesn't.
async fn listening(session: &Session, report: &mut Report, play: &str, mute: &str, refuse: &str) {
    let tone = |seconds: f64| shell(&format!("{play} {seconds}")).spawn();
    let quiet = Duration::from_millis(400);
    let mut request = 0;
    let mut epoch = 0;
    for profile in [
        SoundProfile::Local,
        SoundProfile::Tailnet,
        SoundProfile::PoorPath,
        SoundProfile::Cellular,
        SoundProfile::LowData,
    ] {
        request += 1;
        epoch += 1;
        let answer = ask_sound(session, request, Some(profile)).await;
        let right = matches!(&answer, Some(SoundAnswer::Configured(setup))
            if setup.epoch == epoch && setup.profile == profile && setup.cookie == cookie(profile));
        report.check("sound is set up as it was asked for", right, format!("{profile:?}: {answer:?}"));
        if profile == SoundProfile::Local {
            let mut playing = tone(0.3).expect("a tone");
            let early = sound_until_quiet(session, quiet).await.len();
            let _ = playing.wait();
            report.check("nothing comes before the viewer is ready", early == 0, format!("{early} packets"));
        }
        let from = session.mark();
        session.say(ControlMessage::SoundReady { request, epoch });
        let answer = sound_said(session, from, request).await;
        report.check(
            "ready, it is told that sound goes",
            answer == Some(SoundAnswer::Listening),
            format!("{answer:?}"),
        );
        let silence = sound_until_quiet(session, quiet).await.len();
        report.check("nothing comes while nothing plays", silence == 0, format!("{silence} packets"));

        let seconds = if profile == SoundProfile::Local { 2.0 } else { 0.7 };
        let mut playing = tone(seconds).expect("a tone");
        // The player takes a moment to start.
        let mut came = Vec::new();
        for _ in 0..5 {
            came = sound_until_quiet(session, quiet).await;
            if !came.is_empty() {
                break;
            }
        }
        let _ = playing.wait();
        let numbered = came.iter().enumerate().all(|(at, (packet, _))| {
            packet.epoch == epoch && packet.run == came[0].0.run && packet.sequence as usize == at
        });
        let ends = came.iter().filter(|(packet, _)| packet.is_quiet()).count() == 1
            && came.last().is_some_and(|(packet, _)| packet.is_quiet());
        report.check(
            "a tone comes whole and in order, and the quiet after it is said",
            numbered && ends,
            format!("{profile:?}: {} packets", came.len()),
        );
        let lasts = (came.len().saturating_sub(1) * profile.frames()) as f64 / 48_000.0;
        let (packets, late): (Vec<_>, Vec<_>) = came.into_iter().filter(|(packet, _)| !packet.is_quiet()).unzip();
        let mut decoder = Decoder::new(profile).expect("a decoder");
        let mut heard = Vec::new();
        for packet in &packets {
            heard.extend(decoder.decode(Some(&packet.opus)).iter().step_by(profile.channels()).copied().map(f64::from));
        }
        // Past the tone's sudden start and before its end, where any codec smears it.
        let edge = 2400.min(heard.len() / 2);
        let (loud, rest) = tone_in(&heard[edge..heard.len() - edge], usize::MAX);
        // The least there is of it, 32 kb/s, is coarser.
        let coarse = if profile == SoundProfile::LowData { 0.15 } else { 0.05 };
        report.check(
            "it is the tone that was played, sample for sample",
            (loud / 0.25 - 1.0).abs() < 0.05 && rest < coarse && (lasts - seconds).abs() < 0.06,
            format!("{lasts:.2} s of {seconds}, at {loud:.3} of 0.25, {:.1}% else at worst", rest * 100.0),
        );
        let (mean, worst) =
            (late.iter().sum::<f64>() / late.len().max(1) as f64, late.iter().copied().fold(0.0, f64::max));
        report.check("it comes as it is played", worst < 60.0, format!("{mean:.0} ms after, {worst:.0} ms at worst"));
    }

    let from = session.mark();
    let _ = shell(mute).status();
    let answer = sound_said(session, from, request).await;
    report.check("stopped by the person here, it is told", answer == Some(SoundAnswer::Stopped), format!("{answer:?}"));
    let mut playing = tone(0.5).expect("a tone");
    let after = sound_until_quiet(session, quiet).await.len();
    let _ = playing.wait();
    report.check("and nothing more comes", after == 0, format!("{after} packets"));
    // As one whose network changed just then asks again, before it heard of the stop.
    let answer = ask_sound(session, request + 1, Some(SoundProfile::Cellular)).await;
    report.check("what only goes on with that isn't let", answer == Some(SoundAnswer::Stopped), format!("{answer:?}"));
    let answer = ask_sound(session, request + 2, None).await;
    let again = hears(session, request + 3).await;
    report.check("a new press is", answer == Some(SoundAnswer::Off) && again, format!("{answer:?}, then on: {again}"));

    let from = session.mark();
    let _ = shell(refuse).status();
    let answer = sound_said(session, from, request + 3).await;
    report.check("let no more, it is stopped", answer == Some(SoundAnswer::Stopped), format!("{answer:?}"));
    let off = ask_sound(session, request + 4, None).await;
    let answer = ask_sound(session, request + 5, Some(SoundProfile::Local)).await;
    report.check(
        "and asked again, refused",
        off == Some(SoundAnswer::Off) && answer == Some(SoundAnswer::Denied),
        format!("{off:?}, then {answer:?}"),
    );
}

async fn pointer(session: &Session, report: &mut Report, options: &Options, place: u32) {
    let at = |x: u16, y: u16, place: u32| {
        session.post(InputMessage::Pointer { x, y, buttons: 0, sent: session.now(), place });
    };
    match options.desk {
        Desk::Sway => {
            let (Some(sink), Some(other)) = (middle(&options.sink_class), middle(&options.other_class)) else {
                return report.skip("pointer", "the two test windows aren't open");
            };
            at(other.0, other.1, place);
            settle().await;
            let first = focused(options.desk);
            at(sink.0, sink.1, place.wrapping_add(7));
            settle().await;
            let stale = focused(options.desk);
            at(sink.0, sink.1, place);
            settle().await;
            let moved = focused(options.desk);
            report.check(
                "pointer goes where it is put",
                first.as_deref() == Some(&options.other_class) && moved.as_deref() == Some(&options.sink_class),
                format!("the keyboard followed it to {first:?}, then {moved:?}"),
            );
            report.check(
                "pointer for a display shown before lands nowhere",
                stale == first,
                format!("the keyboard stayed with {stale:?}"),
            );
        }
        Desk::Hyprland => {
            let (Some((cx, cy)), Some((mx, my, mw, mh))) = (cursor(), monitor()) else {
                return report.skip("pointer", "couldn't read the cursor or monitor");
            };
            let to = |x: f64, y: f64| {
                (
                    (((x - mx) / mw).clamp(0.0, 1.0) * 65535.0).round() as u16,
                    (((y - my) / mh).clamp(0.0, 1.0) * 65535.0).round() as u16,
                )
            };
            let dx = if cx - mx + 60.0 < mw { 60.0 } else { -60.0 };
            let (x, y) = to(cx + dx, cy);
            at(x, y, place.wrapping_add(7));
            settle().await;
            let stale = cursor();
            at(x, y, place);
            settle().await;
            let moved = cursor();
            let (x, y) = to(cx, cy);
            at(x, y, place);
            settle().await;
            let back = cursor();
            let near = |found: Option<(f64, f64)>, x: f64, y: f64| {
                found.is_some_and(|(fx, fy)| (fx - x).abs() <= 2.0 && (fy - y).abs() <= 2.0)
            };
            report.check(
                "pointer goes where it is put",
                near(moved, cx + dx, cy) && near(back, cx, cy),
                format!("was ({cx}, {cy}), put at ({}, {cy}): went to {moved:?}, then back at {back:?}", cx + dx),
            );
            report.check(
                "pointer for a display shown before lands nowhere",
                near(stale, cx, cy),
                format!("stayed at {stale:?}"),
            );
        }
        Desk::None => report.skip("pointer", "no desk to see it on"),
    }
}

async fn typing(session: &Session, report: &mut Report, options: &Options) {
    let Some(sink) = &options.sink else {
        return report.skip("typing", "no sink window to type into");
    };
    let has = focused(options.desk);
    if has.as_deref() != Some(&options.sink_class) {
        return report.skip("typing", format!("the keyboard is with {has:?}, not the sink window"));
    }
    // A Mac's keys, by where they are: h, i, Shift and 1, Return.
    for code in [4, 34] {
        key(session, code, true, 0);
        key(session, code, false, 0);
    }
    key(session, 56, true, 1);
    key(session, 18, true, 1);
    key(session, 18, false, 1);
    key(session, 56, false, 0);
    key(session, 36, true, 0);
    key(session, 36, false, 0);
    // An iPhone's keyboard: text, then one character while Control is held, which is a shortcut (it empties the
    // line), then more text.
    text(session, "junk");
    key(session, 59, true, 2);
    text(session, "u");
    key(session, 59, false, 0);
    // Return is never in typed text: a viewer sends it as its key, between the texts.
    let enter = |session: &Session| {
        key(session, 36, true, 0);
        key(session, 36, false, 0);
    };
    text(session, "kept");
    enter(session);
    let any = "ქართული Привет naïve — 👍 👨\u{200D}👩\u{200D}👧 {[~|]}";
    text(session, any);
    enter(session);
    // Delete down for a second: one tap of it on an iPhone, and on a Mac a finger that held it.
    let held = "held Delete for one second";
    text(session, held);
    key(session, 51, true, 0);
    tokio::time::sleep(Duration::from_secs(1)).await;
    key(session, 51, false, 0);
    enter(session);
    // A key held where the viewer makes the repeats: its down again and again, then its up.
    for down in [true, true, true, false] {
        key(session, 0, down, 0);
    }
    enter(session);
    let repeats = if is_handheld() { "aaa" } else { "a" };
    let mut wanted =
        vec![("keys by their place", "hi!"), ("a shortcut typed as text", "kept"), ("text in any script", any)];
    let pasted = "pasted from the viewer ✓ 12:34";
    if options.copies {
        // What a viewer sends for Command-V: Command, the paste carrying the text and the V, then both let go.
        key(session, 55, true, 8);
        session.post(InputMessage::Paste { text: pasted.to_owned(), code: 9, down: true, modifiers: 8, sent: session.now() });
        key(session, 9, false, 8);
        key(session, 55, false, 0);
        tokio::time::sleep(Duration::from_millis(400)).await;
        enter(session);
    }
    tokio::time::sleep(Duration::from_millis(1500)).await;
    let typed = std::fs::read_to_string(sink).unwrap_or_default();
    let mut lines: Vec<&str> = typed.lines().collect();
    if lines.len() > 3 {
        let deleted = held.len().saturating_sub(lines.remove(3).len());
        let ok = if is_handheld() { deleted == 1 } else { deleted > 1 };
        let detail = format!("{deleted} deleted (an iPhone's tap deletes 1, a Mac's repeats)");
        report.check("Delete down for a second", ok, detail);
    }
    wanted.push(("a key's repeats are typed only where the viewer makes them", repeats));
    if options.copies {
        wanted.push(("paste", pasted));
    }
    for (at, (what, wanted)) in wanted.iter().enumerate() {
        let got = lines.get(at).copied();
        report.check(what, got == Some(*wanted), format!("typed {got:?} ({wanted:?} wanted)"));
    }
    if options.copies {
        let now = copied();
        report.check("paste leaves its text copied here", now.as_deref() == Some(pasted), format!("{now:?}"));
    }
}

async fn copies(session: &Session, report: &mut Report, options: &Options) {
    if !options.copies {
        return report.skip("clipboard", "run with --copies where the clipboard may be written");
    }
    // What was copied here, or none where nothing was since: then how many let goes this computer heard is said.
    let let_go = async |copied: Option<&str>| {
        let from = session.mark();
        session.post(InputMessage::LetGo);
        let let_goes = session.let_goes.load(Ordering::Relaxed);
        let wanted = copied.map_or(format!("NothingCopied({let_goes})"), |text| format!("Clipboard({text:?})"));
        let answer = session
            .control_within(from, ANSWER_LIMIT, |message| match message {
                ControlMessage::Clipboard(text) => Some(format!("Clipboard({text:?})")),
                ControlMessage::NothingCopied { heard } => Some(format!("NothingCopied({heard})")),
                _ => None,
            })
            .await
            .map(|found| found.0);
        (answer.as_ref() == Some(&wanted), format!("{answer:?} ({wanted} wanted)"))
    };
    let (ok, detail) = let_go(None).await;
    report.check("let go with nothing copied here says so", ok, detail);

    let made = format!("copied on the host {}", std::process::id());
    let from = session.mark();
    copy(&made);
    let as_made = session
        .control_within(from, Duration::from_millis(1600), |message| match message {
            ControlMessage::Clipboard(text) => Some(text.clone()),
            _ => None,
        })
        .await
        .map(|found| found.0);
    if is_handheld() {
        report.check("a copy here reaches an iPhone as it is made", as_made.as_ref() == Some(&made), format!("{as_made:?}"));
        let (ok, detail) = let_go(None).await;
        report.check("and isn't sent twice", ok, detail);
    } else {
        report.check("a copy here waits for a Mac to let go", as_made.is_none(), format!("{as_made:?} came unasked"));
        let (ok, detail) = let_go(Some(&made)).await;
        report.check("let go brings what was copied here", ok, detail);
    }

    let given = "copied on the viewer ✓";
    session.say(ControlMessage::Clipboard(given.to_owned()));
    tokio::time::sleep(Duration::from_millis(400)).await;
    let now = copied();
    report.check("the viewer's copy becomes the copy here", now.as_deref() == Some(given), format!("{now:?}"));
    let (ok, detail) = let_go(None).await;
    report.check("and isn't sent back", ok, detail);
}

async fn actions(session: &Session, report: &mut Report, options: &Options) {
    let act = |action: SystemAction| session.post(InputMessage::SystemAction { action, sent: session.now() });
    let from = session.mark();
    act(SystemAction::MissionControl);
    let off = session
        .control_within(from, ANSWER_LIMIT, |message| match message {
            ControlMessage::ActionOff(action) => Some(*action),
            _ => None,
        })
        .await
        .map(|found| found.0);
    report.check(
        "an action this desk has no shortcut for is said to be off",
        off == Some(SystemAction::MissionControl),
        format!("ActionOff({off:?})"),
    );
    let Some(fired) = &options.fired else {
        return report.skip("actions that are shortcuts here", "no desk whose shortcuts leave a file");
    };
    for (action, file) in [
        (SystemAction::Apps, "apps"),
        (SystemAction::NotificationCenter, "notifications"),
        (SystemAction::DesktopRight, "desktop-right"),
        (SystemAction::DesktopLeft, "desktop-left"),
    ] {
        let from = session.mark();
        act(action);
        tokio::time::sleep(Duration::from_millis(500)).await;
        let did = fired.join(file).exists();
        let refused = session.log.lock().unwrap()[from..]
            .iter()
            .any(|(_, event)| matches!(event, Event::Control(ControlMessage::ActionOff(_))));
        report.check("an action is its shortcut here", did && !refused, format!("{action:?} fired {file}: {did}"));
    }
}

// Sends files whose stream ends half-way, as when a link goes, and goes on with them on another.
async fn cut_files(session: &Session, messages: &[FileMessage]) -> Result<FileMessage> {
    let [FileMessage::Offer(offer), rest @ ..] = messages else { bail!("no offer to begin with") };
    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    send_file(&mut send, &messages[0]).await?;
    recv_file(&mut receive).await?;
    let half = rest.len() / 2;
    for message in &rest[..half] {
        send_file(&mut send, message).await?;
    }
    send.finish()?;

    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    send_file(&mut send, &FileMessage::Resume(offer.clone())).await?;
    let FileMessage::Held { item, offset, .. } = recv_file(&mut receive).await? else { bail!("nothing was held") };
    if (item as usize, offset) != (half, 0) {
        bail!("item {item} was held, {offset} bytes in, not {half}");
    }
    send_file(&mut send, &FileMessage::From { offset }).await?;
    for message in &rest[half..] {
        send_file(&mut send, message).await?;
    }
    recv_file(&mut receive).await
}

fn sent(purpose: FilePurpose, items: u32, bytes: u64) -> FileOffer {
    FileOffer { purpose, x: 0, y: 0, items, bytes, name: "Notes".to_owned() }
}

// Sends one transfer on a stream of its own, and gives what the computer said last.
async fn send_files(session: &Session, messages: &[FileMessage]) -> Result<FileMessage> {
    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    let (first, rest) = messages.split_first().ok_or_else(|| anyhow!("nothing to send"))?;
    send_file(&mut send, first).await?;
    let mut said = recv_file(&mut receive).await?;
    if said == FileMessage::Accept && !rest.is_empty() {
        for message in rest {
            send_file(&mut send, message).await?;
        }
        said = recv_file(&mut receive).await?;
    }
    send.finish()?;
    Ok(said)
}

async fn files(session: &Session, report: &mut Report, saved: Option<&Path>) {
    let entry = |at: &[&str], item| {
        let path = at.iter().map(|part| (*part).to_owned()).collect();
        FileMessage::Entry { path, changed: 1_700_000_000, item }
    };
    let folder = [
        FileMessage::Offer(sent(FilePurpose::Kept, 3, 5)),
        entry(&["Notes"], FileItem::Folder),
        entry(&["Notes", "latest"], FileItem::Link { up: 0, path: vec!["note.txt".to_owned()] }),
        entry(&["Notes", "note.txt"], FileItem::File { size: 5, runs: false }),
        FileMessage::Data(b"hello".to_vec()),
        FileMessage::Done,
    ];
    let mut dropped = folder.to_vec();
    dropped[0] = FileMessage::Offer(sent(FilePurpose::Dropped, 3, 5));
    let mut cancelled = folder[..4].to_vec();
    cancelled.push(FileMessage::Failed(FileFailure::Cancelled));
    let landed = |name: &str| FileMessage::Landed { outcome: FileOutcome::Saved, name: name.to_owned() };
    for (what, messages, wanted) in [
        ("files sent to be kept are saved", &folder[..], Some(landed("Notes"))),
        // Told by the stream's end alone.
        ("files whose sending was cancelled aren't answered", &cancelled, None),
        ("the same files again are saved beside the first", &folder, Some(landed("Notes 2"))),
        ("files dropped are saved there too", &dropped,
            Some(FileMessage::Landed { outcome: FileOutcome::Dropped, name: "Notes 3".to_owned() })),
        // As after a link that went before the word came.
        ("what became of the last files is said again", &[FileMessage::Resume(sent(FilePurpose::Dropped, 3, 5))],
            Some(FileMessage::Landed { outcome: FileOutcome::Dropped, name: "Notes 3".to_owned() })),
        ("files it knows nothing of are gone", &[FileMessage::Resume(sent(FilePurpose::Kept, 3, 6))],
            Some(FileMessage::Refuse(FileRefusal::Gone))),
    ] {
        let said = tokio::time::timeout(ANSWER_LIMIT, send_files(session, messages)).await;
        let is_right = match (&said, &wanted) {
            (Ok(Ok(said)), Some(wanted)) => said == wanted,
            (Ok(Err(_)), None) => true,
            _ => false,
        };
        report.check(what, is_right, format!("{said:?}"));
    }
    let said = tokio::time::timeout(ANSWER_LIMIT, cut_files(session, &folder)).await;
    let is_whole = matches!(&said, Ok(Ok(said)) if *said == landed("Notes 4"));
    report.check("files cut half-way go on where they were", is_whole, format!("{said:?}"));
    let Some(saved) = saved else {
        return report.skip("what is saved is all there", "run with --saved on the sharing computer");
    };
    let mut names: Vec<_> =
        std::fs::read_dir(saved).into_iter().flatten().flatten().map(|entry| entry.file_name()).collect();
    names.sort();
    let text = std::fs::read_to_string(saved.join("Notes 2/latest")).unwrap_or_default();
    let is_all = names == ["Notes", "Notes 2", "Notes 3", "Notes 4"] && text == "hello";
    report.check("what is saved is all there, and nothing else", is_all, format!("{names:?}, {text:?}"));
}

// What is offered on the clipboard here, and what it gives as this type.
fn offered(kind: &str) -> (String, Vec<u8>) {
    let read = |arguments: &[&str]| Command::new("wl-paste").args(arguments).output().map(|out| out.stdout);
    let types = String::from_utf8(read(&["--list-types"]).unwrap_or_default()).unwrap_or_default();
    (types, read(&["--no-newline", "--type", kind]).unwrap_or_default())
}

// Files and a picture pasted, where the sharing computer's clipboard can be read.
async fn pastes(session: &Session, report: &mut Report) {
    let from = session.mark();
    let entry = |name: &str, size| {
        FileMessage::Entry { path: vec![name.to_owned()], changed: 0, item: FileItem::File { size, runs: false } }
    };
    let pasted = |name: &str| FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: name.to_owned() };
    let files = [
        FileMessage::Offer(sent(FilePurpose::PastedFiles, 2, 5)),
        entry("my note.txt", 5),
        FileMessage::Data(b"hello".to_vec()),
        entry("other", 0),
        FileMessage::Done,
    ];
    let said = tokio::time::timeout(ANSWER_LIMIT, send_files(session, &files)).await;
    let is_pasted = matches!(&said, Ok(Ok(said)) if *said == pasted("my note.txt"));
    report.check("files pasted are pasted", is_pasted, format!("{said:?}"));
    let (types, list) = offered("text/uri-list");
    let list = String::from_utf8_lossy(&list).into_owned();
    let first = list.lines().next().unwrap_or_default().trim_start_matches("file://").replace("%20", " ");
    report.check(
        "the copy is of files, and no text",
        types == "text/uri-list\nx-special/gnome-copied-files\n"
            && list.lines().count() == 2
            && std::fs::read(&first).is_ok_and(|bytes| bytes == b"hello"),
        format!("{types:?}: {list:?}"),
    );
    let gnome = String::from_utf8_lossy(&offered("x-special/gnome-copied-files").1).into_owned();
    report.check("and says copy to GNOME's programs", gnome.starts_with("copy\nfile:///"), format!("{gnome:?}"));

    // The let go is answered before the last word of the paste goes.
    let let_go = async {
        let (mut send, mut receive) = session.connection.open_bi().await?;
        send.write_all(&[Lane::File as u8]).await?;
        send_file(&mut send, &files[0]).await?;
        recv_file(&mut receive).await?;
        let from = session.mark();
        session.post(InputMessage::LetGo);
        let answered = |message: &ControlMessage| {
            matches!(message, ControlMessage::Clipboard(_) | ControlMessage::NothingCopied { .. }).then_some(())
        };
        session.control_within(from, ANSWER_LIMIT, answered).await;
        for message in &files[1..] {
            send_file(&mut send, message).await?;
        }
        recv_file(&mut receive).await
    };
    let said = tokio::time::timeout(ANSWER_LIMIT * 2, let_go).await;
    let (_, now) = offered("text/uri-list");
    report.check(
        "a paste never lands after a let go",
        matches!(said, Ok(Ok(FileMessage::Failed(FileFailure::Cancelled)))) && now == list.as_bytes(),
        format!("{said:?}"),
    );

    let png = b"\x89PNG\r\n\x1a\nnot much of a picture".to_vec();
    let size = png.len() as u64;
    let picture = [
        FileMessage::Offer(sent(FilePurpose::PastedPicture, 1, size)),
        entry("Picture.png", size),
        FileMessage::Data(png.clone()),
        FileMessage::Done,
    ];
    let said = tokio::time::timeout(ANSWER_LIMIT, send_files(session, &picture)).await;
    let (types, bytes) = offered("image/png");
    report.check(
        "a picture pasted is copied as it came",
        matches!(&said, Ok(Ok(said)) if *said == pasted("Picture.png")) && types == "image/png\n" && bytes == png,
        format!("{said:?}, {types:?}, {} bytes", bytes.len()),
    );
    let back = session
        .control_within(from, Duration::from_millis(400), |message| {
            matches!(message, ControlMessage::Clipboard(_)).then_some(())
        })
        .await;
    report.check("none of it is sent back as text", back.is_none(), "a copy crosses once");
}

// Files dropped on a window there, and dragged out of it.
async fn drags(session: &Session, report: &mut Report, said: Option<&Path>) -> Result<()> {
    let (Some(said), Some((x, y))) = (said, middle("echo-drags")) else {
        report.skip("drags", "run with --drags and the window that says what became of them");
        return Ok(());
    };
    let says = || std::fs::read_to_string(said).unwrap_or_default();
    // Files are let go and dragged on the display shown, whether or not its picture comes. The first has this place.
    let place = 1;
    let display = session
        .control_within(0, ANSWER_LIMIT, |message| match message {
            ControlMessage::Displays(displays) => displays.first().map(|display| display.id),
            _ => None,
        })
        .await;
    let (display, ..) = display.ok_or_else(|| anyhow!("no display to drag files on"))?;
    session.say(ControlMessage::Viewport { display, width: 0, height: 0, region: None, ask: 0 });
    settle().await;
    // Everything the window said, once it said this many lines.
    let heard = async |lines: usize| {
        let until = Instant::now() + ANSWER_LIMIT;
        while says().lines().count() < lines && Instant::now() < until {
            tokio::time::sleep(Duration::from_millis(5)).await;
        }
        says()
    };
    let point = |x: u16, y: u16| {
        session.post(InputMessage::Pointer { x, y, buttons: 1, sent: session.now(), place });
    };
    let press = |down: bool| {
        session.post(InputMessage::Click { button: 0, down, count: 1, x, y, sent: session.now(), place });
    };
    let drop = |name: &str| {
        let path = vec![name.to_owned()];
        let offer = FileOffer { purpose: FilePurpose::Dropped, x, y, items: 1, bytes: 5, name: name.to_owned() };
        [
            FileMessage::Offer(offer),
            FileMessage::Entry { path, changed: 0, item: FileItem::File { size: 5, runs: false } },
            FileMessage::Data(b"hello".to_vec()),
            FileMessage::Done,
        ]
    };
    let landed = |name: &str| FileMessage::Landed { outcome: FileOutcome::Dropped, name: name.to_owned() };
    // What is dragged out comes here as Echo's own window has it come.
    let brings = Brings::new(Arc::default(), Arc::default(), pasted_folder(), |_| {});
    let bringing = tokio::spawn(brings.clone().run(session.connection.clone()));

    let began = Instant::now();
    let answer = send_files(session, &drop("dropped.txt")).await?;
    let took = began.elapsed();
    let window = heard(1).await;
    let path = window.split_once("file://").and_then(|(_, rest)| rest.split_once('\'')).map(|(path, _)| path);
    let is_there = path.is_some_and(|path| std::fs::read(path).is_ok_and(|bytes| bytes == b"hello"));
    let is_right = answer == landed("dropped.txt") && is_there && !window.contains("Saved");
    report.check("files dropped on a program are taken by it", is_right, format!("{took:?}, {}", window.trim()));

    // The viewer did something else before they were all there.
    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    let late = drop("late.txt");
    send_file(&mut send, &late[0]).await?;
    recv_file(&mut receive).await?;
    press(true);
    press(false);
    settle().await;
    for message in &late[1..] {
        send_file(&mut send, message).await?;
    }
    let answer = recv_file(&mut receive).await?;
    let is_saved = answer == landed("late.txt") && heard(1).await.lines().count() == 1;
    report.check("files that come after another click are only saved", is_saved, format!("{answer:?}"));

    for (what, ends) in [
        ("files dragged out are offered, and nothing takes them there", "ended []"),
        ("a drag that comes back drops there", "took"),
    ] {
        let from = session.mark();
        let lines = says().lines().count();
        point(x, y);
        press(true);
        for step in 1..=10 {
            point(x - step * (x / 10), y);
            tokio::time::sleep(Duration::from_millis(16)).await;
        }
        let began = Instant::now();
        session.post(InputMessage::DraggedOut);
        let offered = session
            .control_within(from, ANSWER_LIMIT, |message| match message {
                ControlMessage::DragOffered { id, items } => Some((*id, items.clone())),
                _ => None,
            })
            .await;
        let took = began.elapsed();
        let Some(((id, items), ..)) = offered else {
            press(false);
            report.check(what, false, "nothing was offered");
            continue;
        };
        let shown: Vec<_> = items.iter().map(|item| (item.kind, &*item.name)).collect();
        let is_all = shown == [(DragItemKind::File, "a file.txt"), (DragItemKind::Folder, "Folder")];
        let mut is_fetched = true;
        if ends == "took" {
            for step in 1..=10 {
                point(step * (x / 10), y);
                tokio::time::sleep(Duration::from_millis(16)).await;
            }
        } else {
            let (hand, handed) = oneshot::channel();
            brings.carry(id, items.clone(), hand);
            let here = tokio::time::timeout(ANSWER_LIMIT, handed).await.ok().and_then(Result::ok);
            let files = here.map(|here| here.placed.send(()).map(|()| here.files).unwrap_or_default());
            let files = files.unwrap_or_default();
            let holds = |file: Option<PathBuf>| file.and_then(|file| std::fs::read(file).ok()).unwrap_or_default();
            is_fetched = holds(files.first().cloned()) == b"hello\n"
                && holds(files.get(1).map(|folder| folder.join("b"))) == b"there\n";
            key(session, 53, true, 0);
            key(session, 53, false, 0);
            point(x, 0);
        }
        press(false);
        let window = heard(lines + 1).await;
        let last = window.lines().skip(lines).collect::<Vec<_>>().join(", ");
        report.check(what, is_all && is_fetched && last.starts_with(ends), format!("{took:?}, {shown:?}, {last}"));
        settle().await;
    }
    bringing.abort();
    Ok(())
}

// Fetches what was offered, as a viewer does: what its files held, and what the computer said when it gave nothing.
async fn fetch(session: &Session, id: u32) -> Result<std::result::Result<Vec<u8>, FileMessage>> {
    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    send_file(&mut send, &FileMessage::Fetch { id }).await?;
    match recv_file(&mut receive).await? {
        FileMessage::Offer(_) => send_file(&mut send, &FileMessage::Accept).await?,
        said => return Ok(Err(said)),
    }
    fetch_rest(send, receive, Vec::new()).await
}

// Fetches one file whose stream ends within it, as when a link goes, and goes on with it on another.
async fn fetch_cut(session: &Session, id: u32) -> Result<std::result::Result<Vec<u8>, FileMessage>> {
    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    send_file(&mut send, &FileMessage::Fetch { id }).await?;
    let offer = match recv_file(&mut receive).await? {
        FileMessage::Offer(offer) => offer,
        said => return Ok(Err(said)),
    };
    send_file(&mut send, &FileMessage::Accept).await?;
    recv_file(&mut receive).await?;
    let FileMessage::Data(mut bytes) = recv_file(&mut receive).await? else { bail!("no bytes came") };
    bytes.truncate(5);
    send.finish()?;
    receive.stop(0u8.into())?;

    let (mut send, mut receive) = session.connection.open_bi().await?;
    send.write_all(&[Lane::File as u8]).await?;
    send_file(&mut send, &FileMessage::Resume(offer)).await?;
    let digest = Sha256::digest(&bytes).into();
    send_file(&mut send, &FileMessage::Held { item: 0, offset: bytes.len() as u64, digest }).await?;
    match recv_file(&mut receive).await? {
        FileMessage::From { offset } if offset == bytes.len() as u64 => fetch_rest(send, receive, bytes).await,
        said => Ok(Err(said)),
    }
}

async fn fetch_rest(
    mut send: SendStream,
    mut receive: RecvStream,
    mut bytes: Vec<u8>,
) -> Result<std::result::Result<Vec<u8>, FileMessage>> {
    let mut ungiven = 0;
    loop {
        let message = recv_file(&mut receive).await?;
        ungiven += message.cost();
        if ungiven >= 64 * 1024 {
            send_file(&mut send, &FileMessage::Credit { bytes: std::mem::take(&mut ungiven) as u32 }).await?;
        }
        match message {
            FileMessage::Entry { .. } => {}
            FileMessage::Data(more) => bytes.extend(more),
            FileMessage::Done => break,
            said => return Ok(Err(said)),
        }
    }
    let landed = FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: "copied".to_owned() };
    send_file(&mut send, &landed).await?;
    send.finish()?;
    Ok(Ok(bytes))
}

// What is copied there and brought here as Echo's own window does it, to the clipboard. Both have one clipboard here.
async fn brings(session: &Session, report: &mut Report) -> Result<()> {
    let folder = std::env::temp_dir().join(format!("echo brought {}", std::process::id()));
    std::fs::create_dir_all(&folder)?;
    let (tell, mut told) = mpsc::unbounded_channel();
    let here = Here::new();
    let brings =
        Brings::new(here.clone(), Arc::default(), pasted_folder(), move |report| drop(tell.send(report.stage)));
    let bringing = tokio::spawn(brings.clone().run(session.connection.clone()));
    // Two that come by themselves, the second after something else was copied here, and one that waits to be asked for.
    for (name, size, wanted) in [
        ("small", 3_000_000, bring::End::Copied),
        ("late", 3_000_000, bring::End::NewerHere),
        ("large", 40_000_000, bring::End::Copied),
    ] {
        tokio::time::sleep(Duration::from_millis(1200)).await;
        let bytes: Vec<u8> = (0..size / 4u32).flat_map(|at| (at / 9).to_le_bytes()).collect();
        let file = folder.join(name);
        std::fs::write(&file, &bytes)?;
        let address = format!("file://{}\r\n", file.display().to_string().replace(' ', "%20"));
        clipboard::write("text/uri-list", address.as_bytes());
        // One that keeps copies doesn't run here, so this change is the last.
        tokio::time::sleep(Duration::from_millis(100)).await;
        brings.let_go(here.made());
        let from = session.mark();
        session.post(InputMessage::LetGo);
        let offered = session
            .control_within(from, ANSWER_LIMIT, |message| match message {
                ControlMessage::FilesOffered { id, purpose, items, bytes, name } => {
                    Some(Offer { id: *id, purpose: *purpose, items: *items, bytes: *bytes, name: name.clone() })
                }
                _ => None,
            })
            .await;
        let Some((offer, ..)) = offered else {
            report.check("what is copied there comes here", false, name);
            continue;
        };
        let (id, began, mut asked) = (offer.id, Instant::now(), false);
        brings.offered(offer);
        if name == "late" {
            clipboard::write_text("newer");
        }
        let coming = async {
            while let Some(stage) = told.recv().await {
                match stage {
                    bring::Stage::Asking => {
                        asked = true;
                        brings.bring(id);
                    }
                    bring::Stage::Ended(end) => return Some(end),
                    _ => {}
                }
            }
            None
        };
        let end = tokio::time::timeout(Duration::from_secs(20), coming).await.ok().flatten();
        let copied = match clipboard::copied(true) {
            Copied::Goes(Shareable::Files(files)) => files.paths,
            _ => Vec::new(),
        };
        let is_here = copied.first().is_some_and(|here| {
            *here != file && here.ends_with(name) && std::fs::read(here).is_ok_and(|here| here == bytes)
        });
        report.check(
            &format!("what is copied there comes here: {name}"),
            end == Some(wanted) && asked == (name == "large") && is_here == (wanted == bring::End::Copied),
            format!("{end:?}, asked {asked}, in {:.2} s", began.elapsed().as_secs_f64()),
        );
    }
    bringing.abort();
    std::fs::remove_dir_all(&folder)?;
    Ok(())
}

// Files copied here and pasted there as Echo's own window does it, from the clipboard on.
async fn sends(session: &Session, report: &mut Report) -> Result<()> {
    let bytes: Vec<u8> = (0..3_000_000u32).flat_map(u32::to_le_bytes).collect();
    let folder = std::env::temp_dir().join(format!("echo sent {}", std::process::id()));
    std::fs::create_dir_all(folder.join("in"))?;
    std::fs::write(folder.join("in/numbers"), &bytes)?;
    std::fs::write(folder.join("note"), "hello")?;
    let address = format!("file://{}\r\n", folder.display().to_string().replace(' ', "%20"));
    clipboard::write("text/uri-list", address.as_bytes());

    let (tell, mut told) = mpsc::unbounded_channel();
    let (transfers, sending) =
        Transfers::new(session.connection.clone(), session.pacing.clone(), move |report| drop(tell.send(report)));
    let sending = tokio::spawn(sending);
    let paste = || {
        let Copied::Goes(Shareable::Files(files)) = clipboard::copied(true) else { bail!("no files are copied here") };
        transfers.send(What::Files(files), |_| {});
        Ok(())
    };
    // One that is cancelled on its way, and one waiting behind it.
    let copied = clipboard::copied(true);
    paste()?;
    paste()?;
    let (mut ends, mut shares) = (Vec::new(), 0);
    let going = async {
        while let Some(told) = told.recv().await {
            match told.stage {
                Stage::Going(share) if share > 0 && ends.is_empty() => transfers.cancel(),
                Stage::Going(_) => shares += 1,
                Stage::Ended(end) => ends.push(end),
            }
            if ends.len() == 2 {
                break;
            }
        }
        transfers.pasted().await;
    };
    let is_over = tokio::time::timeout(Duration::from_secs(30), going).await.is_ok();
    report.check(
        "a paste cancelled on its way lets the next one go",
        is_over && matches!(&ends[..], [End::Failed(FileFailure::Cancelled), End::Landed(FileOutcome::OnClipboard, _)]),
        format!("{ends:?}, {shares} words on the way"),
    );
    let list = String::from_utf8_lossy(&offered("text/uri-list").1).into_owned();
    let there = list.lines().next().unwrap_or_default().trim_start_matches("file://").replace("%20", " ");
    let there = PathBuf::from(there);
    report.check(
        "a folder pasted is whole there",
        there != folder
            && std::fs::read(there.join("in/numbers")).is_ok_and(|there| there == bytes)
            && std::fs::read(there.join("note")).is_ok_and(|there| there == b"hello"),
        format!("{}", there.display()),
    );
    report.check("and is another copy than the one it was", clipboard::copied(true) != copied, "copied there");
    // Dropped, while the display is held only until the offer is answered.
    let (held, holds) = (Arc::new(Mutex::new(Vec::new())), Arc::new(AtomicBool::new(true)));
    for is_shown in [true, false] {
        holds.store(is_shown, Ordering::Relaxed);
        let (held, holds) = (held.clone(), holds.clone());
        let aim = Box::new(move |hold: bool| {
            held.lock().unwrap_or_else(PoisonError::into_inner).push(hold);
            if !hold || holds.load(Ordering::Relaxed) { Ok(()) } else { Err(End::DisplayChanged) }
        });
        let paths = vec![folder.join("note"), folder.join("in")];
        transfers.send(What::Dropped { paths, at: (30_000, 40_000), aim }, |_| {});
        // Control stops, which stops pastes alone.
        transfers.cancel_pastes();
        let ended = async {
            while let Some(told) = told.recv().await {
                if let Stage::Ended(end) = told.stage {
                    return Some(end);
                }
            }
            None
        };
        let end = tokio::time::timeout(Duration::from_secs(20), ended).await.ok().flatten();
        let is_right = match &end {
            Some(End::Landed(FileOutcome::Dropped, name)) => is_shown && name.starts_with("note"),
            end => !is_shown && *end == Some(End::DisplayChanged),
        };
        report.check("a drop goes only to the display it was let go on", is_right, format!("{end:?}"));
    }
    let held = held.lock().unwrap_or_else(PoisonError::into_inner).clone();
    report.check("which is held until its offer is answered", held == [true, false, false, true], format!("{held:?}"));
    sending.abort();
    std::fs::remove_dir_all(&folder)?;
    Ok(())
}

// The round trips of the asks answered since then: their median, and the 95th percentile.
fn trips(session: &Session, since: Instant) -> String {
    let replies = session.replies.lock().unwrap();
    let mut trips: Vec<Duration> = replies.iter().filter(|(at, _)| *at >= since).map(|(_, trip)| *trip).collect();
    trips.sort_unstable();
    let at = |share: usize| trips.get(trips.len() * share / 100).copied().unwrap_or_default();
    format!("round trip {:.1?}, {:.1?} at the 95th percentile of {}", at(50), at(95), trips.len())
}

// Files and a picture copied on the sharing computer, fetched.
async fn fetches(session: &Session, report: &mut Report) -> Result<()> {
    // How much, to time a link by.
    let megabytes = std::env::var("ECHO_FETCH_MB").ok().and_then(|megabytes| megabytes.parse().ok()).unwrap_or(2);
    let bytes: Vec<u8> = (0..megabytes * 1_000_000 / 4).flat_map(|index: u32| index.to_le_bytes()).collect();
    let file = std::env::temp_dir().join(format!("echo stock {}", std::process::id()));
    std::fs::write(&file, &bytes)?;
    let png = b"\x89PNG\r\n\x1a\nanother picture".to_vec();
    let address = format!("file://{}\r\n", file.display().to_string().replace(' ', "%20"));
    let copies = [("text/uri-list", address.into_bytes(), bytes), ("image/png", png.clone(), png)];
    for (kind, copy, wanted) in copies {
        let before = Instant::now();
        tokio::time::sleep(Duration::from_secs(1)).await;
        let still = trips(session, before);
        clipboard::write(kind, &copy);
        let let_go = async || {
            let from = session.mark();
            session.post(InputMessage::LetGo);
            let answer = |message: &ControlMessage| match message {
                ControlMessage::FilesOffered { id, items: 1, bytes, .. } => Some(Some((*id, *bytes))),
                ControlMessage::NothingCopied { .. } => Some(None),
                _ => None,
            };
            session.control_within(from, ANSWER_LIMIT, answer).await.and_then(|(offered, ..)| offered)
        };
        let offered = let_go().await;
        let Some((id, size)) = offered else {
            report.check("what was copied there is offered", false, kind);
            continue;
        };
        let began = Instant::now();
        let given = if kind == "text/uri-list" { fetch(session, id).await? } else { fetch_cut(session, id).await? };
        let took = began.elapsed().as_secs_f64();
        report.check(
            "what was copied there is offered, and fetched whole",
            size == wanted.len() as u64 && given.as_ref() == Ok(&wanted),
            format!("{kind}, {size} bytes in {took:.2} s; {still} before, {} meanwhile", trips(session, began)),
        );
        let again = fetch(session, id).await?;
        report.check("but once", again == Err(FileMessage::Refuse(FileRefusal::Gone)), format!("{:?}", again.err()));
        let same = let_go().await;
        // Any sooner, it would be taken for a program that keeps copies.
        tokio::time::sleep(Duration::from_millis(1200)).await;
        clipboard::write(kind, &copy);
        let copied_again = let_go().await;
        report.check(
            "it is offered again only once it is copied again",
            same.is_none() && copied_again.is_some_and(|(_, bytes)| bytes == size),
            format!("{same:?}, then {copied_again:?}"),
        );
    }
    std::fs::remove_file(&file)?;
    Ok(())
}

// A locked computer takes its password, from a viewer it told may unlock it, and nothing else. What else was sent is
// for the lock screen's own record to show.
async fn unlocking(session: &Session, report: &mut Report, lock: &str, password: &str) {
    let locks = |from, limit, wanted| {
        session.control_within(from, limit, move |message| match message {
            ControlMessage::Notice(notice) if *notice == wanted => Some(()),
            _ => None,
        })
    };
    let heard = hears(session, 1).await;
    let from = session.mark();
    if lock.is_empty() {
        // The device locks it itself, with Omarchy's own shortcut: Control and Command are its Ctrl and Super.
        let (control, both) = (modifiers::CONTROL, modifiers::CONTROL | modifiers::COMMAND);
        let chord = [(59, true, control), (55, true, both), (37, true, both), (37, false, both)];
        for (code, down, held) in chord.into_iter().chain([(55, false, control), (59, false, 0)]) {
            key(session, code, down, held);
        }
    } else {
        let _ = Command::new("sh").args(["-c", lock]).status();
    }
    let locked = locks(from, Duration::from_secs(5), Notice::Locked).await;
    report.check("told that it is locked", locked.is_some(), format!("{locked:?}"));
    let after = locked.map_or(from, |found| found.1);
    if heard {
        let told = sound_said(session, from, 1).await;
        let again = [ask_sound(session, 2, None).await, ask_sound(session, 3, Some(SoundProfile::Tailnet)).await];
        let stops = told == Some(SoundAnswer::Stopped) && again == [Some(SoundAnswer::Off), Some(SoundAnswer::Denied)];
        report.check("sound stops at the lock", stops, format!("{told:?}; stopped and asked for again: {again:?}"));
    }
    let may = session
        .control_within(after, Duration::from_millis(1500), |message| match message {
            ControlMessage::MayUnlock(may) => Some(*may),
            _ => None,
        })
        .await
        .map(|found| found.0);
    println!("NOTE after that it hears MayUnlock {may:?}");

    // As an app that didn't know of the lock would.
    text(session, "typed at a locked computer");
    key(session, 36, true, 0);
    key(session, 36, false, 0);
    let unlock = |text: &str| session.post(InputMessage::Unlock { text: text.to_owned(), sent: session.now() });
    let from = session.mark();
    unlock("not the password");
    let missed = locks(from, Duration::from_millis(1500), Notice::Unlocked).await;
    report.check("a wrong password leaves it locked", missed.is_none(), "for 1.5 s");
    let (from, sent) = (session.mark(), Instant::now());
    unlock(password);
    let limit = if may == Some(true) { Duration::from_secs(8) } else { Duration::from_secs(2) };
    let unlocked = locks(from, limit, Notice::Unlocked).await;
    if may == Some(true) {
        let took = unlocked.map(|(.., at)| at.duration_since(sent));
        report.check("the right one unlocks it", took.is_some(), format!("after {took:?} (a viewer waits 8 s)"));
        let from = session.mark();
        text(session, "x");
        tokio::time::sleep(Duration::from_secs(2)).await;
        if heard {
            let off = ask_sound(session, 4, None).await;
            report.check("and comes again", hears(session, 5).await, format!("asked for once it is open, after {off:?}"));
        }
        report.check(
            "the picture comes again",
            session.frames_since(from) > 0,
            format!("{} frames in 2 s", session.frames_since(from)),
        );
    } else {
        report.check("a viewer that may not unlock it can't", unlocked.is_none(), "with the right password, for 2 s");
    }
}

fn clock_check(session: &Session, report: &mut Report) {
    let asked = session.asked.load(Ordering::Relaxed);
    let replies = session.replies.lock().unwrap();
    let longest = replies.windows(2).map(|pair| pair[1].0.duration_since(pair[0].0)).max().unwrap_or_default();
    report.check(
        "the clock is answered throughout",
        replies.len() as u32 + 2 >= asked && longest < Duration::from_millis(250),
        format!("{} of {asked} asks answered, longest gap {longest:?} (a viewer pauses the picture after 1 s)", replies.len()),
    );
}

async fn scenario(options: Options, name: String, identity: Identity, second: Option<Identity>) -> Result<Report> {
    let mut report = Report::default();

    // What a viewer does to see whether a computer is there: connect, open one stream, say nothing, leave.
    let began = Instant::now();
    match EchoLink::connect(&options.target, &identity, None, Duration::from_secs(2)).await {
        Ok((_, connection, key)) => {
            let stream = connection.open_bi().await;
            tokio::time::sleep(Duration::from_millis(300)).await;
            connection.close(0u32.into(), b"");
            report.check("looked for", stream.is_ok(), format!("answered in {:?}, key {}", began.elapsed(), &key.to_hex()[..16]));
        }
        Err(error) => report.check("looked for", false, format!("{error:#}")),
    }

    // The second viewer pairs now, so that it is let straight in when it comes to take the first one's place.
    if let Some(second) = &second {
        let other = Session::open(&options.target, second, "Second test viewer").await?;
        tokio::time::sleep(Duration::from_millis(300)).await;
        other.close();
        tokio::time::sleep(Duration::from_millis(300)).await;
    }

    let session = Session::open(&options.target, &identity, &name).await?;
    report.check("let in", true, format!("by \"{}\" {:?} after the first connection", session.host, began.elapsed()));
    let again = session
        .control_within(0, ANSWER_LIMIT, |message| match message {
            ControlMessage::Welcome { paired, .. } => Some(*paired),
            _ => None,
        })
        .await;
    report.check(
        "welcomed again once let in",
        matches!(again, Some((true, ..))),
        "the welcome inside the session is what starts a viewer's own asks",
    );

    if let Some([lock, password]) = options.lock.as_deref() {
        let display = session.control_within(0, ANSWER_LIMIT, |message| match message {
            ControlMessage::Displays(displays) => displays.first().cloned(),
            _ => None,
        });
        let display = display.await.context("no display to show")?.0;
        show(&session, &mut report, "the picture before the lock", display.id, (1280, 720), None, 1).await;
        unlocking(&session, &mut report, lock, password).await;
        session.close();
        // For the goodbye to go before this program does.
        tokio::time::sleep(Duration::from_millis(300)).await;
        return Ok(report);
    }

    if let Some([play, mute, refuse]) = options.sound.as_deref() {
        listening(&session, &mut report, play, mute, refuse).await;
        session.close();
        // For the goodbye to go before this program does.
        tokio::time::sleep(Duration::from_millis(300)).await;
        return Ok(report);
    }

    asks(&session, &mut report).await;
    files(&session, &mut report, options.saved.as_deref()).await;
    if options.desk != Desk::None {
        pastes(&session, &mut report).await;
        fetches(&session, &mut report).await?;
        sends(&session, &mut report).await?;
        if is_handheld() {
            report.skip("what is copied there comes here", "Echo's own window brings it, which is never an iPhone's");
        } else {
            brings(&session, &mut report).await?;
        }
        drags(&session, &mut report, options.drags.as_deref()).await?;
    }
    let (display, shown) = picture(&session, &mut report, &options).await?;
    pointer(&session, &mut report, &options, shown.place).await;
    typing(&session, &mut report, &options).await;
    copies(&session, &mut report, &options).await;
    actions(&session, &mut report, &options).await;
    clock_check(&session, &mut report);

    if options.quiet {
        // A viewer whose link stalls while it holds Shift: here it would stay held.
        key(&session, 56, true, 1);
        tokio::time::sleep(Duration::from_millis(100)).await;
        session.asks_time.store(false, Ordering::Relaxed);
        tokio::time::sleep(Duration::from_millis(6500)).await;
        session.asks_time.store(true, Ordering::Relaxed);
        key(&session, 56, false, 0);
        println!("NOTE the viewer went quiet for 6.5 s holding Shift: the host's log says whether it let go");
        tokio::time::sleep(Duration::from_millis(300)).await;
    }

    // The same viewer on a new connection, as one comes when its link stalls: the old link just closes.
    let from = session.mark();
    let next = Session::open(&options.target, &identity, &name).await?;
    let ended = session
        .wait(from, ANSWER_LIMIT, |event| match event {
            Event::Ended(why) => Some(why.clone()),
            _ => None,
        })
        .await;
    let told = session.log.lock().unwrap().iter().any(|(_, event)| {
        matches!(event, Event::Control(ControlMessage::Notice(Notice::Ended)))
    });
    report.check(
        "the same viewer's new connection takes over quietly",
        ended.is_some() && !told,
        format!("old link: {:?}; told the session ended: {told}", ended.map(|found| found.0)),
    );
    if let Some(started) = show(&next, &mut report, "picture on the new connection", display, (0, 0), None, 1).await {
        report.check("its first stream is place 1 again", started.place == 1, format!("place {}", started.place));
    }

    // Another viewer takes the place: this one is told its session ended.
    if let Some(second) = &second {
        let from = next.mark();
        let other = Session::open(&options.target, second, "Second test viewer").await?;
        let told = next
            .control_within(from, ANSWER_LIMIT, |message| {
                matches!(message, ControlMessage::Notice(Notice::Ended)).then_some(())
            })
            .await;
        report.check("another viewer takes the place, and this one is told", told.is_some(), "Notice(Ended)");
        let displays = other
            .control_within(0, ANSWER_LIMIT, |message| matches!(message, ControlMessage::Displays(_)).then_some(()))
            .await;
        report.check("the other viewer is served", displays.is_some(), "it was sent the displays");
        other.post(InputMessage::LetGo);
        tokio::time::sleep(Duration::from_millis(100)).await;
        other.close();
    } else {
        report.skip("another viewer takes the place", "run with --second-data");
        next.post(InputMessage::LetGo);
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    next.close();
    session.close();
    tokio::time::sleep(Duration::from_millis(200)).await;
    Ok(report)
}

pub fn run(options: Options) -> Result<()> {
    let name = std::env::var("ECHO_VIEWER_NAME").unwrap_or_else(|_| default_viewer_name());
    let identity = Identity::load_or_create()?;
    // The second viewer's key is kept in a data directory of its own; nothing else runs yet.
    let second = match &options.second_data {
        Some(data) => {
            let before = std::env::var_os("XDG_DATA_HOME");
            unsafe { std::env::set_var("XDG_DATA_HOME", data) };
            let made = Identity::load_or_create();
            match before {
                Some(before) => unsafe { std::env::set_var("XDG_DATA_HOME", before) },
                None => unsafe { std::env::remove_var("XDG_DATA_HOME") },
            }
            Some(made?)
        }
        None => None,
    };
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    let report = runtime.block_on(scenario(options, name, identity, second))?;
    println!("\n{} passed, {} failed, {} skipped", report.passed, report.failed, report.skipped);
    if report.failed > 0 {
        bail!("{} checks failed", report.failed);
    }
    Ok(())
}

/// Looks for each computer as Echo's viewers do: a connection, one stream opened, nothing said. Nothing is asked of
/// the person there; it only says whether Echo is sharing at that address, and by which key.
pub fn probe(targets: Vec<String>) -> Result<()> {
    let identity = Identity::load_or_create()?;
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    runtime.block_on(async {
        for target in targets {
            let began = Instant::now();
            match EchoLink::connect(&target, &identity, None, Duration::from_secs(3)).await {
                Ok((_, connection, key)) => {
                    let stream = connection.open_bi().await.is_ok();
                    tokio::time::sleep(Duration::from_millis(200)).await;
                    connection.close(0u32.into(), b"");
                    println!("{target}: Echo is sharing there (key {}, answered in {:?}, stream {stream})", key.to_hex(), began.elapsed());
                }
                Err(error) => println!("{target}: no Echo there: {error:#}"),
            }
        }
    });
    Ok(())
}

/// Pairs with a sharing computer by the code it shows, as an iPhone that scanned it does, and says how it answered:
/// `PAIRED`, `KNOWN` for a viewer it had already allowed, `REFUSED`, `USED` or `RAN OUT`.
pub fn scan(text: &str, at: Option<String>, wrong: bool) -> Result<()> {
    let mut invite = Invite::from_text(text.trim())?;
    if wrong {
        invite.secret[0] ^= 0xff;
    }
    let name = std::env::var("ECHO_VIEWER_NAME").unwrap_or_else(|_| default_viewer_name());
    let identity = Identity::load_or_create()?;
    let Some(address) = at.or(invite.address()) else {
        bail!("the code says nowhere to dial");
    };
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    runtime.block_on(async {
        // The computer that answers must be the one the code names.
        let key = crate::identity::KeyHash(invite.key);
        let mut link = EchoLink::dial(&address, &identity, Some(key), Duration::from_secs(5)).await?;
        let hello = ControlMessage::Hello { name: name.clone(), device: ViewerKind::IPhone };
        send_control(&mut link.control_tx, &hello).await?;
        let mut next = async |limit: u64| {
            let heard = recv_control(&mut link.control_rx, Lane::Control.max_body_len());
            tokio::time::timeout(Duration::from_secs(limit), heard).await?
        };
        let ControlMessage::Welcome { name: host, paired } = next(10).await? else {
            bail!("expected a welcome");
        };
        if paired {
            println!("KNOWN to \"{host}\"");
        } else {
            let proof = crate::invite::proof(&invite.secret, link.peer_key, link.local_key);
            send_control(&mut link.control_tx, &ControlMessage::PairInvite { proof }).await?;
            // As long as a viewer waits for the person at the computer.
            match next(65).await? {
                ControlMessage::PairResult { allowed: true } => match next(5).await? {
                    ControlMessage::Welcome { paired: true, .. } => println!("PAIRED with \"{host}\""),
                    other => bail!("allowed, then not welcomed: {other:?}"),
                },
                ControlMessage::PairResult { allowed: false } => println!("REFUSED by \"{host}\""),
                ControlMessage::InviteSpent(InviteSpent::Used) => println!("USED"),
                ControlMessage::InviteSpent(InviteSpent::RanOut) => println!("RAN OUT"),
                other => bail!("expected an answer to the code, received {other:?}"),
            }
        }
        // Said before this ends, so the computer hears that it left and doesn't hold its place until it times out.
        link.connection.close(0u32.into(), b"");
        tokio::time::sleep(Duration::from_millis(100)).await;
        Ok(())
    })
}
