//! Sharing this computer with Echo's viewers: it listens on Echo's port, lets in the viewers the person here allowed,
//! pairs a new one once the person here has said yes to it, and serves one viewer's session at a time. The rules
//! are the shared Mac's, in `Sources/EchoLink/Trust/Admission+SharedMac.swift` and `Sources/EchoHost`.

use crate::announce::{self, Announce};
use crate::drags::windows;
use crate::files::{Arrivals, Offers, Pacing, clear, echo_folder, pasted_folder, tidy};
use crate::freshness::Freshness;
use crate::host::{End, Host, Seated, tailnet_routes};
use crate::identity::{Identity, data_dir, default_viewer_name, pairing_code, pairing_commitment};
use crate::inject::{Injector, Terms};
use crate::picture::{Ask, Picture, Shown};
use crate::screen::{Display, Screens};
use crate::session::MonoClock;
use crate::showing::{Showing, Shows, Viewport};
use crate::sound::{self, Sounding};
use crate::transport::{
    self, ECHO_PORT, ViewerLink, recv_control, recv_control_known, recv_input_known, send_control, send_video,
};
use crate::turn::Turn;
use crate::wire::{
    ControlMessage, DisplayInfo, InputMessage, InviteSpent, Lane, Notice, VideoFrame, ViewerKind, WireError,
};
use anyhow::{Context, Result, bail};
use rand::RngCore;
use std::collections::HashMap;
use std::net::IpAddr;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::time::Duration;
use tokio::signal::unix::{SignalKind, signal};
use tokio::sync::{mpsc, watch};
use tracing::{info, warn};

// Every answer but the person's decision is immediate, so this only bounds a viewer that has gone quiet.
const ANSWER_LIMIT: Duration = Duration::from_secs(5);
// A hello or a pairing message fits in a few hundred bytes; nothing longer is read from a viewer not yet trusted.
const UNPAIRED_LONGEST: usize = 512;
// How long a viewer is given to close after it is told the session ended, so the notice isn't cut off.
const GOODBYE: Duration = Duration::from_millis(500);
// A viewer asks the time twenty times a second; one not heard for this long can't let go of what it holds, so it is let
// go for it: keys first, as one held repeats here, where a viewer that is heard would have stopped it. Then the
// modifiers and the buttons, as `HostSession` does, after as long as a viewer waits before it gives a link up.
const QUIET_KEYS: Duration = Duration::from_secs(1);
const QUIET: Duration = Duration::from_secs(5);

// The most connections waiting to be let in at once, from one address and from all. Not measured: a device looking for
// this computer and one opening it come a handful at a time (`DoorPace` counts them), so eight is room for two such
// devices behind one address, and 64 for eight addresses at their most.
const DOOR_EACH: usize = 8;
const DOOR_ALL: usize = 64;

/// The connections not let in yet, counted by where they come from: one device can't take every place, nor all of
/// them this computer's memory.
#[derive(Default)]
struct Door(Mutex<HashMap<IpAddr, usize>>);

/// A connection's place at the door, given back as it is let in or leaves.
struct Place {
    door: Arc<Door>,
    from: IpAddr,
}

impl Door {
    fn places(&self) -> MutexGuard<'_, HashMap<IpAddr, usize>> {
        self.0.lock().unwrap_or_else(PoisonError::into_inner)
    }

    // An IPv6 address counts by its /64, as one device can take any address in it. `DoorAddress`'s rule.
    fn enter(self: &Arc<Self>, from: IpAddr) -> Option<Place> {
        let from = match from.to_canonical() {
            IpAddr::V6(whole) => IpAddr::from((whole.to_bits() >> 64 << 64).to_be_bytes()),
            whole => whole,
        };
        let mut places = self.places();
        let taken = places.get(&from).copied().unwrap_or(0);
        if taken >= DOOR_EACH || places.values().sum::<usize>() >= DOOR_ALL {
            return None;
        }
        places.insert(from, taken + 1);
        Some(Place { door: self.clone(), from })
    }
}

