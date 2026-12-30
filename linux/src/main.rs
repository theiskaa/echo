mod aim;
mod announce;
mod backlog;
mod carry;
mod changes;
mod chrome;
mod clipboard;
mod copies;
mod decode;
mod drags;
mod drop;
mod encode;
mod files;
mod found;
mod freshness;
mod host;
mod identity;
mod inhibit;
mod inject;
mod invite;
mod keymap;
mod lock_notify;
mod output;
mod paint;
mod picture;
mod render;
mod screen;
mod session;
mod share;
mod shortcuts;
mod showing;
mod sound;
mod stock;
mod tailscale;
mod timing;
mod transport;
mod turn;
mod upright;
mod watch;
mod wire;

use crate::carry::{Carry, Step};
use crate::chrome::{Action, Chrome, Facts, Files, Guest, Machine, Side, SideRow, UnlockTry};
use crate::drop::{Dragged, Drops, Landed};
use crate::files::bring::Brought;
use crate::found::Found;
use crate::identity::{Identity, PairedStore, default_viewer_name};
use crate::inhibit::ShortcutInhibitor;
use crate::keymap::{
    CmdKeyMode, is_cmd_v, macos_keycode_for_modifier_bit, repeats, resolve_key, to_echo_modifiers,
};
use crate::render::{Renderer, ScaleMode};
use crate::session::{FrameSlot, SessionCommand, StatusInfo, UiEvent, spawn_session};
use crate::transport::EchoLink;
use crate::wire::{
    InputMessage, Password, PointerShape, ScrollMomentum, ScrollPhase, TYPED_TEXT_MAX_BYTES, modifiers,
    pointer_buttons,
};

pub(crate) enum AppEvent {
    /// Files let go on the picture there, while it showed this place, under their number at `Drops`: none when they
    /// couldn't be read or aren't on this computer.
    Dropped { number: u32, files: Option<Vec<PathBuf>>, at: (u16, u16), place: u32, controls: Arc<AtomicBool> },
    /// The files that were dragged out of the picture under this number are here, or won't come.
    Carried(u32, Option<Brought>),
    Ui(UiEvent),
    /// The computers a look has found so far.
    Listed(Vec<Found>),
    /// A look is over: what it found, or none where it couldn't look.
    Looked(Option<Vec<Found>>),
    /// What this computer shares, as its host says it; none while it isn't shared.
    Host(Option<serde_json::Value>),
    /// Something asked of this computer's sharing wasn't done: what to say of it.
    HostRefused(&'static str),
    /// What is copied here, for the password being typed.
    Pasted(String),
}
use anyhow::{Context, Result, bail};
use clap::{Parser, Subcommand, ValueEnum};
use std::collections::{BTreeSet, HashMap};
use std::io::{self, Write};
use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};
use tokio::sync::mpsc;
use tracing::{info, warn};
use winit::application::ApplicationHandler;
use winit::dpi::LogicalSize;
use winit::event::{ElementState, KeyEvent, MouseButton, MouseScrollDelta, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop, EventLoopProxy};
use winit::keyboard::{Key, KeyCode, ModifiersState, NamedKey, PhysicalKey};
use winit::platform::wayland::WindowAttributesExtWayland;
use winit::window::{CursorIcon, Fullscreen, Window, WindowAttributes, WindowId};

#[derive(Parser)]
#[command(
    name = "echo-linux",
    about = "Echo for Linux: shares this computer, and opens a Mac that shares"
)]
struct Cli {
    #[command(subcommand)]
    command: Commands,
}

#[derive(Clone, Copy, ValueEnum)]
enum CmdArg {
    /// Map Alt -> macOS Command (recommended on Hyprland/Omarchy so Cmd shortcuts don't collide with Super)
    Alt,
    /// Map Super -> macOS Command (1:1 physical Mac layout)
    Super,
}

impl From<CmdArg> for CmdKeyMode {
    fn from(v: CmdArg) -> Self {
        match v {
            CmdArg::Alt => CmdKeyMode::Alt,
            CmdArg::Super => CmdKeyMode::Super,
        }
    }
}

#[derive(Subcommand)]
enum Commands {
    /// List the Macs this computer can open: the paired ones, and any other found sharing on your tailnet or on
    /// this network
    List {
        /// As JSON, a line for the list each time an answer changes it; the last line is the list
        #[arg(long)]
        json: bool,
    },
    /// Puts the files whose addresses are on the standard input on the clipboard, until something else is copied
    #[command(hide = true)]
    Offer,
    /// Connect to a Mac by Tailscale short name, DNS name, or IP (pairs automatically if new)
    Connect {
        /// Target Mac name, DNS name, or IP address
        target: String,
        /// Which Linux key acts as macOS Command (default: super when Wayland shortcut grab is on)
        #[arg(long, value_enum, default_value = "super")]
        cmd_key: CmdArg,
        /// Start without grabbing Wayland/Hyprland compositor shortcuts
        #[arg(long)]
        no_grab: bool,
        /// Display name shown to the Mac during pairing/session (defaults to system hostname)
        #[arg(long)]
        name: Option<String>,
        /// Auto-confirm pairing code locally (you still must click Allow on the Mac)
        #[arg(long)]
        yes: bool,
        /// Stop right after pairing succeeds without opening the viewer window
        #[arg(long, hide = true)]
        pair_only: bool,
        /// Dial here, and keep the target as the address the Mac is remembered by: what a row of `list --json` gives
        #[arg(long)]
        dial: Option<String>,
        /// Say what happens as JSON, a line for each thing, and take the answer about the code from stdin: `match`,
        /// or anything else to stop. For Echo's window, which shows it all
        #[arg(long, hide = true)]
        events: bool,
    },
    /// Forget a previously paired Mac locally
    Forget {
        /// Mac name, address, or the first characters of its key (eight at least)
        target: String,
    },
    /// Call a paired Mac by another name here, whatever it calls itself
    Rename {
        /// Its key, or the first characters of it (eight at least)
        key: String,
        name: String,
    },
    /// Show this Linux machine's Echo identity key hash and data directory
    Identity,
    /// Share this computer
    Share {
        #[arg(long)]
        name: Option<String>,
        #[arg(long)]
        port: Option<u16>,
        /// Announce this computer on the local network as this Bonjour service, not Echo's own, on any port: for
        /// a test, so that no Mac lists a computer that is only one
        #[arg(long, hide = true)]
        announce_as: Option<String>,
    },
    /// Ask the copy of this that shares this computer: who is connected, a code to scan, allow a device, stop
    Host {
        /// The port that copy shares on, when it isn't Echo's own
        #[arg(long)]
        port: Option<u16>,
        #[command(subcommand)]
        ask: host::Ask,
    },
    /// (scratch) Watch a sharing computer with no window and print what was measured
    Watch {
        target: String,
        #[arg(long, default_value_t = 8)]
        seconds: u64,
        #[arg(long, default_value_t = 0)]
        width: u32,
        #[arg(long, default_value_t = 0)]
        height: u32,
        #[arg(long)]
        dump: Option<std::path::PathBuf>,
        #[arg(long)]
        stream: Option<std::path::PathBuf>,
        #[arg(long)]
        nudge: bool,
        #[arg(long)]
        no_decode: bool,
        #[arg(long)]
        tap: Option<u16>,
    },
    /// (scratch) Look for Echo at each address as its viewers do, asking nothing of anyone there
    Probe { targets: Vec<String> },
    /// (scratch) Pair with a sharing computer by the code it shows, as an iPhone that scanned it does
    Scan {
        /// The code's text, as `echo-linux host state --json` gives it
        text: String,
        /// Dial here, not where the code says
        #[arg(long)]
        at: Option<String>,
        /// Prove a secret the code doesn't hold
        #[arg(long)]
        wrong: bool,
    },
    /// (scratch) Type text on this desktop as an iPhone's keyboard sends it, a message for each character
    Type {
        text: String,
        /// Milliseconds between characters
        #[arg(long, default_value_t = 60)]
        gap: u64,
        /// Give a seat that has no keyboard one with these layouts first, as `us,ge`
        #[arg(long)]
        layouts: Option<String>,
        /// Send the text in one message
        #[arg(long)]
        whole: bool,
    },
    /// (scratch) Say what tone of 440 Hz was recorded in a file of 48 kHz floats in stereo
    Tone {
        #[arg(required_unless_present = "play")]
        file: Option<std::path::PathBuf>,
        /// Play one instead, for a second as it is and for two more at this speed
        #[arg(long)]
        play: Option<f64>,
    },
    /// (scratch) Do what Echo's own viewers do, and say which of the things they count on the sharing computer did
    Stock {
        target: String,
        #[arg(long, value_enum, default_value_t = stock::Desk::None)]
        desk: stock::Desk,
        #[arg(long)]
        sink: Option<std::path::PathBuf>,
        #[arg(long, default_value = "echo-sink")]
        sink_class: String,
        #[arg(long, default_value = "echo-other")]
        other_class: String,
        #[arg(long)]
        fired: Option<std::path::PathBuf>,
        #[arg(long)]
        second_data: Option<std::path::PathBuf>,
        #[arg(long, help = "Where the sharing computer saves files, when it is this one")]
        saved: Option<std::path::PathBuf>,
        #[arg(long, help = "Where the window files are dragged from and to says what became of them")]
        drags: Option<std::path::PathBuf>,
        #[arg(long)]
        cap: bool,
        #[arg(long)]
        copies: bool,
        #[arg(long)]
        quiet: bool,
        /// Only what a lock screen takes: the command that locks this desk (empty: Super + Ctrl + L, by this viewer),
        /// and the password that unlocks it
        #[arg(long, num_args = 2, value_names = ["COMMAND", "PASSWORD"])]
        lock: Option<Vec<String>>,
        /// Only what is heard of this desk: the command that plays a tone of 440 Hz at a quarter for as many seconds as
        /// it is given, the one that stops what this viewer hears, and the one that lets it hear no more
        #[arg(long, num_args = 3, value_names = ["PLAY", "MUTE", "REFUSE"])]
        sound: Option<Vec<String>>,
    },
}

