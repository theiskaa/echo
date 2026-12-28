//! Sharing this computer with Echo's viewers: it listens on Echo's port, lets in the viewers the person here allowed,
//! pairs a new one once the person here has said yes to it, and serves one viewer's session at a time. The rules
//! are the shared Mac's, in `Sources/EchoLink/Trust/Admission+SharedMac.swift` and `Sources/EchoHost`.

use crate::announce::{self, Announce};
use crate::host::{AllowedViewers, End, Host, tailnet_routes};
use crate::identity::{Identity, default_viewer_name, pairing_code, pairing_commitment};
use crate::inject::Injector;
use crate::picture::{Ask, Picture};
use crate::screen;
use crate::session::MonoClock;
use crate::transport::{
    self, ECHO_PORT, ViewerLink, recv_control, recv_control_known, recv_input_known, send_control, send_video,
};
use crate::wire::{
    ControlMessage, DisplayInfo, InputMessage, InviteSpent, Lane, Notice, SoundAnswer, VideoFrame, ViewerKind,
    WireError,
};
use anyhow::{Context, Result, bail};
use rand::RngCore;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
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
// A viewer asks the time twenty times a second; one not heard for this long can't let go of what it holds, so it
// is let go for it, and a key held doesn't go on repeating here.
const QUIET: Duration = Duration::from_secs(1);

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

/// Answers the viewer's hello and, for a viewer the person here hasn't allowed yet, pairs once they allow it. A
/// viewer let in is welcomed once more, which is how it knows its session has begun.
async fn admit(link: &mut ViewerLink, host: &Host) -> Result<Viewer> {
    let viewer = let_in(link, host).await?;
    send_control(&mut link.control_tx, &ControlMessage::Welcome { name: host.name.clone(), paired: true }).await?;
    Ok(viewer)
}

async fn let_in(link: &mut ViewerLink, host: &Host) -> Result<Viewer> {
    let first = match next_unpaired(link).await {
        Ok(message) => message,
        Err(error) => {
            // A viewer of another version is welcomed with this one, so it can say which to update, and refused.
            if matches!(error.root_cause().downcast_ref::<WireError>(), Some(WireError::OtherVersion(_))) {
                let welcome = ControlMessage::Welcome { name: host.name.clone(), paired: false };
                let _ = send_control(&mut link.control_tx, &welcome).await;
            }
            return Err(error);
        }
    };
    let ControlMessage::Hello { name: said, device: kind } = first else {
        bail!("the viewer's first message was not a hello");
    };
    let viewer = if said.trim().is_empty() { "A viewer".to_owned() } else { said };
    let paired = AllowedViewers::allows(link.peer_key);
    send_control(&mut link.control_tx, &ControlMessage::Welcome { name: host.name.clone(), paired }).await?;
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
        send_control(&mut link.control_tx, &ControlMessage::InviteSpent(spent)).await?;
        bail!("\"{viewer}\" scanned a code that is good no more ({spent:?})");
    }
    if !matches!(asking, ControlMessage::PairCommit { .. } | ControlMessage::PairInvite { .. }) {
        bail!("expected a pairing commitment or a scanned code, received {asking:?}");
    }
    if !host.begin() {
        send_control(&mut link.control_tx, &refuse).await?;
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
            send_control(&mut link.control_tx, &ControlMessage::PairResult { allowed: true }).await?;
            Ok(Viewer { name: viewer, kind })
        }
        Ok(Asked::Refused) => {
            send_control(&mut link.control_tx, &refuse).await?;
            bail!("\"{viewer}\" was not allowed");
        }
        Ok(Asked::Spent(spent)) => {
            send_control(&mut link.control_tx, &ControlMessage::InviteSpent(spent)).await?;
            bail!("\"{viewer}\" scanned a code that is good no more ({spent:?})");
        }
        Err(error) => {
            let _ = send_control(&mut link.control_tx, &refuse).await;
            Err(error)
        }
    }
}

// The viewer committed to its value before seeing this computer's, so neither side can steer the code. Whether the
// person allowed it, once it is saved.
async fn pair(link: &mut ViewerLink, viewer: &str, kind: ViewerKind, commitment: [u8; 32], host: &Host) -> Result<Asked> {
    let mut value = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut value);
    send_control(&mut link.control_tx, &ControlMessage::PairValue { value }).await?;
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
    AllowedViewers::remember(link.peer_key, viewer, kind).context("saving the allowed viewer")?;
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
    AllowedViewers::remember(link.peer_key, viewer, kind).context("saving the allowed viewer")?;
    Ok(Asked::Allowed)
}