impl Drop for Place {
    fn drop(&mut self) {
        let mut places = self.door.places();
        if let Some(taken) = places.get_mut(&self.from) {
            *taken -= 1;
            if *taken == 0 {
                places.remove(&self.from);
            }
        }
    }
}

/// A viewer that was let in.
struct Viewer {
    name: String,
    kind: ViewerKind,
}

// How a new viewer's asking ended.
enum Asked {
    Allowed,
    Refused,
    // The code it scanned is good no more.
    Spent(InviteSpent),
}

async fn next_unpaired(link: &mut ViewerLink) -> Result<ControlMessage> {
    tokio::time::timeout(ANSWER_LIMIT, recv_control(&mut link.control_rx, UNPAIRED_LONGEST))
        .await
        .context("the viewer went quiet")?
}

// Says something to a viewer on its way in, which is given no longer to take it than to answer: one that doesn't read
// can't keep the others waiting.
async fn say(link: &mut ViewerLink, message: &ControlMessage) -> Result<()> {
    tokio::time::timeout(ANSWER_LIMIT, send_control(&mut link.control_tx, message))
        .await
        .context("the viewer stopped reading")?
}

/// Answers the viewer's hello and, for a viewer the person here hasn't allowed yet, pairs once they allow it. A
/// viewer let in is welcomed once more, which is how it knows its session has begun.
async fn admit(link: &mut ViewerLink, host: &Host) -> Result<Viewer> {
    let viewer = let_in(link, host).await?;
    say(link, &ControlMessage::Welcome { name: host.name.clone(), paired: true }).await?;
    Ok(viewer)
}

async fn let_in(link: &mut ViewerLink, host: &Host) -> Result<Viewer> {
    let first = match next_unpaired(link).await {
        Ok(message) => message,
        Err(error) => {
            // A viewer of another version is welcomed with this one, so it can say which to update, and refused.
            if matches!(error.root_cause().downcast_ref::<WireError>(), Some(WireError::OtherVersion(_))) {
                let welcome = ControlMessage::Welcome { name: host.name.clone(), paired: false };
                let _ = say(link, &welcome).await;
            }
            return Err(error);
        }
    };
    let ControlMessage::Hello { name: said, device: kind } = first else {
        bail!("the viewer's first message was not a hello");
    };
    let viewer = if said.trim().is_empty() { "A viewer".to_owned() } else { said };
    let paired = host.allows(link.peer_key);
    say(link, &ControlMessage::Welcome { name: host.name.clone(), paired }).await?;
    if paired {
        return Ok(Viewer { name: viewer, kind });
    }

    let refuse = ControlMessage::PairResult { allowed: false };
    let asking = next_unpaired(link).await?;
    // A code good no more is said before anything else is looked at, so a viewer that scanned a stale one hears
    // that, not that another is pairing.
    if let ControlMessage::PairInvite { proof } = &asking
        && let Some(spent) = host.check(proof, link.peer_key)
    {
        say(link, &ControlMessage::InviteSpent(spent)).await?;
        bail!("\"{viewer}\" scanned a code that is good no more ({spent:?})");
    }
    if !matches!(asking, ControlMessage::PairCommit { .. } | ControlMessage::PairInvite { .. }) {
        bail!("expected a pairing commitment or a scanned code, received kind {}", asking.kind());
    }
    if !host.begin() {
        say(link, &refuse).await?;
        bail!("\"{viewer}\" was turned away: another viewer is pairing, or too many tried this minute");
    }
    let outcome = match asking {
        ControlMessage::PairCommit { commitment } => pair(link, &viewer, kind, commitment, host).await,
        ControlMessage::PairInvite { proof } => scanned(link, &viewer, kind, &proof, host).await,
        _ => unreachable!("only the two ways to pair get here"),
    };
    host.end_exchange();
    match outcome {
        Ok(Asked::Allowed) => {
            say(link, &ControlMessage::PairResult { allowed: true }).await?;
            Ok(Viewer { name: viewer, kind })
        }
        Ok(Asked::Refused) => {
            say(link, &refuse).await?;
            bail!("\"{viewer}\" was not allowed");
        }
        Ok(Asked::Spent(spent)) => {
            say(link, &ControlMessage::InviteSpent(spent)).await?;
            bail!("\"{viewer}\" scanned a code that is good no more ({spent:?})");
        }
        Err(error) => {
            let _ = say(link, &refuse).await;
            Err(error)
        }
    }
}