fn main() -> Result<()> {
    // On OpenGL a picture is otherwise handed over only as the screen shows it: with the window out of sight, on
    // another workspace, that never comes, and nothing here answers until it is back.
    if std::env::var_os("vblank_mode").is_none() {
        // Safe: nothing else runs yet that could read the environment meanwhile.
        unsafe { std::env::set_var("vblank_mode", "0") };
    }
    let cli = Cli::parse();
    let filter = tracing_subscriber::EnvFilter::try_from_default_env()
        .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info"));
    // What is said as events goes out alone, with the log beside it.
    if matches!(cli.command, Commands::Connect { events: true, .. }) {
        tracing_subscriber::fmt().with_env_filter(filter).with_writer(io::stderr).init();
    } else {
        tracing_subscriber::fmt().with_env_filter(filter).init();
    }

    match cli.command {
        Commands::Share { name, port, announce_as } => share::run(name, port, announce_as),
        Commands::Offer => files::offer::run(),
        Commands::Host { port, ask } => host::ask(ask, port),
        Commands::Watch { target, seconds, width, height, dump, stream, nudge, no_decode, tap } => {
            watch::run(watch::Options { target, seconds, width, height, dump, stream, nudge, decode: !no_decode, tap })
        }
        Commands::Probe { targets } => stock::probe(targets),
        Commands::Scan { text, at, wrong } => stock::scan(&text, at, wrong),
        Commands::Type { text, gap, layouts, whole } => inject::type_as_iphone(
            &text.replace("\\n", "\n").replace("\\b", "\u{8}"),
            std::time::Duration::from_millis(gap),
            layouts.as_deref(),
            whole,
        ),
        Commands::Tone { file, play } => match (file, play) {
            (Some(file), _) => stock::tone::say(&file),
            (None, speed) => stock::tone::play(speed.unwrap_or(1.0)),
        },
        Commands::Stock {
            target,
            desk,
            sink,
            sink_class,
            other_class,
            fired,
            second_data,
            saved,
            drags,
            cap,
            copies,
            quiet,
            lock,
            sound,
        } => {
            stock::run(stock::Options {
                target,
                desk,
                sink,
                sink_class,
                other_class,
                fired,
                second_data,
                saved,
                drags,
                cap,
                copies,
                quiet,
                lock,
                sound,
            })
        }
        Commands::List { json } => cmd_list(json),
        Commands::Identity => cmd_identity(),
        Commands::Forget { target } => cmd_forget(&target),
        Commands::Rename { key, name } => {
            if !PairedStore::change(|store| store.rename(&key, &name))? {
                anyhow::bail!("no paired Mac's key starts with {key}");
            }
            Ok(())
        }
        Commands::Connect {
            target,
            cmd_key,
            no_grab,
            name,
            yes,
            pair_only,
            dial,
            events,
        } => {
            if events {
                cmd_connect_events(&target, dial, cmd_key.into(), !no_grab, name)
            } else {
                cmd_connect(&target, dial, cmd_key.into(), !no_grab, name, yes, pair_only)
            }
        }
    }
}

fn cmd_identity() -> Result<()> {
    let viewer_name = default_viewer_name();
    let id = Identity::load_or_create()?;
    let dir = identity::data_dir()?;
    println!("Viewer name: {viewer_name}");
    println!("Key hash:    {}", id.key_hash.to_hex());
    println!("Data dir:    {}", dir.display());
    Ok(())
}

fn cmd_list(json: bool) -> Result<()> {
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    let list = runtime.block_on(found::look(|list| {
        if json {
            println!("{}", serde_json::to_value(list).unwrap_or_default());
        }
    }))?;
    if json {
        return Ok(());
    }
    if list.is_empty() {
        println!("No Mac is sharing on your tailnet or on this network. Open Echo there and turn sharing on.");
        return Ok(());
    }
    println!("{:<28} {:<22} {:<8} {}", "NAME", "NOW", "PAIRED", "ADDRESS");
    for mac in list {
        let now = match (mac.sharing, mac.other_key, mac.route) {
            (_, true, _) => "answers with another key",
            (Some(true), _, Some(found::Route::Network)) => "sharing, on this network",
            (Some(true), _, _) => "sharing, on your tailnet",
            _ => "away",
        };
        println!(
            "{:<28} {:<22} {:<8} {}",
            mac.name,
            now,
            if mac.paired { "yes" } else { "no" },
            mac.dial.as_deref().unwrap_or(&mac.address)
        );
    }
    Ok(())
}

fn cmd_forget(target: &str) -> Result<()> {
    let removed = PairedStore::change(|store| store.forget(target))?;
    println!("Forgot {removed} paired Mac(s) matching '{target}'.");
    Ok(())
}

fn cmd_connect(
    target: &str,
    dial: Option<String>,
    cmd_mode: CmdKeyMode,
    grab_shortcuts: bool,
    name_override: Option<String>,
    auto_yes: bool,
    pair_only: bool,
) -> Result<()> {
    let viewer_name = name_override.unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create()?;
    let store = PairedStore::load()?;

    let (dial_addr, stable_addr) = match dial {
        Some(dial) => (dial, target.to_owned()),
        None => tailscale::resolve_target(target),
    };
    let pinned_key = store
        .key_for_address(&stable_addr)
        .or_else(|| store.key_for_address(&dial_addr))
        .or_else(|| store.key_for_address(target));

    info!(
        "Connecting to {} (dial={}:7678, pinned={})",
        stable_addr,
        dial_addr,
        pinned_key.is_some()
    );

    let rt = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()
        .context("creating tokio runtime")?;

    let admitted = rt.block_on(async {
        let mut link = EchoLink::dial(&dial_addr, &identity, pinned_key, Duration::from_secs(6)).await?;
        let knows_mac = store.contains_key(link.peer_key);

        let mac_name = link
            .admit(&viewer_name, knows_mac, |mac_name, code| async move {
                let grouped = format!("{} {}", &code[..3], &code[3..]);
                println!("\n=== Pair with {mac_name} ===");
                println!("Code:  {grouped}");
                println!("Check that {mac_name} shows the same code. Both sides have to say yes: press Allow there, and Return here.");
                if auto_yes {
                    println!("(--yes set: confirmed locally, waiting for {mac_name}...)");
                    return true;
                }
                tokio::task::spawn_blocking(move || {
                    print!("Same code? Press Return, or type n if it differs: ");
                    let _ = io::stdout().flush();
                    let mut line = String::new();
                    if io::stdin().read_line(&mut line).is_err() {
                        return false;
                    }
                    let trimmed = line.trim().to_ascii_lowercase();
                    trimmed.is_empty() || trimmed == "y" || trimmed == "yes"
                })
                .await
                .unwrap_or(false)
            })
            .await?;

        PairedStore::change(|store| store.remember(mac_name.clone(), stable_addr.clone(), link.peer_key))?;
        Ok::<_, anyhow::Error>((link, mac_name))
    });
    let (link, mac_name) = match admitted {
        Ok(admitted) => admitted,
        Err(error) => {
            // The question about the code may still wait at the keyboard, and nothing waits for it now.
            shut_down(rt);
            return Err(error);
        }
    };

    if pair_only {
        link.connection.close(0u32.into(), b"paired");
        info!("Paired with '{mac_name}'!");
        shut_down(rt);
        return Ok(());
    }

    info!(
        "Admitted to '{mac_name}'! Starting viewer window (Command key = {:?})...",
        cmd_mode
    );

    let here = viewer_name.clone();
    let opened = Opened { link, mac_name, here, dial_addr, stable_addr, cmd_mode, grab_shortcuts, events: false };
    let ended = run_viewer(&rt, opened);
    // A program that doesn't hand over what was copied in it may still be waited for.
    shut_down(rt);
    ended.map(drop)
}

// Ends what still runs, after a moment for the other computer to hear that this one left: without it, it goes on asking
// about this one until the connection times out.
fn shut_down(rt: tokio::runtime::Runtime) {
    rt.block_on(async { tokio::time::sleep(Duration::from_millis(100)).await });
    rt.shutdown_background();
}

/// How a session ended that the person here hadn't ended.
struct EndedThere {
    /// What the connection said.
    text: String,
    /// Why, where it is known, as `connect` says it to Echo's window.
    why: Option<&'static str>,
}

/// The session's window, until the session is over. What ended it when that wasn't the person here: the words the
/// connection gave.
fn run_viewer(rt: &tokio::runtime::Runtime, opened: Opened) -> Result<Option<EndedThere>> {
    let event_loop = EventLoop::<AppEvent>::with_user_event().build()?;
    event_loop.set_control_flow(ControlFlow::Wait);
    let proxy = event_loop.create_proxy();

    let mut app = ViewerApp::new(rt.handle().clone(), proxy, opened);
    event_loop.run_app(&mut app)?;
    let why = app.why;
    if let Some(session) = app.session.take() {
        // The other computer is told, and what was copied there last is brought here.
        let _ = rt.block_on(async { tokio::time::timeout(LEAVING, session).await });
    }
    if app.undrawn {
        bail!("This computer's graphics can't draw Echo's window. Check that its graphics driver is installed.");
    }
    Ok(app.ended_there.take().map(|text| EndedThere { text, why }))
}

// One thing that happened, as a line of JSON for the window that started this.
fn say(event: serde_json::Value) {
    let mut out = io::stdout().lock();
    let _ = writeln!(out, "{event}");
    let _ = out.flush();
}

// Which of the pages Echo shows for a connection that didn't open this one gets, from what went wrong and where.
fn failed_as(error: &anyhow::Error, dialling: bool, pinned: bool) -> &'static str {
    let text = format!("{error:#}");
    if dialling {
        // The key it was paired with is the only one taken from its address: another one is refused as a
        // certificate nobody issued.
        return if pinned && text.contains("UnknownIssuer") { "another-key" } else { "unreachable" };
    }
    if text.contains("timed out waiting for approval") {
        "ran-out"
    } else if text.contains("declined") {
        "declined"
    } else if text.contains("already paired") {
        "pair-again"
    } else if text.contains("timed out") {
        "unreachable"
    } else {
        "failed"
    }
}