fn display_infos() -> Vec<DisplayInfo> {
    match screen::displays() {
        Ok(displays) => displays
            .into_iter()
            .map(|display| DisplayInfo {
                id: display.id,
                name: display.name,
                pixel_width: display.pixels.0,
                pixel_height: display.pixels.1,
                point_width: display.points.0,
                point_height: display.points.1,
            })
            .collect(),
        Err(error) => {
            warn!("The displays couldn't be listed: {error:#}");
            Vec::new()
        }
    }
}

/// One viewer's session, from the moment it is let in until it leaves or `ended` says this computer ends it.
async fn serve(link: ViewerLink, viewer: Viewer, mut ended: watch::Receiver<End>, host: Arc<Host>, session: u64) -> Result<()> {
    let ViewerLink {
        connection,
        mut control_tx,
        mut control_rx,
        mut input_rx,
        mut video_tx,
        ..
    } = link;
    let clock = MonoClock::new();
    let (say, mut said) = mpsc::unbounded_channel::<ControlMessage>();
    // One frame waits here at most: the picture makes the next only once the viewer has the last.
    let (frames, mut encoded) = mpsc::channel::<VideoFrame>(1);
    let picture = Arc::new(Picture::start(clock.clone(), frames, say.clone())?);
    // An iPhone or iPad has no moment it lets go of this computer as a Mac's window does, so it is sent what is
    // copied here as it is made.
    let injector = Arc::new(Injector::start(say.clone(), viewer.kind != ViewerKind::Mac)?);
    let viewer = viewer.name;

    let writer = tokio::spawn(async move {
        while let Some(message) = said.recv().await {
            send_control(&mut control_tx, &message).await?;
        }
        Ok::<(), anyhow::Error>(())
    });

    let displays = tokio::task::spawn_blocking(display_infos).await.unwrap_or_default();
    let listed: Vec<(u32, String)> = displays.iter().map(|display| (display.id, display.name.clone())).collect();
    if displays.is_empty() {
        let _ = say.send(ControlMessage::Notice(Notice::PictureFailed));
    } else {
        let _ = say.send(ControlMessage::Displays(displays));
    }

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

    // A file's stream is refused by resetting it: nothing is taken from a viewer or given to one yet.
    let streams = connection.clone();
    let files = tokio::spawn(async move {
        while let Ok((mut send, mut receive)) = streams.accept_bi().await {
            let _ = send.reset(0u32.into());
            let _ = receive.stop(0u32.into());
        }
    });

    let sender = tokio::spawn(async move {
        while let Some(frame) = encoded.recv().await {
            send_video(&mut video_tx, &frame).await?;
        }
        Ok::<(), anyhow::Error>(())
    });

    // When the viewer last asked the time, by this session's clock; zero until it has.
    let heard = Arc::new(AtomicU64::new(0));
    let (control_say, control_heard, control_clock) = (say.clone(), heard.clone(), clock.clone());
    let (shows, posts) = (picture.clone(), injector.clone());
    let control = tokio::spawn(async move {
        let clock = control_clock;
        // The display last shown and its place: a number that changes with the display, which the pointer's
        // messages name, so one sent for a display shown before lands nowhere.
        let (mut placed, mut place) = (None, 0u32);
        loop {
            match recv_control_known(&mut control_rx, Lane::Control.max_body_len()).await? {
                // Answered at once, whatever the picture is doing: it is how the viewer knows this computer is there.
                ControlMessage::ClockProbe { id, sent } => {
                    let received = clock.now_ns();
                    control_heard.store(received.max(1), Ordering::Relaxed);
                    let reply = ControlMessage::ClockReply { id, sent, received, replied: clock.now_ns() };
                    let _ = control_say.send(reply);
                }
                ControlMessage::Viewport { display: asked, width, height, region, ask } => {
                    // A display this computer doesn't have is its first.
                    let Some((shown, named)) = listed.iter().find(|(id, _)| *id == asked).or(listed.first()) else {
                        continue;
                    };
                    let shown = *shown;
                    host.showing(session, named, width, height);
                    if placed != Some(shown) {
                        placed = Some(shown);
                        place = place.wrapping_add(1);
                    }
                    info!("The viewer shows display {shown} at {width}x{height}, {region:?} of it (viewport {ask})");
                    posts.show(shown, place);
                    shows.ask(Ask::Show { display: shown, width, height, region, ask, place });
                }
                ControlMessage::KeyFrameRequest { generation } => shows.ask(Ask::KeyFrame(generation)),
                ControlMessage::FrameCap(cap) => shows.ask(Ask::Cap(cap)),
                // No pace: a key held here repeats as this computer's own keys do, so the viewer sends none.
                ControlMessage::KeyRepeatWanted => {
                    let _ = control_say.send(ControlMessage::KeyRepeatPace { delay_us: 0, interval_us: 0 });
                }
                // This computer names no other Macs on its tailnet.
                ControlMessage::TailnetWanted => {
                    let (mut said, say) = (routes_were_said.clone(), control_say.clone());
                    tokio::spawn(async move {
                        if said.wait_for(|said| *said).await.is_ok() {
                            let _ = say.send(ControlMessage::TailnetMacs(Vec::new()));
                        }
                    });
                }
                // No sound is sent yet: asked for, it is unavailable; told to stop, it is off.
                ControlMessage::SoundWanted { request, profile } => {
                    let answer = if profile.is_some() { SoundAnswer::Unavailable } else { SoundAnswer::Off };
                    let _ = control_say.send(ControlMessage::SoundState { request, answer });
                }
                ControlMessage::Clipboard(text) => posts.copy(text),
                // Not answering whether sent files are kept is how a computer that takes none says so.
                ControlMessage::ClockReply { .. }
                | ControlMessage::Beat { .. }
                | ControlMessage::FocusWanted(_)
                | ControlMessage::KeepsSentFilesWanted
                | ControlMessage::SoundReady { .. } => {}
                // What only the sharing side sends, and pairing, which has no place in a session.
                other => bail!("the viewer sent what only this computer may: {other:?}"),
            }
        }
        #[allow(unreachable_code)]
        Ok::<(), anyhow::Error>(())
    });

    let (quiet_clock, releases) = (clock.clone(), injector.clone());
    let quiet = tokio::spawn(async move {
        let mut released = false;
        loop {
            tokio::time::sleep(QUIET / 4).await;
            let last = heard.load(Ordering::Relaxed);
            let is_quiet = last != 0 && quiet_clock.now_ns().saturating_sub(last) > QUIET.as_nanos() as u64;
            if is_quiet && !released {
                warn!("The viewer has gone quiet: what it held is let go");
                releases.release();
            }
            released = is_quiet;
        }
    });

    let (acknowledged, posts) = (picture.clone(), injector.clone());
    let input = tokio::spawn(async move {
        loop {
            match recv_input_known(&mut input_rx).await? {
                InputMessage::FrameAck { id, .. } => acknowledged.ask(Ask::Acknowledged(id)),
                message => posts.post(message),
            }
        }
        #[allow(unreachable_code)]
        Ok::<(), anyhow::Error>(())
    });

    let why = tokio::select! {
        result = control => format!("{:#}", flatten(result).err().unwrap_or_else(|| anyhow::anyhow!("closed"))),
        result = input => format!("{:#}", flatten(result).err().unwrap_or_else(|| anyhow::anyhow!("closed"))),
        result = sender => format!("{:#}", flatten(result).err().unwrap_or_else(|| anyhow::anyhow!("the picture stopped"))),
        _ = connection.closed() => "the viewer left".to_owned(),
        _ = ended.changed() => {
            if *ended.borrow() == End::HandOver {
                "its viewer came back on a new connection".to_owned()
            } else {
                // Said while every lane is still open, then the viewer is given a moment to close.
                let _ = say.send(ControlMessage::Notice(Notice::Ended));
                let _ = tokio::time::timeout(GOODBYE, connection.closed()).await;
                "this computer ended it".to_owned()
            }
        }
    };
    writer.abort();
    for task in [&routes, &files, &quiet] {
        task.abort();
    }
    connection.close(0u32.into(), b"session ended");
    info!("The session with \"{viewer}\" is over: {why}");
    Ok(())
}