// The viewer committed to its value before seeing this computer's, so neither side can steer the code. Whether the
// person allowed it, once it is saved.
async fn pair(link: &mut ViewerLink, viewer: &str, kind: ViewerKind, commitment: [u8; 32], host: &Host) -> Result<Asked> {
    let mut value = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut value);
    say(link, &ControlMessage::PairValue { value }).await?;
    let ControlMessage::PairReveal { value: revealed } = next_unpaired(link).await? else {
        bail!("expected the viewer's pairing value");
    };
    if pairing_commitment(&revealed) != commitment {
        bail!("the viewer's pairing value doesn't match what it committed to");
    }
    let code = pairing_code(link.local_key, link.peer_key, &value, &revealed);
    if !host.ask(viewer, kind, Some(&code), link.connection.closed()).await {
        return Ok(Asked::Refused);
    }
    host.allow(link.peer_key, viewer, kind).context("saving the allowed viewer")?;
    Ok(Asked::Allowed)
}

// The viewer proved it read a code this computer shows: the code is used, and the person here is asked all the
// same, as reading the screen isn't sitting at it.
async fn scanned(link: &mut ViewerLink, viewer: &str, kind: ViewerKind, proof: &[u8; 32], host: &Host) -> Result<Asked> {
    if let Some(spent) = host.spend(proof, link.peer_key) {
        return Ok(Asked::Spent(spent));
    }
    if !host.ask(viewer, kind, None, link.connection.closed()).await {
        return Ok(Asked::Refused);
    }
    host.allow(link.peer_key, viewer, kind).context("saving the allowed viewer")?;
    Ok(Asked::Allowed)
}

fn info(display: Display) -> DisplayInfo {
    DisplayInfo {
        id: display.id,
        name: display.name,
        pixel_width: display.pixels.0,
        pixel_height: display.pixels.1,
        point_width: display.points.0,
        point_height: display.points.1,
    }
}