/// `connect` for Echo's window: every step is said as a line of JSON, and the answer about the code is read from
/// stdin, so the window shows what a terminal would.
///
///   {"event":"connecting","address":…}
///   {"event":"code","name":…,"code":"471905"}     answer `match`; anything else stops
///   {"event":"waiting","name":…,"code":…}         the code matched here; someone there has to allow
///   {"event":"open","name":…}                     the session's window opens
///   {"event":"ask","what":"open","id":…}          the person picked another computer in that window, by its key
///                                                 or else its address: it is to be opened once this has ended
///   {"event":"ask","what":"pair"}                 the same, to pair a computer
///   {"event":"ask","what":"settings"}             the person asked for Echo's settings; the session goes on
///   {"event":"ended","by":"here"|"there","name":…,"text":…,"why":…}
///                                                 why: other-account where another account came in front there,
///                                                 lost where the connection was
///   {"event":"failed","kind":…,"name":…,"text":…}   kind: unreachable, another-key, declined, ran-out, pair-again,
///                                                   failed
///   {"event":"stopped"}                           stopped from the window before it opened
fn cmd_connect_events(
    target: &str,
    dial: Option<String>,
    cmd_mode: CmdKeyMode,
    grab_shortcuts: bool,
    name_override: Option<String>,
) -> Result<()> {
    use serde_json::json;
    use tokio::sync::Notify;

    let viewer_name = name_override.unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create()?;
    let store = PairedStore::load()?;
    let (dial_addr, stable_addr) = match dial {
        Some(dial) => (dial, target.to_owned()),
        None => tailscale::resolve_target(target),
    };
    let pinned_key = store.key_for_address(&stable_addr).or_else(|| store.key_for_address(&dial_addr));

    // What the window writes: `match`, or anything else, or nothing more because it is gone.
    let matched = Arc::new(Notify::new());
    let stopped = Arc::new(Notify::new());
    {
        let (matched, stopped) = (matched.clone(), stopped.clone());
        std::thread::spawn(move || {
            for line in io::stdin().lines() {
                match line.as_deref().map(str::trim) {
                    Ok("match") => matched.notify_one(),
                    _ => break,
                }
            }
            stopped.notify_one();
        });
    }

    let rt = tokio::runtime::Builder::new_multi_thread().enable_all().build().context("creating tokio runtime")?;
    say(json!({"event": "connecting", "address": stable_addr}));

    enum Step {
        Admitted(EchoLink, String),
        Failed(&'static str, Option<String>, String),
        Stopped,
    }
    let step = rt.block_on(async {
        let admit = async {
            let mut link = match EchoLink::dial(&dial_addr, &identity, pinned_key, Duration::from_secs(6)).await {
                Ok(link) => link,
                Err(error) => return Step::Failed(failed_as(&error, true, pinned_key.is_some()), None, format!("{error:#}")),
            };
            let knows_mac = store.contains_key(link.peer_key);
            let named = Arc::new(std::sync::Mutex::new(None));
            let (heard, matched) = (named.clone(), matched.clone());
            let admitted = link
                .admit(&viewer_name, knows_mac, |name, code| async move {
                    if let Ok(mut heard) = heard.lock() {
                        *heard = Some(name.clone());
                    }
                    say(json!({"event": "code", "name": name, "code": code}));
                    matched.notified().await;
                    say(json!({"event": "waiting", "name": name, "code": code}));
                    true
                })
                .await;
            match admitted {
                Ok(name) => Step::Admitted(link, name),
                Err(error) => {
                    let name = named.lock().ok().and_then(|name| name.clone());
                    Step::Failed(failed_as(&error, false, pinned_key.is_some()), name, format!("{error:#}"))
                }
            }
        };
        tokio::select! {
            step = admit => step,
            _ = stopped.notified() => Step::Stopped,
        }
    });

    let (link, mac_name) = match step {
        Step::Admitted(link, name) => (link, name),
        Step::Failed(kind, name, text) => {
            warn!("Didn't open {stable_addr}: {text}");
            say(json!({"event": "failed", "kind": kind, "name": name, "text": text}));
            shut_down(rt);
            return Ok(());
        }
        Step::Stopped => {
            say(json!({"event": "stopped"}));
            shut_down(rt);
            return Ok(());
        }
    };
    PairedStore::change(|store| store.remember(mac_name.clone(), stable_addr.clone(), link.peer_key))?;
    say(json!({"event": "open", "name": mac_name}));

    let opened = Opened {
        link,
        mac_name: mac_name.clone(),
        here: viewer_name.clone(),
        dial_addr,
        stable_addr,
        cmd_mode,
        grab_shortcuts,
        events: true,
    };
    let ended = match run_viewer(&rt, opened) {
        Ok(ended) => ended,
        Err(error) => {
            say(json!({"event": "failed", "kind": "failed", "name": mac_name, "text": format!("{error:#}")}));
            shut_down(rt);
            return Ok(());
        }
    };
    say(json!({
        "event": "ended",
        "by": if ended.is_some() { "there" } else { "here" },
        "name": mac_name,
        "text": ended.as_ref().map(|ended| ended.text.as_str()),
        "why": ended.as_ref().and_then(|ended| ended.why),
    }));
    rt.shutdown_background();
    Ok(())
}

/// The key that takes control of the other computer and gives it back, as a keyboard names it.
const CONTROL_KEY: &str = "Right Ctrl";
/// The most the end of a visit takes, once its window is gone: what the session itself waits for, and a moment more.
const LEAVING: Duration = Duration::from_millis(1500);
/// How far a wheel's step moves the list, in points: three lines of text. Not measured.
const WHEEL_STEP: f32 = 48.0;
/// How long the other computer has to unlock before its password counts as missed: as long as a Mac waits.
const UNLOCK_WAITS: Duration = Duration::from_secs(8);
/// The window's first size and its least, in points: a Mac's.
const FIRST_SIZE: (f64, f64) = (1120.0, 728.0);
const LEAST_SIZE: (f64, f64) = (480.0, 360.0);
/// How long the window's size has to hold before the other computer is asked for a picture that fits it.
const VIEWPORT_SETTLES: Duration = Duration::from_millis(120);
/// What a number that isn't known yet shows as.
const NO_NUMBER: &str = "–";
/// How soon after a look the list coming out starts another, and how often one follows while it is out.
const LOOK_AGAIN: Duration = Duration::from_secs(5);
const LOOK_EVERY: Duration = Duration::from_secs(20);
/// How long the switch waits for this computer's sharing to be what it was asked for.
const TURN_LIMIT: Duration = Duration::from_secs(10);

/// A computer that let this one in, and how its window is to behave.
struct Opened {
    link: EchoLink,
    mac_name: String,
    /// This computer, as the other one knows it.
    here: String,
    dial_addr: String,
    stable_addr: String,
    cmd_mode: CmdKeyMode,
    grab_shortcuts: bool,
    /// Whether Echo's window started this and reads what it says: it is asked for what this window can't do.
    events: bool,
}

struct ViewerApp {
    rt_handle: tokio::runtime::Handle,
    pending_link: Option<EchoLink>,
    mac_name: String,
    here: String,
    dial_addr: String,
    stable_addr: String,
    unlock_try: UnlockTry,
    /// When a password sent to the other computer counts as missed.
    unlock_due: Option<Instant>,
    cmd_mode: CmdKeyMode,
    grab_enabled: bool,
    // Drop Wayland-bound resources (inhibitor, GPU surface) strictly before `window` and `EventLoop`.
    inhibitor: Option<ShortcutInhibitor>,
    drops: Option<Drops>,
    /// Whether the control there is now still holds: what is dropped goes only while it does.
    controls: Arc<AtomicBool>,
    renderer: Option<Renderer>,
    window: Option<Arc<Window>>,
    /// What the window shows round the picture and over it.
    chrome: Chrome,
    /// Whether the person here means to control the other computer. A visit opens watching.
    controlling: bool,
    /// Whether keys and clicks go to the other computer now: its picture is controlled, in a window that has the
    /// keyboard.
    holding: bool,
    /// A press of the left button that began on the window's own parts.
    chrome_press: bool,
    stats_shown: bool,
    stats: Vec<(String, String)>,
    /// When the other computer is next asked for a picture of the window's size.
    viewport_due: Option<Instant>,
    rctrl_tap_candidate: bool,
    frame_slot: Arc<FrameSlot>,
    proxy: EventLoopProxy<AppEvent>,
    cmd_tx: Option<mpsc::UnboundedSender<SessionCommand>>,
    session: Option<tokio::task::JoinHandle<()>>,
    /// The picture that came last is larger than the graphics take.
    too_large: bool,
    modifiers: ModifiersState,
    /// Whether the key that types a key's third character is down: the window system doesn't count it as Alt.
    altgr: bool,
    remote_modifiers: u8,
    /// The keys whose press went to the other computer and whose release hasn't, each with what it went as and the
    /// modifier it is.
    down: HashMap<KeyCode, (u16, Option<u8>)>,
    cursor_pos: (f64, f64),
    carry: Carry,
    /// The buttons whose press went there and whose release hasn't, as bits by their number.
    buttons: u32,
    last_click: Option<(Instant, u8, (f64, f64))>,
    click_count: u8,
    focused: bool,
    last_status: Option<StatusInfo>,
    scale_mode: ScaleMode,
    remote_cursor: CursorIcon,
    cursor_shown: CursorIcon,
    // What the connection said when the session ended and the person here hadn't ended it.
    ended_there: Option<String>,
    /// The window couldn't be made or drawn.
    undrawn: bool,
    // Why the session ended there, where it is known.
    why: Option<&'static str>,
    /// States to show as if the other computer were in them, for looking at what the window says of each:
    /// `ECHO_PRETEND`, words with commas between.
    pretend: Vec<String>,
    /// Whether Echo's window started this one, and is asked for another computer or for the settings.
    events: bool,
    /// The key of the computer shown.
    peer_key: String,
    /// The computers the list shows: what the last look found, and what the one before it left while a look goes.
    macs: Vec<Found>,
    before: Vec<Found>,
    looking: bool,
    /// When the last look ended.
    looked: Option<Instant>,
    /// Where this computer's own sharing is asked, and what it last said.
    host_port: u16,
    host: Option<serde_json::Value>,
    /// What the switch was asked for and when, until this computer's sharing is that.
    turning: Option<(bool, Instant)>,
    laptop: bool,
}

impl ViewerApp {
    fn new(rt_handle: tokio::runtime::Handle, proxy: EventLoopProxy<AppEvent>, opened: Opened) -> Self {
        Self {
            rt_handle,
            peer_key: opened.link.peer_key.to_hex(),
            pending_link: Some(opened.link),
            mac_name: opened.mac_name,
            here: opened.here,
            dial_addr: opened.dial_addr,
            stable_addr: opened.stable_addr,
            unlock_try: UnlockTry::Idle,
            unlock_due: None,
            cmd_mode: opened.cmd_mode,
            grab_enabled: opened.grab_shortcuts,
            inhibitor: None,
            drops: None,
            controls: Arc::new(AtomicBool::new(true)),
            renderer: None,
            window: None,
            chrome: Chrome::new(1.0, Instant::now()),
            pretend: std::env::var("ECHO_PRETEND")
                .map(|words| words.split(',').map(|word| word.trim().to_owned()).collect())
                .unwrap_or_default(),
            controlling: false,
            holding: false,
            chrome_press: false,
            stats_shown: false,
            stats: Vec::new(),
            viewport_due: None,
            rctrl_tap_candidate: false,
            frame_slot: Arc::new(FrameSlot::default()),
            proxy,
            cmd_tx: None,
            session: None,
            too_large: false,
            modifiers: ModifiersState::empty(),
            altgr: false,
            remote_modifiers: 0,
            down: HashMap::new(),
            cursor_pos: (0.0, 0.0),
            carry: Carry::default(),
            buttons: 0,
            last_click: None,
            click_count: 1,
            focused: true,
            last_status: None,
            scale_mode: ScaleMode::Fit,
            remote_cursor: CursorIcon::Default,
            cursor_shown: CursorIcon::Default,
            ended_there: None,
            undrawn: false,
            why: None,
            events: opened.events,
            macs: Vec::new(),
            before: Vec::new(),
            looking: false,
            looked: None,
            // A test's copy shares on a port of its own, as Echo's window is told too.
            host_port: std::env::var("ECHO_HOST_PORT")
                .ok()
                .and_then(|port| port.parse().ok())
                .unwrap_or(crate::transport::ECHO_PORT),
            host: None,
            turning: None,
            laptop: has_battery(),
        }
    }

    /// Tears down all Wayland-bound objects (shortcut inhibitor, wgpu surface, window) while
    /// `EventLoop`'s `wl_display` is still alive, preventing Wayland use-after-free on exit.
    fn teardown_wayland(&mut self) {
        self.inhibitor = None;
        self.drops = None;
        self.renderer = None;
        self.window = None;
    }

    fn command(&self, command: SessionCommand) {
        if let Some(tx) = &self.cmd_tx {
            let _ = tx.send(command);
        }
    }

    /// Makes the window the other computer's: its chrome measured for this display, and the keys the desktop
    /// keeps for itself ready to be handed over while the other computer is controlled.
    fn begin_viewing(&mut self) {
        let Some(window) = &self.window else {
            return;
        };
        self.chrome.set_scale(window.scale_factor());
        if let Some(renderer) = &self.renderer {
            let (width, height) = renderer.surface_size();
            self.chrome.resize(width, height);
        }
        self.inhibitor = ShortcutInhibitor::for_window(window);
        self.drops = Drops::for_window(window);
        if self.inhibitor.is_some() {
            info!("The desktop's shortcuts go to the other computer while it is controlled (grab={})", self.grab_enabled);
        }
        self.sync_frame_interval();
        self.follow_host();
        self.look_for_computers();
    }

    /// Hears what this computer shares for as long as the window stands, for the list's first row.
    fn follow_host(&mut self) {
        let (proxy, port) = (self.proxy.clone(), self.host_port);
        std::thread::spawn(move || host::follow(port, |state| proxy.send_event(AppEvent::Host(state)).is_ok()));
    }

    /// Looks for the computers the list shows, past the one that is open: it is here, and is asked nothing.
    fn look_for_computers(&mut self) {
        if self.looking {
            return;
        }
        self.looking = true;
        self.before = self.macs.clone();
        let proxy = self.proxy.clone();
        let skip = vec![self.stable_addr.clone(), self.dial_addr.clone()];
        self.rt_handle.spawn(async move {
            let so_far = proxy.clone();
            let found = found::look_but(&skip, |list| {
                let _ = so_far.send_event(AppEvent::Listed(list.to_vec()));
            })
            .await;
            if let Err(error) = &found {
                warn!("couldn't look for computers: {error:#}");
            }
            let _ = proxy.send_event(AppEvent::Looked(found.ok()));
        });
    }

    /// Takes what a look says. Until a computer answers this look it stands as the last one left it, so that none
    /// goes dark or off the list for the moment the asking takes; once the look is over, what it found is the list.
    fn listed(&mut self, said: Vec<Found>, over: bool) {
        if over {
            self.macs = said;
            self.before.clear();
            return;
        }
        let before = &self.before;
        let mut list: Vec<Found> = said
            .into_iter()
            .map(|mut row| {
                let was = before.iter().find(|was| row_id(was) == row_id(&row) && was.sharing.is_some());
                if let (None, Some(was)) = (row.sharing, was) {
                    row.sharing = was.sharing;
                    row.dial = was.dial.clone();
                    row.route = was.route;
                    row.other_key = was.other_key;
                }
                row
            })
            .collect();
        for was in before {
            if !was.paired && !list.iter().any(|row| row_id(row) == row_id(was)) {
                list.push(was.clone());
            }
        }
        self.macs = list;
    }

    /// Whether a computer found is the one this window shows.
    fn is_open(&self, found: &Found) -> bool {
        found.key.as_deref() == Some(self.peer_key.as_str()) || found::same(&found.address, &self.stable_addr)
    }

    /// The list of computers: this one and who uses it, those paired with it, and those found that are not.
    fn side(&self) -> Side {
        let host = self.host.as_ref();
        let guest = host.map(|host| &host["session"]).filter(|session| session.is_object()).map(|session| {
            let name = session["viewer"].as_str().unwrap_or_default().to_owned();
            Guest { machine: Machine::of_device(session["kind"].as_str(), &name), name, hears: session["hears"] == true }
        });
        let mut rows: Vec<SideRow> = self
            .macs
            .iter()
            .filter(|found| found.paired)
            .map(|found| SideRow::of(found, self.looking, self.is_open(found)))
            .collect();
        // The open one is in the list whatever a look says.
        if !rows.iter().any(|row| row.open) {
            let row = SideRow { id: self.peer_key.clone(), name: self.mac_name.clone(), open: true, ..SideRow::default() };
            rows.insert(0, row);
        }
        let nearby = self
            .macs
            .iter()
            .filter(|found| !found.paired && found.sharing == Some(true) && !self.is_open(found))
            .map(|found| SideRow::of(found, self.looking, false))
            .collect();
        Side {
            here: host.and_then(|host| host["name"].as_str()).unwrap_or(&self.here).to_owned(),
            laptop: self.laptop,
            shared: host.is_some(),
            turning: self.turning.map(|(to, _)| to),
            guest,
            looking: self.looking,
            rows,
            nearby,
        }
    }

    /// Turns this computer's sharing on or off, as the list's switch asks.
    fn share(&mut self, on: bool) {
        self.turning = Some((on, Instant::now()));
        let (proxy, port) = (self.proxy.clone(), self.host_port);
        std::thread::spawn(move || {
            let ask = if on { host::Ask::On } else { host::Ask::Off };
            if let Err(error) = host::ask(ask, Some(port)) {
                warn!("{error:#}");
                let said = if on { "Sharing couldn't start" } else { "Sharing couldn't stop" };
                let _ = proxy.send_event(AppEvent::HostRefused(said));
            }
        });
    }

    /// Ends the session of the device that uses this computer.
    fn stop_guest(&mut self) {
        let (proxy, port) = (self.proxy.clone(), self.host_port);
        std::thread::spawn(move || {
            if let Err(error) = host::ask(host::Ask::Stop, Some(port)) {
                warn!("{error:#}");
                let _ = proxy.send_event(AppEvent::HostRefused("That session couldn't be stopped"));
            }
        });
    }

    /// Leaves this computer for another, or to pair one. Echo's window opens it once this one has gone; with no
    /// such window, only one it is paired with can be opened.
    fn leave_for(&mut self, id: Option<String>, event_loop: &ActiveEventLoop) {
        use serde_json::json;
        if self.events {
            say(match &id {
                Some(id) => json!({"event": "ask", "what": "open", "id": id}),
                None => json!({"event": "ask", "what": "pair"}),
            });
        } else {
            let found = id.as_ref().and_then(|id| self.macs.iter().find(|found| row_id(found) == *id));
            let started = match (app_script(), found) {
                (Some(app), _) => match &id {
                    Some(id) => start(&app, &["--open", id]),
                    None => start(&app, &["--pair"]),
                },
                // One it is paired with opens with nothing asked; any other is met in the window that pairs.
                (None, Some(found)) if found.paired => match (std::env::current_exe(), &found.dial) {
                    (Ok(this), Some(dial)) => start(&this, &["connect", &found.address, "--dial", dial]),
                    (Ok(this), None) => start(&this, &["connect", &found.address]),
                    (Err(error), _) => Err(error),
                },
                (None, _) => Err(io::Error::other("Echo's window isn't installed")),
            };
            if let Err(error) = started {
                warn!("couldn't start Echo for the next computer: {error}");
                self.chrome.show_note("Echo couldn't open that", Instant::now());
                return;
            }
        }
        self.leave(event_loop);
    }

    /// Echo's settings: its own window has them.
    fn show_settings(&mut self) {
        use serde_json::json;
        if self.events {
            return say(json!({"event": "ask", "what": "settings"}));
        }
        let shown = app_script().ok_or_else(|| io::Error::other("Echo's window isn't installed")).and_then(|app| start(&app, &["--settings"]));
        if let Err(error) = shown {
            warn!("couldn't show the settings: {error}");
            self.chrome.show_note("Settings are in Echo's own window", Instant::now());
        }
    }

    /// The chrome moves in step with the display the window is on.
    fn sync_frame_interval(&mut self) {
        let rate = self
            .window
            .as_ref()
            .and_then(|window| window.current_monitor())
            .and_then(|monitor| monitor.refresh_rate_millihertz());
        if let Some(rate) = rate.filter(|rate| *rate > 0) {
            self.chrome.set_frame_interval(Duration::from_secs_f64(1000.0 / f64::from(rate)));
        }
    }

    /// The size the other computer is asked to send its picture at.
    fn viewport(&self) -> (u32, u32) {
        match self.scale_mode {
            ScaleMode::Fit => self.chrome.picture_room_size(),
            // 0x0 asks EchoHost's StreamSize for full native display pixels.
            ScaleMode::Native1to1 => (0, 0),
        }
    }

    fn send_current_viewport(&mut self) {
        self.viewport_due = None;
        let (width, height) = self.viewport();
        self.command(SessionCommand::Resize { width, height });
    }

    fn set_scale_mode(&mut self, mode: ScaleMode) {
        if self.scale_mode == mode {
            return;
        }
        self.scale_mode = mode;
        if let Some(renderer) = &mut self.renderer {
            renderer.set_scale_mode(mode);
        }
        self.send_current_viewport();
    }

    /// What is so, for the window's chrome: from what the session last said and what the person here chose.
    fn facts(&self) -> Facts {
        let status = self.last_status.as_ref();
        let said = |pick: fn(&StatusInfo) -> bool| status.is_some_and(pick);
        let mut facts = Facts {
            name: self.mac_name.clone(),
            here: self.here.clone(),
            has_picture: self.renderer.as_ref().is_some_and(Renderer::has_picture) && !said(|s| s.retrying),
            controlling: self.controlling,
            locked: said(|s| s.is_locked),
            may_unlock: said(|s| s.may_unlock),
            lid_closed: said(|s| s.lid_closed),
            screen_recording_off: said(|s| s.screen_recording_off),
            picture_failed: said(|s| s.picture_failed),
            cant_decode: self.too_large || said(|s| s.cant_decode),
            silent: said(|s| s.silent),
            sound: status.map(|s| s.sound).unwrap_or_default(),
            watch_only: said(|s| s.watch_only),
            accessibility_off: said(|s| s.accessibility_off),
            displays: status.map(|s| s.displays.clone()).unwrap_or_default(),
            display: status.and_then(|s| s.display_id),
            actual_size: self.scale_mode == ScaleMode::Native1to1,
            stats_shown: self.stats_shown,
            full_screen: self.window.as_ref().is_some_and(|window| window.fullscreen().is_some()),
            focused: self.focused,
            stats: self.stats.clone(),
            keys: CONTROL_KEY.to_owned(),
            unlock: self.unlock_try,
            side: self.side(),
        };
        if self.pretends("waiting") {
            facts.has_picture = false;
        }
        facts
    }

    fn pretends(&self, state: &str) -> bool {
        self.pretend.iter().any(|word| word == state)
    }

    /// What the other computer said of itself, with the states to pretend laid over it, so that all that follows
    /// from a state can be looked at without bringing it about there.
    fn pretended(&self, mut said: StatusInfo) -> StatusInfo {
        for word in &self.pretend {
            match word.as_str() {
                "locked" => said.is_locked = true,
                "unlock" => (said.is_locked, said.may_unlock) = (true, true),
                "lid" => (said.lid_closed, said.is_locked) = (true, true),
                "recording" => said.screen_recording_off = true,
                "failed" => said.picture_failed = true,
                "undecoded" => said.cant_decode = true,
                "silent" => said.silent = true,
                "watch-only" => said.watch_only = true,
                "accessibility" => said.accessibility_off = true,
                "displays" => {
                    said.displays = vec![(1, "Studio Display".to_owned()), (2, "Built-in Display".to_owned())];
                    said.display_id = Some(1);
                }
                _ => {}
            }
        }
        said
    }

    /// The numbers of the visit, as a Mac lists them: how long a picture takes from screen to screen (the median, and
    /// the slowest twentieth), how often and how large it comes, the round trip, where the time goes, how sharp it
    /// is, how many were late, and the data the visit has used.
    fn count(&self) -> Vec<(String, String)> {
        let Some(status) = &self.last_status else {
            return Vec::new();
        };
        let none = || NO_NUMBER.to_owned();
        let ms = |time: Option<u64>| time.map_or_else(none, milliseconds);
        let shown = status.shown.as_ref();
        let delay = match shown.map(|shown| (shown.glass, shown.glass_slowest)) {
            Some((Some(median), Some(slowest))) => format!("{} · {}", milliseconds(median), milliseconds(slowest)),
            _ => none(),
        };
        let picture = self
            .renderer
            .as_ref()
            .and_then(Renderer::picture_size)
            .map_or_else(none, |(width, height)| format!("{width} × {height}"));
        let quality = |qp: u8| {
            let word = match qp {
                0..=24 => "Sharp",
                25..=34 => "Clear",
                _ => "Soft",
            };
            format!("{word} · {qp}")
        };
        [
            ("Delay", delay),
            ("Frames", shown.map_or_else(none, |shown| format!("{} a second", shown.frames_per_second))),
            ("Picture", picture),
            ("Data", shown.map_or_else(none, |shown| format!("{}/s", byte_size(shown.bytes_per_second)))),
            ("Round trip", status.rtt_ms.map_or_else(none, |ms| format!("{ms:.0} ms"))),
            ("Encode", ms(shown.and_then(|shown| shown.encode))),
            ("Network", ms(shown.and_then(|shown| shown.network))),
            ("Decode", ms(shown.and_then(|shown| shown.decode))),
            ("Draw", ms(shown.and_then(|shown| shown.present))),
            ("Quality", shown.map_or_else(none, |shown| quality(shown.qp))),
            ("Late", shown.map_or_else(none, |shown| format!("{} in 5 s", shown.late))),
            ("This visit", byte_size(status.total_bytes)),
        ]
        .into_iter()
        .chain(status.sound_hourly.map(|bytes| ("Sound", format!("About {} an hour", byte_size(bytes)))))
        .map(|(label, value)| (label.to_owned(), value))
        .collect()
    }

    /// Tells the chrome what is so, and lets go of the other computer as this one stops holding it. Whether anything is
    /// other than it was.
    fn refresh(&mut self, now: Instant) -> bool {
        // The numbers stand as they were while their card goes.
        if self.stats_shown {
            self.stats = self.count();
        }
        let facts = self.facts();
        let changed = self.chrome.set_facts(facts, now);
        if self.chrome.mutes() {
            self.command(SessionCommand::Sound(false));
        }
        // Nothing goes to a picture the list or its question stands over. A drag out of it goes over other windows,
        // which may take the keyboard.
        let has_keys = self.focused || self.carry.is_dragging();
        let holds = self.chrome.controls() && has_keys && !self.chrome.covered();
        if holds != self.holding {
            self.holding = holds;
            if !holds && self.carry.is_dragging() {
                self.ends_drag(None);
            }
            if holds {
                self.command(SessionCommand::TakesControl);
            } else if self.controlling {
                // For a moment, as the keys go to another window or the other computer stops answering: what is pasted
                // still gets there.
                let ups = self.ups();
                self.command(SessionCommand::Away(ups));
                self.held_nothing();
            } else {
                // Once, as control stops: a visit only watched never lets go.
                self.send_input(InputMessage::LetGo);
            }
            if let Some(inhibitor) = &mut self.inhibitor {
                inhibitor.set_active(self.grab_enabled && holds);
            }
            info!("Keys and clicks go to {}", if holds { self.mac_name.as_str() } else { "this computer" });
        }
        self.sync_cursor();
        changed
    }

    /// Whether a point of the window is on the picture as it shows.
    fn over_picture(&self, x: f64, y: f64) -> bool {
        self.renderer.as_ref().is_some_and(|renderer| {
            let rect = renderer.shown_rect();
            x >= rect.x && x < rect.x + rect.width && y >= rect.y && y < rect.y + rect.height
        })
    }

    /// The pointer looks as it does on the other computer over a picture that is controlled, and as it does here
    /// everywhere else.
    fn sync_cursor(&mut self) {
        let (x, y) = self.cursor_pos;
        let there = self.holding && !self.chrome.captures(x, y, Instant::now()) && self.over_picture(x, y);
        let cursor = if there { self.remote_cursor } else { CursorIcon::Default };
        if cursor != self.cursor_shown
            && let Some(window) = &self.window
        {
            window.set_cursor(cursor);
            self.cursor_shown = cursor;
        }
    }

    fn draw(&mut self) {
        let now = Instant::now();
        self.refresh(now);
        if let Some(renderer) = &mut self.renderer {
            self.chrome.apply(renderer, now);
            if let Err(e) = renderer.draw() {
                warn!("render error: {e:#}");
            }
        }
    }

    fn update_control_flow(&self, event_loop: &ActiveEventLoop) {
        let wake = [
            self.chrome.next_wake(Instant::now()),
            self.viewport_due,
            self.look_due(),
            self.turn_due(),
            self.unlock_due,
        ]
        .into_iter()
        .flatten()
        .min();
        event_loop.set_control_flow(match wake {
            Some(at) => ControlFlow::WaitUntil(at),
            // With no time to wait until, the window's library says nothing of a wake that was for none of its own: a
            // drag, which it knows nothing of, would go unheard. An hour is as good as never.
            None => ControlFlow::WaitUntil(Instant::now() + Duration::from_secs(3600)),
        });
    }

    /// When computers are next looked for: now and then while the list is out.
    fn look_due(&self) -> Option<Instant> {
        let out = self.chrome.covered() && !self.looking;
        self.looked.filter(|_| out).map(|at| at + LOOK_EVERY)
    }

    /// When the switch gives up waiting for this computer's sharing.
    fn turn_due(&self) -> Option<Instant> {
        self.turning.map(|(_, since)| since + TURN_LIMIT)
    }

    /// Takes control of the other computer where it lets itself be controlled, or goes back to watching it, which it
    /// needn't answer for.
    fn set_controlling(&mut self, controlling: bool) {
        if self.chrome.live() && (!controlling || self.chrome.can_control()) {
            if self.controlling && !controlling {
                // What was dropped and hasn't been offered yet doesn't go.
                let next = Arc::new(AtomicBool::new(true));
                std::mem::replace(&mut self.controls, next).store(false, Ordering::Relaxed);
                if !self.holding {
                    self.command(SessionCommand::StaysAway);
                }
            }
            self.controlling = controlling;
        }
    }

    /// Ends the visit from here.
    fn leave(&mut self, event_loop: &ActiveEventLoop) {
        self.command(SessionCommand::Disconnect);
        self.teardown_wayland();
        event_loop.exit();
    }

    /// Does what the person asked of the window's chrome.
    fn act(&mut self, action: Action, event_loop: &ActiveEventLoop) {
        match action {
            Action::Watch => self.set_controlling(false),
            Action::Control => self.set_controlling(true),
            Action::Fit => self.set_scale_mode(ScaleMode::Fit),
            Action::Actual => self.set_scale_mode(ScaleMode::Native1to1),
            Action::ToggleStats => self.stats_shown = !self.stats_shown,
            Action::ToggleFullScreen => self.toggle_fullscreen(),
            Action::Sound(wanted) => self.command(SessionCommand::Sound(wanted)),
            Action::Disconnect => return self.leave(event_loop),
            Action::LookForComputers => {
                if self.looked.is_none_or(|at| at.elapsed() >= LOOK_AGAIN) {
                    self.look_for_computers();
                }
            }
            Action::Switch(id) => self.leave_for(Some(id), event_loop),
            Action::LeaveToPair => self.leave_for(None, event_loop),
            Action::Settings => self.show_settings(),
            Action::Share(on) => self.share(on),
            Action::StopGuest => self.stop_guest(),
            Action::CancelFiles => self.command(SessionCommand::CancelFiles),
            Action::Bring(id) => self.command(SessionCommand::Bring(id)),
            Action::CancelBring(id) => self.command(SessionCommand::CancelBring(id)),
            Action::ShowDisplay(id) => self.command(SessionCommand::ShowDisplay(id)),
            Action::DragWindow => {
                // The desktop moves the window from here on, and keeps the button's release for itself.
                self.chrome_press = false;
                if let Some(window) = &self.window {
                    let _ = window.drag_window();
                }
            }
            Action::Unlock(password) => self.unlock_with(password),
            Action::RetryPicture => {
                self.too_large = false;
                self.command(SessionCommand::RetryPicture);
            }
        }
        self.draw();
    }

    /// Sends what the person typed for the other computer's lock screen, once. It types it there only while that
    /// lock screen still stands, and it is kept nowhere here. A password that can't be sent says so at once; one
    /// the other computer hasn't unlocked for in time says it is still locked.
    fn unlock_with(&mut self, password: Password) {
        let locked = self.last_status.as_ref().is_some_and(|s| s.is_locked && s.may_unlock && !s.lid_closed);
        if self.unlock_try == UnlockTry::Sending || !locked {
            return;
        }
        if password.is_empty() || password.len() > TYPED_TEXT_MAX_BYTES || password.chars().any(char::is_control) {
            self.unlock_try = UnlockTry::CantType;
            return;
        }
        self.send_input(InputMessage::Unlock { text: password, sent: 0 });
        self.unlock_try = UnlockTry::Sending;
        self.unlock_due = Some(Instant::now() + UNLOCK_WAITS);
    }

    fn toggle_fullscreen(&mut self) {
        if let Some(win) = &self.window {
            if win.fullscreen().is_some() {
                win.set_fullscreen(None);
            } else {
                win.set_fullscreen(Some(Fullscreen::Borderless(None)));
            }
        }
    }

    /// Swaps the key that is Command on the other computer: Super, or Alt.
    fn toggle_cmd_key(&mut self) {
        self.cmd_mode = match self.cmd_mode {
            CmdKeyMode::Super => CmdKeyMode::Alt,
            CmdKeyMode::Alt => CmdKeyMode::Super,
        };
        if self.holding {
            self.ends_drag(None);
            self.send_input(InputMessage::LetGo);
        }
        let note = match self.cmd_mode {
            CmdKeyMode::Super => "Super is Command there.",
            CmdKeyMode::Alt => "Alt is Command there.",
        };
        self.chrome.show_note(note, Instant::now());
    }

    /// Follows files dragged over the window, and sends those let go on the picture.
    fn look_at_drag(&mut self) {
        for seen in self.drops.as_mut().map(Drops::look).unwrap_or_default() {
            let place = match seen {
                Dragged::Asked(id, items) => {
                    self.command(SessionCommand::Carry(id, items));
                    continue;
                }
                Dragged::Back(x, y) => {
                    // The drag there follows.
                    if let (true, Some((x, y))) = (self.carry.is_dragging(), self.back(x, y)) {
                        let (buttons, place) = (self.buttons_mask(), self.frame_slot.place().unwrap_or_default());
                        self.send_input(InputMessage::Pointer { x, y, buttons, sent: 0, place });
                    }
                    continue;
                }
                Dragged::LetGo(landed) => {
                    self.ends_drag(match landed {
                        Landed::Back(x, y) => self.back(x, y),
                        Landed::Taken | Landed::Nowhere => None,
                    });
                    // Another window may have the keyboard since.
                    self.draw();
                    continue;
                }
                Dragged::Unwanted(id) => {
                    self.command(SessionCommand::CancelBring(id));
                    continue;
                }
                Dragged::GaveUp(id) => {
                    self.command(SessionCommand::CancelBring(id));
                    let note = "That program didn't wait for the files. Drop them on the file manager instead.";
                    self.chrome.show_note(note, Instant::now());
                    self.draw();
                    continue;
                }
                Dragged::Left => None,
                Dragged::Over(x, y) | Dragged::Dropped(x, y) => {
                    let scale = self.window.as_ref().map_or(1.0, |window| window.scale_factor());
                    let (x, y) = (x * scale, y * scale);
                    let takes = self.chrome.takes_drops()
                        && self.over_picture(x, y)
                        && !self.chrome.captures(x, y, Instant::now());
                    self.frame_slot.place().filter(|_| takes).map(|place| (place, self.normalized(x, y)))
                }
            };
            let is_over = matches!(seen, Dragged::Over(..));
            let Some(drops) = &mut self.drops else { return };
            match (seen, place) {
                (Dragged::Over(..), _) => drops.answer(place.is_some()),
                (Dragged::Dropped(..), Some((place, at))) => {
                    let (proxy, controls) = (self.proxy.clone(), self.controls.clone());
                    let hand = move |number, files| {
                        drop(proxy.send_event(AppEvent::Dropped { number, files, at, place, controls }));
                    };
                    // Files go only to a computer that is controlled.
                    if drops.take(hand) {
                        self.set_controlling(true);
                    }
                }
                (Dragged::Dropped(..), None) => drops.leave(),
                _ => {}
            }
            if self.chrome.show_drag(is_over && place.is_some(), Instant::now()) {
                self.draw();
            }
        }
    }

    /// Carries what the press on the picture holds out of it, once the pointer is well outside and the other computer
    /// said what that is.
    fn carry_out(&mut self) {
        let (x, y) = self.cursor_pos;
        if self.buttons != 1 || !self.holding {
            return;
        }
        match self.carry.moved(self.has_left(x, y)) {
            Step::None => {}
            Step::TellOut => self.send_input(InputMessage::DraggedOut),
            Step::Begin(id, items) => {
                if !self.drops.as_mut().is_some_and(|drops| drops.carry(id, items)) {
                    // The press goes on there, as one that held nothing.
                    self.carry = Carry::Asked;
                }
            }
        }
    }

    /// Whether a point is so far outside the picture that a press was carried out of it.
    fn has_left(&self, x: f64, y: f64) -> bool {
        let margin = carry::MARGIN * self.window.as_ref().map_or(1.0, |window| window.scale_factor());
        self.renderer.as_ref().is_some_and(|renderer| {
            let rect = renderer.shown_rect();
            x < rect.x - margin
                || x > rect.x + rect.width + margin
                || y < rect.y - margin
                || y > rect.y + rect.height + margin
        })
    }

    /// Where on the other computer's display a drag came back to, in points of the window, when that is on the picture.
    fn back(&self, x: f64, y: f64) -> Option<(u16, u16)> {
        let scale = self.window.as_ref().map_or(1.0, |window| window.scale_factor());
        let (x, y) = (x * scale, y * scale);
        self.over_picture(x, y).then(|| self.normalized(x, y))
    }

    /// Ends the drag a press began there, if one here carries it: the desktop keeps the button's release for itself.
    fn ends_drag(&mut self, back: Option<(u16, u16)>) {
        if self.carry.ended() {
            for message in carry::ends(back, self.frame_slot.place().unwrap_or_default()) {
                self.send_input(message);
            }
            self.buttons = 0;
        }
    }

    fn normalized_pointer(&self) -> (u16, u16) {
        self.normalized(self.cursor_pos.0, self.cursor_pos.1)
    }

    /// A point of the window as the other computer is told it: so far across its display and down it.
    fn normalized(&self, x: f64, y: f64) -> (u16, u16) {
        self.renderer.as_ref().map_or((0, 0), |renderer| renderer.picture_rect().share(x, y))
    }

    fn send_input(&mut self, msg: InputMessage) {
        match &msg {
            InputMessage::Key { modifiers, .. } => self.remote_modifiers = *modifiers,
            InputMessage::LetGo => self.held_nothing(),
            _ => {}
        }
        self.command(SessionCommand::Input(msg));
    }

    fn held_nothing(&mut self) {
        self.remote_modifiers = 0;
        self.down.clear();
        self.buttons = 0;
    }

    /// What lets everything held there up: the keys, then the buttons, where the pointer is.
    fn ups(&self) -> Vec<InputMessage> {
        let modifiers = (0..u8::BITS)
            .filter_map(|bit| macos_keycode_for_modifier_bit(self.remote_modifiers & (1 << bit)));
        let keys: BTreeSet<u16> = self.down.values().map(|(code, _)| *code).chain(modifiers).collect();
        let (x, y) = self.normalized_pointer();
        let place = self.frame_slot.place().unwrap_or_default();
        let buttons = (0..u32::BITS as u8).filter(|button| self.buttons & (1 << button) != 0);
        keys.into_iter()
            .map(|code| InputMessage::Key { code, down: false, modifiers: 0, sent: 0 })
            .chain(buttons.map(|button| InputMessage::Click { button, down: false, count: 1, x, y, sent: 0, place }))
            .collect()
    }

    /// The buttons held there, as a move says them.
    fn buttons_mask(&self) -> u8 {
        let held = |buttons: u32, bit: u8| if self.buttons & buttons != 0 { bit } else { 0 };
        held(1, pointer_buttons::LEFT) | held(2, pointer_buttons::RIGHT) | held(!3, pointer_buttons::OTHER)
    }

    /// The modifiers held here, as the other computer names them.
    fn held_modifiers(&self) -> u8 {
        let altgr = if self.altgr { modifiers::OPTION } else { 0 };
        to_echo_modifiers(self.modifiers, self.cmd_mode) | altgr
    }

    /// A key pressed or held here, for the other computer.
    fn press_key(&mut self, key: KeyCode, code: u16, bit: Option<u8>, repeat: bool) {
        let modifiers = self.held_modifiers() | bit.unwrap_or(0);
        if repeat && !(self.down.contains_key(&key) && repeats(code, modifiers)) {
            return;
        }
        self.down.insert(key, (code, bit));
        if is_cmd_v(code, modifiers) {
            self.remote_modifiers = modifiers;
            self.command(SessionCommand::Paste { code, modifiers });
        } else {
            self.send_input(InputMessage::Key { code, down: true, modifiers, sent: 0 });
        }
    }

    /// Reconciles the Mac's held modifier state (`EchoHost`'s `InputState.modifiers`) with Linux's
    /// actual `ModifiersState`, so modifiers can never stick across XKB remaps (`altwin:swap_lalt_lwin`,
    /// `ctrl:nocaps`) or compositor-intercepted key releases.
    fn sync_remote_modifiers(&mut self, allow_press: bool) {
        let mut target = self.held_modifiers();
        if self.rctrl_tap_candidate {
            target &= !modifiers::CONTROL;
        }
        let bits = [
            modifiers::COMMAND,
            modifiers::OPTION,
            modifiers::CONTROL,
            modifiers::SHIFT,
        ];
        // Always release modifiers that Linux says are no longer held.
        let released = self.remote_modifiers & !target;
        if released != 0 {
            for bit in bits {
                if released & bit != 0
                    && let Some(code) = macos_keycode_for_modifier_bit(bit)
                {
                    let next = self.remote_modifiers & !bit;
                    self.send_input(InputMessage::Key {
                        code,
                        down: false,
                        modifiers: next,
                        sent: 0,
                    });
                }
            }
        }
        if allow_press {
            let pressed = target & !self.remote_modifiers;
            if pressed != 0 {
                for bit in bits {
                    if pressed & bit != 0
                        && let Some(code) = macos_keycode_for_modifier_bit(bit)
                    {
                        let next = self.remote_modifiers | bit;
                        self.send_input(InputMessage::Key {
                            code,
                            down: true,
                            modifiers: next,
                            sent: 0,
                        });
                    }
                }
            }
        }
    }
}

/// Overwrites a password where it lies before it is given back, and what was taken back of it past its end.
fn wipe(password: &mut String) {
    let mut bytes = std::mem::take(password).into_bytes();
    bytes.resize(bytes.capacity(), 0);
    wipe_bytes(&mut bytes);
}

fn wipe_bytes(bytes: &mut [u8]) {
    for byte in bytes {
        // SAFETY: it is a byte of a slice this holds alone. A plain write to what is given back next may be left out.
        unsafe { std::ptr::write_volatile(byte, 0) };
    }
}

/// A time in whole milliseconds with the unit after a space, as the other numbers have theirs: "31 ms".
fn milliseconds(ns: u64) -> String {
    format!("{:.0} ms", ns as f64 / 1e6)
}

/// A count of bytes as a person reads it, the way a Mac writes it: 512 bytes, 38 KB, 1.2 MB, 4.07 GB.
fn byte_size(count: u64) -> String {
    let count = count as f64;
    if count < 1.0 {
        "Zero KB".to_owned()
    } else if count < 1e3 {
        format!("{count:.0} bytes")
    } else if count < 1e6 {
        format!("{:.0} KB", count / 1e3)
    } else if count < 1e9 {
        format!("{:.1} MB", count / 1e6)
    } else {
        format!("{:.2} GB", count / 1e9)
    }
}

impl ApplicationHandler<AppEvent> for ViewerApp {
    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.window.is_some() {
            return;
        }
        // The window is named Echo and nothing more, as a Mac's is: the desktop knows it by that.
        let attrs = WindowAttributes::default()
            .with_title("Echo")
            .with_name("echo-linux", "echo-linux")
            .with_inner_size(LogicalSize::new(FIRST_SIZE.0, FIRST_SIZE.1))
            .with_min_inner_size(LogicalSize::new(LEAST_SIZE.0, LEAST_SIZE.1));
        let window = match event_loop.create_window(attrs) {
            Ok(w) => Arc::new(w),
            Err(e) => {
                warn!("failed to create window: {e}");
                self.undrawn = true;
                event_loop.exit();
                return;
            }
        };

        let renderer = match Renderer::new(window.clone(), event_loop.owned_display_handle()) {
            Ok(r) => r,
            Err(e) => {
                warn!("failed to initialize GPU renderer: {e:#}");
                self.undrawn = true;
                event_loop.exit();
                return;
            }
        };

        self.window = Some(window);
        self.renderer = Some(renderer);
        self.begin_viewing();
        self.draw();
        self.update_control_flow(event_loop);

        if let Some(link) = self.pending_link.take() {
            let (tx, session) = spawn_session(
                link,
                self.mac_name.clone(),
                self.viewport(),
                self.frame_slot.clone(),
                self.proxy.clone(),
                &self.rt_handle,
            );
            self.cmd_tx = Some(tx);
            self.session = Some(session);
        }
    }

    fn exiting(&mut self, _event_loop: &ActiveEventLoop) {
        self.command(SessionCommand::Disconnect);
        self.teardown_wayland();
    }

    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        self.look_at_drag();
        let now = Instant::now();
        if self.viewport_due.is_some_and(|due| due <= now) {
            self.send_current_viewport();
        }
        if self.look_due().is_some_and(|due| due <= now) {
            self.look_for_computers();
            self.draw();
        }
        if self.unlock_due.is_some_and(|due| due <= now) {
            self.unlock_due = None;
            self.unlock_try = UnlockTry::Missed;
            self.draw();
        }
        if self.turn_due().is_some_and(|due| due <= now) {
            self.turning = None;
            self.draw();
        }
        if self.chrome.next_wake(now).is_some_and(|at| at <= now) {
            self.draw();
        }
        self.update_control_flow(event_loop);
    }

    fn user_event(&mut self, event_loop: &ActiveEventLoop, event: AppEvent) {
        match event {
            AppEvent::Dropped { number, files, at, place, controls } => {
                if let Some(drops) = &mut self.drops {
                    drops.done(number);
                }
                if let Some(paths) = files.filter(|paths| !paths.is_empty()) {
                    self.command(SessionCommand::Drop { paths, at, place, controls });
                } else {
                    let note = "Those files couldn't be read. Only files on this computer can be dropped there.";
                    self.chrome.show_note(note, Instant::now());
                    self.draw();
                }
            }
            AppEvent::Carried(id, here) => {
                if let Some(drops) = &mut self.drops {
                    drops.bring(id, here);
                }
            }
            AppEvent::Ui(event) => {
                match event {
                    UiEvent::DragOffered(id, items) => {
                        self.carry.offered(id, items);
                        self.carry_out();
                    }
                    UiEvent::PictureReady => {
                        if let Some((pic, arrival)) = self.frame_slot.take()
                            && let Some(renderer) = &mut self.renderer
                        {
                            let taken = renderer.upload_picture(&pic);
                            if self.too_large == taken {
                                self.too_large = !taken;
                                info!("A picture of {} x {}: the graphics take it: {taken}", pic.width, pic.height);
                            }
                            self.draw();
                            if taken {
                                self.frame_slot.shown(&arrival, pic.generation);
                            }
                        }
                    }
                    UiEvent::StatusUpdate(info) => {
                        let info = self.pretended(info);
                        // A try belongs to the lock screen it was made at: once that goes, leave to unlock it
                        // does, or the lid closes, it is over.
                        if !(info.is_locked && info.may_unlock) || info.lid_closed {
                            self.unlock_try = UnlockTry::Idle;
                            self.unlock_due = None;
                        }
                        self.last_status = Some(info);
                        // It comes once a second with nothing new to show but the numbers.
                        if self.refresh(Instant::now()) {
                            self.draw();
                        }
                    }
                    UiEvent::PointerShape(shape) => {
                        self.remote_cursor = pointer_shape_to_cursor(shape);
                        self.sync_cursor();
                    }
                    UiEvent::Note(text) => {
                        self.chrome.show_note(&text, Instant::now());
                        self.draw();
                    }
                    UiEvent::Files(report) => {
                        self.chrome.show_files(Files::Sent(report), Instant::now());
                        self.draw();
                    }
                    UiEvent::Brought(report) => {
                        self.chrome.show_files(Files::Brought(report), Instant::now());
                        self.draw();
                    }
                    UiEvent::OtherAccount => self.why = Some("other-account"),
                    UiEvent::Disconnected { reason, lost } => {
                        info!("Disconnected: {reason}");
                        if lost {
                            self.why = self.why.or(Some("lost"));
                        }
                        // "closed" is the session's word for a close asked for from here.
                        if reason != "closed" {
                            self.ended_there = Some(reason);
                        }
                        self.teardown_wayland();
                        event_loop.exit();
                    }
                }
                self.update_control_flow(event_loop);
            }
            AppEvent::Listed(list) => {
                self.listed(list, false);
                self.draw();
                self.update_control_flow(event_loop);
            }
            AppEvent::Looked(found) => {
                self.looking = false;
                self.looked = Some(Instant::now());
                if let Some(list) = found {
                    self.listed(list, true);
                }
                self.draw();
                self.update_control_flow(event_loop);
            }
            AppEvent::Host(state) => {
                self.host = state;
                if self.turning.is_some_and(|(to, _)| to == self.host.is_some()) {
                    self.turning = None;
                }
                self.draw();
                self.update_control_flow(event_loop);
            }
            AppEvent::Pasted(mut text) => {
                self.chrome.key_text(&text, Instant::now());
                wipe(&mut text);
                self.draw();
                self.update_control_flow(event_loop);
            }
            AppEvent::HostRefused(said) => {
                self.turning = None;
                self.chrome.show_note(said, Instant::now());
                self.draw();
                self.update_control_flow(event_loop);
            }
        }
    }

    fn window_event(
        &mut self,
        event_loop: &ActiveEventLoop,
        _id: WindowId,
        event: WindowEvent,
    ) {
        let now = Instant::now();
        match event {
            WindowEvent::CloseRequested => self.leave(event_loop),
            WindowEvent::Resized(new_size) => {
                if new_size.width > 0 && new_size.height > 0 {
                    if let Some(renderer) = &mut self.renderer {
                        renderer.resize(new_size.width, new_size.height);
                    }
                    self.chrome.resize(new_size.width, new_size.height);
                    self.draw();
                    // The picture is asked for at the size the window comes to rest at, not at each on the way.
                    if self.scale_mode == ScaleMode::Fit {
                        self.viewport_due = Some(now + VIEWPORT_SETTLES);
                    }
                    self.update_control_flow(event_loop);
                }
            }
            WindowEvent::ScaleFactorChanged { scale_factor, .. } => {
                self.chrome.set_scale(scale_factor);
                self.sync_frame_interval();
                self.draw();
                self.update_control_flow(event_loop);
            }
            WindowEvent::RedrawRequested => {
                self.draw();
                self.update_control_flow(event_loop);
            }
            WindowEvent::CursorLeft { .. } => {
                if self.chrome.pointer_left(now) {
                    self.draw();
                }
                if self.cursor_shown != CursorIcon::Default
                    && let Some(win) = &self.window
                {
                    win.set_cursor(CursorIcon::Default);
                    self.cursor_shown = CursorIcon::Default;
                }
                self.update_control_flow(event_loop);
            }
            WindowEvent::Focused(focused) => {
                self.focused = focused;
                self.rctrl_tap_candidate = false;
                self.altgr = false;
                if focused {
                    // Echo's settings may have changed the colour of control meanwhile.
                    self.chrome.reload_tone();
                }
                // Keys and buttons held on the other computer are let go there as the window loses the keyboard.
                self.draw();
                self.update_control_flow(event_loop);
            }
            WindowEvent::ModifiersChanged(mods) => {
                self.modifiers = mods.state();
                if self.holding {
                    self.sync_remote_modifiers(false);
                }
            }
            WindowEvent::CursorMoved { position, .. } => {
                self.cursor_pos = (position.x, position.y);
                let changed = self.chrome.pointer_moved(position.x, position.y, now);
                // What the window keeps for itself, a drag begun on the picture aside.
                let own = self.buttons == 0 && self.chrome.captures(position.x, position.y, now);
                let panned = !own
                    && self
                        .renderer
                        .as_mut()
                        .is_some_and(|renderer| renderer.update_pan_for_cursor(position.x, position.y));
                if changed || panned {
                    self.draw();
                    self.update_control_flow(event_loop);
                } else {
                    self.sync_cursor();
                }
                if self.holding
                    && !own
                    && let Some(place) = self.frame_slot.place()
                {
                    let (x, y) = self.normalized_pointer();
                    self.send_input(InputMessage::Pointer { x, y, buttons: self.buttons_mask(), sent: 0, place });
                    self.carry_out();
                }
            }
            WindowEvent::MouseInput { state, button, .. } => {
                let down = state == ElementState::Pressed;
                // The button is the desktop's while a drag here has it, so the drag is over, or never began.
                if self.carry.is_dragging() {
                    self.look_at_drag();
                    self.ends_drag(None);
                }
                let (x, y) = self.cursor_pos;
                // The key that takes control, held over a click, is the Control it says.
                self.rctrl_tap_candidate = false;
                // The window's own parts take the left button, from its press to its release.
                if button == MouseButton::Left && !down && self.chrome_press {
                    self.chrome_press = false;
                    match self.chrome.release(x, y, now) {
                        Some(action) => self.act(action, event_loop),
                        None => self.draw(),
                    }
                    self.update_control_flow(event_loop);
                    return;
                }
                if self.chrome_press || (self.buttons == 0 && self.chrome.captures(x, y, now)) {
                    if button == MouseButton::Left && down {
                        self.chrome_press = true;
                        match self.chrome.press(x, y, now) {
                            Some(action) => self.act(action, event_loop),
                            None => self.draw(),
                        }
                        self.update_control_flow(event_loop);
                    }
                    return;
                }
                if !self.holding {
                    // A click on a picture that is only watched points at what takes control.
                    if down && self.over_picture(x, y) {
                        self.chrome.pulse(now);
                        self.draw();
                        self.update_control_flow(event_loop);
                    }
                    return;
                }
                let button = match button {
                    MouseButton::Left => 0u8,
                    MouseButton::Right => 1,
                    MouseButton::Middle => 2,
                    MouseButton::Back => 3,
                    MouseButton::Forward => 4,
                    MouseButton::Other(n) => n.min(31) as u8,
                };
                let place = self.frame_slot.place();
                if down {
                    // Beside the picture, or on one of a display that is being left, it lands nowhere.
                    if place.is_none() || !self.over_picture(x, y) {
                        return;
                    }
                    self.buttons |= 1 << button;
                    if button == 0 {
                        self.carry.pressed();
                    }
                    if let Some((prev_t, prev_btn, (px, py))) = self.last_click
                        && prev_btn == button
                        && now.duration_since(prev_t) < Duration::from_millis(400)
                        && (x - px).hypot(y - py) < 8.0
                    {
                        self.click_count = self.click_count.saturating_add(1).min(3);
                    } else {
                        self.click_count = 1;
                    }
                    self.last_click = Some((now, button, (x, y)));
                } else if self.buttons & (1 << button) == 0 {
                    return;
                } else {
                    self.buttons &= !(1 << button);
                }
                self.sync_remote_modifiers(true);
                let (x, y) = self.normalized_pointer();
                let count = self.click_count.max(1);
                // A release is taken wherever it was aimed, so nothing stays down there.
                let place = place.unwrap_or_default();
                self.send_input(InputMessage::Click { button, down, count, x, y, sent: 0, place });
            }
            WindowEvent::MouseWheel { delta, .. } => {
                let (x, y) = self.cursor_pos;
                let scale = self.window.as_ref().map_or(1.0, |window| window.scale_factor());
                self.rctrl_tap_candidate = false;
                if self.chrome.captures(x, y, now) {
                    let down = match delta {
                        MouseScrollDelta::LineDelta(_, lines) => -lines * WHEEL_STEP,
                        MouseScrollDelta::PixelDelta(p) => (-p.y / scale) as f32,
                    };
                    if self.chrome.scroll(x, y, down, now) {
                        self.draw();
                        self.update_control_flow(event_loop);
                    }
                    return;
                }
                let Some(place) = self.frame_slot.place().filter(|_| self.holding && self.over_picture(x, y)) else {
                    return;
                };
                self.sync_remote_modifiers(true);
                // Hundredths of a wheel's lines, or of points: a trackpad's distances come in this display's pixels.
                let (dx, dy, lines) = match delta {
                    MouseScrollDelta::LineDelta(x, y) => (f64::from(x), f64::from(y), true),
                    MouseScrollDelta::PixelDelta(p) => (p.x / scale, p.y / scale, false),
                };
                self.send_input(InputMessage::Scroll {
                    dx: (dx * 100.0).round() as i32,
                    dy: (dy * 100.0).round() as i32,
                    lines,
                    phase: ScrollPhase::None,
                    momentum: ScrollMomentum::None,
                    sent: 0,
                    place,
                });
            }
            WindowEvent::KeyboardInput {
                event:
                    KeyEvent {
                        physical_key: PhysicalKey::Code(code),
                        logical_key,
                        text,
                        location,
                        state,
                        repeat,
                        ..
                    },
                ..
            } => {
                let down = state == ElementState::Pressed;

                // Right Ctrl, tapped alone, takes control and gives it back: it never reaches the other computer.
                if code == KeyCode::ControlRight {
                    if down {
                        if !repeat {
                            self.rctrl_tap_candidate = true;
                        }
                    } else if self.rctrl_tap_candidate {
                        self.rctrl_tap_candidate = false;
                        // Not from under the list of computers or its question.
                        if !self.chrome.covered() {
                            self.set_controlling(!self.controlling);
                        }
                        self.draw();
                        self.update_control_flow(event_loop);
                    }
                    return;
                } else if down {
                    self.rctrl_tap_candidate = false;
                }
                if logical_key == Key::Named(NamedKey::AltGraph) {
                    self.altgr = down;
                }
                // What was pressed on the other computer comes up there, though a menu may have the keys by now.
                if !down && let Some((there, bit)) = self.down.remove(&code) {
                    let modifiers = self.held_modifiers() & !bit.unwrap_or(0);
                    self.send_input(InputMessage::Key { code: there, down, modifiers, sent: 0 });
                    return;
                }

                // The same and a few things more, for a keyboard without that key: Ctrl + Alt + Shift with G for
                // control, K for the key that is Command there.
                if down && !repeat && self.modifiers.control_key() && self.modifiers.alt_key() && self.modifiers.shift_key()
                {
                    let known = match code {
                        KeyCode::KeyG => {
                            if !self.chrome.covered() {
                                self.set_controlling(!self.controlling);
                            }
                            true
                        }
                        KeyCode::KeyK => {
                            self.toggle_cmd_key();
                            true
                        }
                        _ => false,
                    };
                    if known {
                        self.draw();
                        self.update_control_flow(event_loop);
                        return;
                    }
                }

                // A menu that is open, and the password the other computer's lock screen asks for, take the keys.
                if self.chrome.wants_keys() {
                    if down {
                        match &logical_key {
                            Key::Named(NamedKey::Escape) => {
                                self.chrome.key_escape(now);
                            }
                            Key::Named(NamedKey::Backspace) => self.chrome.key_backspace(now),
                            Key::Named(NamedKey::Enter) => {
                                if let Some(action) = self.chrome.key_return(now) {
                                    self.act(action, event_loop);
                                }
                            }
                            _ if code == KeyCode::KeyV && self.modifiers.control_key() => {
                                // Read beside the window: the program it was copied in takes its own time.
                                let proxy = self.proxy.clone();
                                std::thread::spawn(move || {
                                    if let Some(text) = clipboard::read_text() {
                                        let _ = proxy.send_event(AppEvent::Pasted(text));
                                    }
                                });
                            }
                            _ => {
                                if let Some(text) = &text {
                                    self.chrome.key_text(text, now);
                                }
                            }
                        }
                        self.draw();
                        self.update_control_flow(event_loop);
                    }
                    return;
                }

                if !self.holding {
                    // A key on a picture that is only watched: where it has the screen, the hint comes again.
                    if down && !repeat {
                        self.chrome.remind(now);
                        self.draw();
                        self.update_control_flow(event_loop);
                    }
                    return;
                }

                if down && let Some((there, bit)) = resolve_key(code, &logical_key, location, self.cmd_mode) {
                    self.press_key(code, there, bit, repeat);
                }
            }
            _ => {}
        }
    }
}