fn flatten(result: std::result::Result<Result<()>, tokio::task::JoinError>) -> Result<()> {
    result.context("a session task stopped")?
}

/// Shares this computer until the person here turns sharing off or the process is stopped.
pub fn run(name: Option<String>, port: Option<u16>, announce_as: Option<String>) -> Result<()> {
    let name = name.unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create(&name)?;
    let runtime = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()
        .context("creating tokio runtime")?;
    runtime.block_on(async move {
        let endpoint = transport::listen(&identity, port.unwrap_or(ECHO_PORT))?;
        let port = endpoint.local_addr()?.port();
        println!("Sharing this computer as \"{name}\" on UDP port {port}.");
        let host = Host::new(name, identity.key_hash, port);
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
        let (mut interrupted, mut terminated) = (signal(SignalKind::interrupt())?, signal(SignalKind::terminate())?);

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
                        // Closing drops what it hasn't read yet, the no it was just sent too: it is given a
                        // moment to read that and leave by itself.
                        let _ = tokio::time::timeout(GOODBYE, link.connection.closed()).await;
                        link.connection.close(0u32.into(), b"not let in");
                        return warn!("A viewer wasn't let in: {error:#}");
                    }
                };
                info!("\"{}\" is connected ({:?})", viewer.name, viewer.kind);
                // The session running, if any, ends: a viewer let in takes its place.
                let (session, ended) = host.connected(link.peer_key, &viewer.name, viewer.kind);
                if let Err(error) = serve(link, viewer, ended, host.clone(), session).await {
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
        println!("This computer is no longer shared.");
        Ok(())
    })
}