/// One viewer's session, from the moment it is let in until it leaves or `ended` says this computer ends it.
async fn serve(link: ViewerLink, viewer: Viewer, seated: Seated, host: Arc<Host>) -> Result<()> {
    let Seated { session, mut ended, may_hear, may_unlock, ask_sound, sound_asked } = seated;
    let ViewerLink {
        connection,
        peer_key,
        mut control_tx,
        mut control_rx,
        mut input_rx,
        mut video_tx,
        ..
    } = link;
    let turns = host.turns.clone();
    let turn = Turn::after(&turns, session);
    let clock = MonoClock::new();
    let (say, mut said) = mpsc::unbounded_channel::<ControlMessage>();
    // One frame waits here at most: the picture makes the next only once the viewer has the last.
    let (frames, mut encoded) = mpsc::channel::<VideoFrame>(1);
    let screens = tokio::task::spawn_blocking(Screens::open).await?;
    let locked = Arc::new(AtomicBool::new(screens.as_ref().is_ok_and(Screens::is_locked)));
    let picture = Arc::new(Picture::start(clock.clone(), frames, say.clone(), turn.clone())?);
    // How many times the viewer let go, went quiet or left, or this computer was locked: a paste offered before one
    // never lands after it.
    let breaks = Arc::new(AtomicU64::new(0));
    let offers = Arc::new(Offers::default());
    let injector = Arc::new(Injector::start(Terms {
        say: say.clone(),
        handheld: viewer.kind != ViewerKind::Mac,
        turn,
        locked: locked.clone(),
        may_unlock: may_unlock.clone(),
        offers: offers.clone(),
    })?);
    let viewer = viewer.name;

    let picture_fails = ask_sound.clone();
    let writer = tokio::spawn(async move {
        while let Some(message) = said.recv().await {
            // Sound goes only beside a picture, as from a Mac.
            if message == ControlMessage::Notice(Notice::PictureFailed) {
                let _ = picture_fails.send(sound::Ask::Stop);
            }
            send_control(&mut control_tx, &message).await?;
        }
        Ok::<(), anyhow::Error>(())
    });

    let stage = Arc::new(Stage {
        showing: Mutex::default(),
        picture: picture.clone(),
        injector: injector.clone(),
        host: host.clone(),
        session,
    });
    let locks = Arc::new(watch::Sender::new(0));
    let pacing = Arc::new(Pacing::new(clock.clone(), Some(say.clone())));
    let arrivals = Arrivals {
        host: host.clone(),
        viewer: peer_key,
        name: viewer.clone(),
        echo: echo_folder(),
        pasted: pasted_folder(),
        locked: locked.clone(),
        ended: ended.clone(),
        breaks: breaks.clone(),
        offers,
        pacing: pacing.clone(),
        locks: locks.clone(),
        acts: injector.acts(),
        windows,
        // Held only as it pastes: a transfer that is slow to end mustn't keep the input's thread.
        paste: {
            let injector = Arc::downgrade(&injector);
            Arc::new(move |paste| {
                if let Some(injector) = injector.upgrade() {
                    injector.paste(paste);
                }
            })
        },
        land: {
            let injector = Arc::downgrade(&injector);
            Arc::new(move |landing| {
                if let Some(injector) = injector.upgrade() {
                    injector.land(landing);
                }
            })
        },
    };
    let files = tokio::spawn(arrivals.serve(connection.clone()));

    let sounding = Sounding {
        host: host.clone(),
        session,
        viewer: viewer.clone(),
        connection: connection.clone(),
        say: say.clone(),
        locked: locked.clone(),
        locks: locks.subscribe(),
        may_hear,
    };
    let sounds = tokio::spawn(sounding.serve(sound_asked));

    let (shows, tells, stops) = (stage.clone(), say.clone(), breaks.clone());
    let screens = tokio::spawn(async move {
        if let Err(error) = follow(screens, &locked, &stops, &locks, may_unlock, &shows, &tells).await {
            warn!("The displays can't be followed: {error:#}");
            // A lock that can't be seen any more counts as one.
            locked.store(true, Ordering::Relaxed);
            locks_now(&stops, &locks, &shows);
            let _ = tells.send(ControlMessage::Notice(Notice::PictureFailed));
        }
    });

    // Asked of Tailscale once the viewer is let in, and said once; what the viewer asks of the tailnet is answered
    // only after.
    let (routes_said, routes_were_said) = watch::channel(false);
    let routes_say = say.clone();
    let routes = tokio::spawn(async move {
        let routes = tailnet_routes().await;
        if !routes.is_empty() {
            let _ = routes_say.send(ControlMessage::Routes(routes));
        }
        let _ = routes_said.send(true);
        // Held open, so those waiting on it aren't told it closed.
        std::future::pending::<()>().await;
    });

    let mut sender = tokio::spawn(async move {
        while let Some(frame) = encoded.recv().await {
            send_video(&mut video_tx, &frame).await?;
        }
        // Given back, so its lane stays open until the session is over: closing it would end the visit before the
        // viewer is told why.
        Ok::<_, anyhow::Error>(video_tx)
    });

    // When the viewer last asked the time, by this session's clock; zero until it has.
    let heard = Arc::new(AtomicU64::new(0));
    let (control_say, control_heard, control_clock) = (say.clone(), heard.clone(), clock.clone());
    let (shows, posts, asks_sound) = (picture.clone(), injector.clone(), ask_sound.clone());
    let mut control = tokio::spawn(async move {
        let clock = control_clock;
        loop {
            match recv_control_known(&mut control_rx, Lane::Control.max_body_len()).await? {
                // Answered at once, whatever the picture is doing: it is how the viewer knows this computer is there.
                ControlMessage::ClockProbe { id, sent } => {
                    let received = clock.now_ns();
                    control_heard.store(received.max(1), Ordering::Relaxed);
                    let reply = ControlMessage::ClockReply { id, sent, received, replied: clock.now_ns() };
                    let _ = control_say.send(reply);
                }
                ControlMessage::Viewport { display, width, height, region, ask } => {
                    let viewport = Viewport { display, width, height, region, ask };
                    stage.show(|showing| showing.viewport(viewport));
                }
                ControlMessage::KeyFrameRequest { generation } => shows.ask(Ask::KeyFrame(generation)),
                ControlMessage::FrameCap(cap) => shows.ask(Ask::Cap(cap)),
                ControlMessage::KeyRepeatWanted => posts.tell_pace(),
                // This computer names no other Macs on its tailnet.
                ControlMessage::TailnetWanted => {
                    let (mut said, say) = (routes_were_said.clone(), control_say.clone());
                    tokio::spawn(async move {
                        if said.wait_for(|said| *said).await.is_ok() {
                            let _ = say.send(ControlMessage::TailnetMacs(Vec::new()));
                        }
                    });
                }
                ControlMessage::SoundWanted { request, profile } => {
                    let _ = asks_sound.send(sound::Ask::Wanted { request, profile });
                }
                ControlMessage::SoundReady { epoch, .. } => _ = asks_sound.send(sound::Ask::Ready { epoch }),
                ControlMessage::Clipboard(text) => posts.copy(text),
                ControlMessage::KeepsSentFilesWanted => {
                    let _ = control_say.send(ControlMessage::KeepsSentFiles);
                }
                ControlMessage::ClockReply { sent, received, replied, .. } => pacing.heard(sent, received, replied),
                ControlMessage::Beat { .. } | ControlMessage::FocusWanted(_) => {}
                // What only the sharing side sends, and pairing, which has no place in a session.
                other => bail!("the viewer sent what only this computer may, kind {}", other.kind()),
            }
        }
        #[allow(unreachable_code)]
        Ok::<(), anyhow::Error>(())
    });

    let (quiet_clock, releases, quiets) = (clock.clone(), injector.clone(), breaks.clone());
    let quiet = tokio::spawn(async move {
        // The limit this silence has already been let go for; zero while the viewer is heard.
        let mut released = Duration::ZERO;
        loop {
            tokio::time::sleep(QUIET_KEYS / 4).await;
            let last = heard.load(Ordering::Relaxed);
            let silence = Duration::from_nanos(if last == 0 { 0 } else { quiet_clock.now_ns().saturating_sub(last) });
            let reached = passed(silence);
            if reached > released {
                if reached == QUIET {
                    warn!("The viewer has been quiet for {} s: all it held is let go", QUIET.as_secs());
                    quiets.fetch_add(1, Ordering::Relaxed);
                    releases.release();
                    // A mute that can't get here is as good as heard.
                    let _ = ask_sound.send(sound::Ask::Stop);
                } else {
                    warn!("The viewer has been quiet for {} s: the keys it held are let go", QUIET_KEYS.as_secs());
                    releases.release_keys();
                }
            }
            released = reached;
        }
    });

    let (acknowledged, posts) = (picture.clone(), injector.clone());
    let let_gos = breaks.clone();
    let mut input = tokio::spawn(async move {
        let mut freshness = Freshness::default();
        loop {
            let message = recv_input_known(&mut input_rx).await?;
            let is_fresh = freshness.admits(&message, clock.now_ns());
            if message == InputMessage::LetGo {
                let_gos.fetch_add(1, Ordering::Relaxed);
            }
            match message {
                InputMessage::FrameAck { id, .. } => acknowledged.ask(Ask::Acknowledged(id)),
                // Its key would be late, but its text is what the person copied last.
                InputMessage::Paste { text, .. } if !is_fresh => posts.copy(text),
                message if is_fresh => posts.post(message),
                _ => {}
            }
        }
        #[allow(unreachable_code)]
        Ok::<(), anyhow::Error>(())
    });

    let why = tokio::select! {
        result = &mut control => ending(result, "closed"),
        result = &mut input => ending(result, "closed"),
        result = &mut sender => ending(result, "the picture stopped"),
        _ = connection.closed() => "the viewer left".to_owned(),
        _ = ended.changed() => {
            if *ended.borrow() == End::HandOver {
                "its viewer came back on a new connection".to_owned()
            } else {
                // Nothing it sends is posted from now, what it holds is let go, and nothing more is captured for it. It
                // is told while every lane is still open, then given a moment to close.
                turns.stop(session);
                injector.stop();
                picture.ask(Ask::Stop);
                sounds.abort();
                let _ = say.send(ControlMessage::Notice(Notice::Ended));
                let _ = tokio::time::timeout(GOODBYE, connection.closed()).await;
                "this computer ended it".to_owned()
            }
        }
    };
    breaks.fetch_add(1, Ordering::Relaxed);
    for task in [&writer, &control, &input] {
        task.abort();
    }
    for task in [&routes, &quiet, &screens, &sounds] {
        task.abort();
    }
    sender.abort();
    // At once, and not once the files are done: a slow disk would keep a held key typing.
    injector.stop();
    picture.ask(Ask::Stop);
    connection.close(0u32.into(), b"session ended");
    // What was still arriving ends as its connection has.
    let _ = files.await;
    info!("The session with \"{viewer}\" is over: {why}");
    Ok(())
}