/// What a computer in the list is picked by: its key, or its address where it has none yet.
fn row_id(found: &Found) -> &str {
    found.key.as_deref().unwrap_or(&found.address)
}

/// Whether this computer runs on a battery, as one that folds does.
fn has_battery() -> bool {
    std::fs::read_dir("/sys/class/power_supply").is_ok_and(|supplies| {
        supplies.flatten().any(|supply| supply.file_name().to_string_lossy().starts_with("BAT"))
    })
}

/// What starts Echo's own window, where it is installed: `ECHO_APP` names another, and none where it is empty.
fn app_script() -> Option<std::path::PathBuf> {
    const NAME: &str = "echo-app";
    if let Some(named) = std::env::var_os("ECHO_APP") {
        return Some(std::path::PathBuf::from(named)).filter(|app| app.is_file());
    }
    let home = std::env::var_os("HOME").map(|home| std::path::PathBuf::from(home).join(".local/bin").join(NAME));
    let path = std::env::var_os("PATH");
    let on_path = path.iter().flat_map(std::env::split_paths).map(|folder| folder.join(NAME));
    home.into_iter().chain(on_path).find(|app| app.is_file())
}

/// Starts a program that outlives this one, with nothing of this one's to read or write.
pub(crate) fn start(program: &std::path::Path, words: &[&str]) -> io::Result<()> {
    use std::os::unix::process::CommandExt;
    use std::process::Stdio;
    std::process::Command::new(program)
        .args(words)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .process_group(0)
        .spawn()
        .map(drop)
}

fn pointer_shape_to_cursor(shape: PointerShape) -> CursorIcon {
    match shape {
        PointerShape::Arrow => CursorIcon::Default,
        PointerShape::IBeam => CursorIcon::Text,
        PointerShape::PointingHand => CursorIcon::Pointer,
        PointerShape::OpenHand => CursorIcon::Grab,
        PointerShape::ClosedHand => CursorIcon::Grabbing,
        PointerShape::Crosshair => CursorIcon::Crosshair,
        PointerShape::NotAllowed => CursorIcon::NotAllowed,
        PointerShape::ResizeLeftRight => CursorIcon::EwResize,
        PointerShape::ResizeUpDown => CursorIcon::NsResize,
        PointerShape::ResizeTopLeftBottomRight => CursorIcon::NwseResize,
        PointerShape::ResizeTopRightBottomLeft => CursorIcon::NeswResize,
        PointerShape::ZoomIn => CursorIcon::ZoomIn,
        PointerShape::ZoomOut => CursorIcon::ZoomOut,
        PointerShape::Copy => CursorIcon::Copy,
        PointerShape::Link => CursorIcon::Alias,
        PointerShape::ContextualMenu => CursorIcon::ContextMenu,
    }
}