/// What the viewer shows, and all that is told of it.
struct Stage {
    showing: Mutex<Showing>,
    picture: Arc<Picture>,
    injector: Arc<Injector>,
    host: Arc<Host>,
    session: u64,
}

impl Stage {
    // Decided and told while it is held, so what two tasks show is told in the order it was decided.
    fn show(&self, decide: impl FnOnce(&mut Showing) -> Option<Shows>) {
        let mut showing = self.showing.lock().unwrap_or_else(PoisonError::into_inner);
        let Some((Viewport { width, height, region, ask, .. }, display, place)) = decide(&mut showing) else {
            return;
        };
        let id = display.id;
        info!("The viewer shows display {id} at {width}x{height}, {region:?} of it (viewport {ask})");
        self.host.showing(self.session, &display.name, width, height);
        self.injector.show(id, place);
        let shown = Shown { display: id, transform: display.transform, viewport: (width, height), region };
        self.picture.ask(Ask::Show { shown, ask, place });
    }
}

/// What a viewer was told of this computer's lock.
#[derive(Default)]
struct Lock {
    is_locked: bool,
    may_unlock: bool,
}

impl Lock {
    // What it is to be told now. The lock goes first, as leave to unlock ends for a viewer that hears of one, and is
    // said again in each lock, and never that there is none before there was.
    fn news(&mut self, is_locked: bool, may_unlock: bool) -> Vec<ControlMessage> {
        let mut news = Vec::new();
        if is_locked != self.is_locked {
            *self = Self { is_locked, may_unlock: false };
            news.push(ControlMessage::Notice(if is_locked { Notice::Locked } else { Notice::Unlocked }));
        }
        if is_locked && may_unlock != self.may_unlock {
            self.may_unlock = may_unlock;
            news.push(ControlMessage::MayUnlock(may_unlock));
        }
        news
    }
}

// What a lock ends: files on their way to a program, sound, and what is held down.
fn locks_now(breaks: &AtomicU64, locks: &watch::Sender<u64>, stage: &Stage) {
    breaks.fetch_add(1, Ordering::Relaxed);
    locks.send_modify(|count| *count += 1);
    stage.injector.release();
}

// Tells the viewer which displays there are, whether this computer is locked, and whether it may unlock it, at once and
// as any of them changes.
async fn follow(
    screens: Result<Screens>,
    locked: &AtomicBool,
    breaks: &AtomicU64,
    locks: &watch::Sender<u64>,
    mut may_unlock: watch::Receiver<bool>,
    stage: &Stage,
    say: &mpsc::UnboundedSender<ControlMessage>,
) -> Result<()> {
    let mut screens = screens?;
    let (mut displays, mut lock) = (None, Lock::default());
    loop {
        let is_locked = screens.is_locked();
        locked.store(is_locked, Ordering::Relaxed);
        if is_locked && !lock.is_locked {
            locks_now(breaks, locks, stage);
        }
        for news in lock.news(is_locked, *may_unlock.borrow_and_update()) {
            let _ = say.send(news);
        }
        let now = screens.displays();
        if displays.as_ref() != Some(&now) {
            displays = Some(now.clone());
            let told = if now.is_empty() {
                ControlMessage::Notice(Notice::PictureFailed)
            } else {
                ControlMessage::Displays(now.iter().cloned().map(info).collect())
            };
            let _ = say.send(told);
            stage.show(|showing| showing.displays(now));
        }
        tokio::select! {
            changed = screens.changed() => changed?,
            // None once another session took this one's place, which is about to end.
            Ok(()) = may_unlock.changed() => {}
        }
    }
}

// The longest of the two limits this silence has passed; zero before the first.
fn passed(silence: Duration) -> Duration {
    [QUIET, QUIET_KEYS].into_iter().find(|limit| silence > *limit).unwrap_or_default()
}

// Why the session's task ended: what went wrong, or the words for one that only finished.
fn ending<T>(result: std::result::Result<Result<T>, tokio::task::JoinError>, finished: &str) -> String {
    match result.context("a session task stopped") {
        Ok(Ok(_)) => finished.to_owned(),
        Ok(Err(error)) | Err(error) => format!("{error:#}"),
    }
}

// Closing drops what the viewer hasn't read yet, what it was just told too: it is given a moment to read that and
// leave by itself.
async fn turn_away(link: &ViewerLink) {
    let _ = tokio::time::timeout(GOODBYE, link.connection.closed()).await;
    link.connection.close(0u32.into(), b"not let in");
}

/// Shares this computer until the person here turns sharing off or the process is stopped.
pub fn run(name: Option<String>, port: Option<u16>, announce_as: Option<String>) -> Result<()> {
    let name = name.unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create()?;
    let runtime = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()
        .context("creating tokio runtime")?;
    runtime.block_on(async move {
        let endpoint = transport::listen(&identity, port.unwrap_or(ECHO_PORT))?;
        let port = endpoint.local_addr()?.port();
        println!("Sharing this computer as \"{name}\" on UDP port {port}.");
        let host = Host::new(name, identity.key_hash, port, data_dir()?.join("allowed.json"));
        host.hear_terminal();
        // Only once the port is this one's: a second copy fails above, and leaves the first one's panel alone.
        let panel = host.clone();
        tokio::spawn(async move {
            if let Err(error) = panel.serve_panel().await {
                warn!("Echo's panel can't be answered, only this terminal: {error:#}");
            }
        });
        // A Mac dials Echo's own port and no other, so a copy on another port is announced only where a test names a
        // service of its own.
        let announced = match announce_as {
            Some(service) => Some(Announce::start(&host.name, &service, port)),
            None if port == ECHO_PORT => Some(Announce::start(&host.name, announce::SERVICE, port)),
            None => None,
        };
        tokio::task::spawn_blocking(|| {
            let pasted = pasted_folder();
            echo_folder().iter().chain(&pasted).for_each(|folder| clear(folder));
            pasted.iter().for_each(|folder| tidy(folder));
        });
        let (mut interrupted, mut terminated) = (signal(SignalKind::interrupt())?, signal(SignalKind::terminate())?);

        let door = Arc::new(Door::default());
        loop {
            let incoming = tokio::select! {
                incoming = endpoint.accept() => incoming,
                _ = host.quit() => None,
                _ = interrupted.recv() => None,
                _ = terminated.recv() => None,
            };
            let Some(incoming) = incoming else {
                break;
            };
            let Some(place) = door.enter(incoming.remote_address().ip()) else {
                incoming.refuse();
                continue;
            };
            let host = host.clone();
            tokio::spawn(async move {
                let mut link = match transport::accept(incoming, host.key).await {
                    Ok(link) => link,
                    // A viewer looking for this computer connects, opens nothing and leaves: that is all it asks.
                    Err(error) => return info!("A connection opened no session: {error:#}"),
                };
                let viewer = match admit(&mut link, &host).await {
                    Ok(viewer) => viewer,
                    Err(error) => {
                        turn_away(&link).await;
                        return warn!("A viewer wasn't let in: {error:#}");
                    }
                };
                // The session running, if any, ends: a viewer let in takes its place.
                let Some(seated) = host.connected(link.peer_key, &viewer.name, viewer.kind) else {
                    // Told as one whose session ended here is, so it doesn't come straight back.
                    let _ = say(&mut link, &ControlMessage::Notice(Notice::Ended)).await;
                    turn_away(&link).await;
                    return info!("\"{}\" was kept out: its session was stopped here, or it was forgotten", viewer.name);
                };
                drop(place);
                link.open_wide();
                info!("\"{}\" is connected ({:?})", viewer.name, viewer.kind);
                let session = seated.session;
                if let Err(error) = serve(link, viewer, seated, host.clone()).await {
                    warn!("The session failed: {error:#}");
                }
                host.left(session);
            });
        }

        // The panel sees at once that sharing is off; a viewer here is told its session ended before the port closes.
        host.close_panel();
        if let Some(announced) = announced {
            announced.stop().await;
        }
        if host.stop().is_ok() {
            tokio::time::sleep(GOODBYE * 2).await;
        }
        endpoint.close(0u32.into(), b"sharing stopped");
        let _ = tokio::time::timeout(GOODBYE, endpoint.wait_idle()).await;
        // Nothing is kept once sharing stops.
        host.kept.clear(GOODBYE).await;
        println!("This computer is no longer shared.");
        Ok(())
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn one_address_cant_take_every_place_at_the_door() {
        let door = Arc::new(Door::default());
        let (crowd, phone) = (IpAddr::from([10, 0, 0, 1]), IpAddr::from([10, 0, 0, 2]));
        let mut held: Vec<Place> = (0..DOOR_EACH).map(|_| door.enter(crowd).unwrap()).collect();
        assert!(door.enter(crowd).is_none());
        assert!(door.enter(phone).is_some());
        held.pop();
        assert!(door.enter(crowd).is_some(), "one that leaves gives its place back");
    }

    #[test]
    fn a_viewer_hears_of_the_lock_then_whether_it_may_unlock_it() {
        let mut lock = Lock::default();
        let (locked, unlocked) = (ControlMessage::Notice(Notice::Locked), ControlMessage::Notice(Notice::Unlocked));
        assert_eq!(lock.news(false, true), []);
        assert_eq!(lock.news(true, true), [locked.clone(), ControlMessage::MayUnlock(true)]);
        assert_eq!(lock.news(true, true), []);
        assert_eq!(lock.news(true, false), [ControlMessage::MayUnlock(false)]);
        assert_eq!(lock.news(true, true), [ControlMessage::MayUnlock(true)]);
        assert_eq!(lock.news(false, true), std::slice::from_ref(&unlocked));
        // Said again in the next lock; one that may not hears only of the lock.
        assert_eq!(lock.news(true, true), [locked.clone(), ControlMessage::MayUnlock(true)]);
        assert_eq!(lock.news(false, false), [unlocked]);
        assert_eq!(lock.news(true, false), [locked]);
    }

    #[test]
    fn a_silent_viewers_keys_go_after_a_second_and_the_rest_after_five() {
        assert_eq!(passed(Duration::from_millis(900)), Duration::ZERO);
        assert_eq!(passed(Duration::from_millis(1100)), QUIET_KEYS);
        assert_eq!(passed(Duration::from_millis(5100)), QUIET);
    }

    #[test]
    fn an_ipv6_network_counts_as_one_address() {
        let door = Arc::new(Door::default());
        let at = |network, last| IpAddr::from([0xfd00, 0, 0, network, 0, 0, 0, last]);
        let _held: Vec<Place> = (0..DOOR_EACH).map(|n| door.enter(at(1, n as u16)).unwrap()).collect();
        assert!(door.enter(at(1, 99)).is_none());
        assert!(door.enter(at(2, 1)).is_some());
    }

    #[test]
    fn many_addresses_together_fill_the_door() {
        let door = Arc::new(Door::default());
        let held: Vec<Place> = (0..DOOR_ALL).map(|n| door.enter(IpAddr::from([10, 0, 1, n as u8])).unwrap()).collect();
        assert!(door.enter(IpAddr::from([10, 0, 0, 2])).is_none());
        drop(held);
        assert!(door.enter(IpAddr::from([10, 0, 0, 2])).is_some());
    }
}
