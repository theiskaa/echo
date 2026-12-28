mod announce;
mod canvas;
mod chrome;
mod clipboard;
mod decode;
mod encode;
mod files;
mod found;
mod gui_launcher;
mod host;
mod identity;
mod inhibit;
mod inject;
mod invite;
mod keymap;
mod keyring;
mod launcher;
mod paint;
mod picture;
mod render;
mod screen;
mod session;
mod share;
mod stock;
mod tailscale;
mod timing;
mod transport;
mod unlock;
mod watch;
mod wire;

use crate::chrome::{Action, Chrome, Facts, Guest, Machine, Side, SideRow, UnlockTry};
use crate::found::Found;
use crate::gui_launcher::{LauncherController, LauncherEvent};
use crate::identity::{Identity, PairedStore, default_viewer_name};
use crate::inhibit::ShortcutInhibitor;
use crate::keymap::{
    CmdKeyMode, is_cmd_v, macos_keycode_for_modifier_bit, resolve_key, to_echo_modifiers,
};
use crate::render::{Renderer, ScaleMode};
use crate::session::{FrameSlot, SessionCommand, StatusInfo, UiEvent, spawn_session};
use crate::transport::EchoLink;
use crate::unlock::{UnlockHold, UnlockSignal};
use crate::wire::{
    CLIPBOARD_MAX_BYTES, InputMessage, PointerShape, ScrollMomentum, ScrollPhase, TYPED_TEXT_MAX_BYTES,
    modifiers, pointer_buttons,
};

pub(crate) enum AppEvent {
    Launcher(LauncherEvent),
    Ui(UiEvent),
    /// The computers a look has found so far.
    Listed(Vec<Found>),
    /// A look is over: what it found, or none where it couldn't look.
    Looked(Option<Vec<Found>>),
    /// What this computer shares, as its host says it; none while it isn't shared.
    Host(Option<serde_json::Value>),
    /// Something asked of this computer's sharing wasn't done: what to say of it.
    HostRefused(&'static str),
}
use anyhow::{Context, Result};
use clap::{Parser, Subcommand, ValueEnum};
use std::io::{self, Write};
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::mpsc;
use tracing::{info, warn};
use winit::application::ApplicationHandler;
use winit::dpi::LogicalSize;
use winit::event::{ElementState, KeyEvent, MouseButton, MouseScrollDelta, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop, EventLoopProxy};
use winit::keyboard::{Key, ModifiersState, NamedKey, PhysicalKey};
use winit::platform::wayland::WindowAttributesExtWayland;
use winit::window::{CursorIcon, Fullscreen, Window, WindowAttributes, WindowId};

#[derive(Parser)]
#[command(
    name = "echo-linux",
    about = "Native Linux viewer for Echo — low-latency 4:4:4 Mac screen sharing over Tailscale/QUIC"
)]
struct Cli {
    #[command(subcommand)]
    command: Option<Commands>,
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
    /// Open Echo's native Wayland launcher window (default when run with no args)
    Launch {
        /// Use the terminal TUI picker instead of the native Echo GUI window
        #[arg(long)]
        tui: bool,
    },
    /// List the Macs this computer can open: the paired ones, and any other found sharing on your tailnet or on
    /// this network
    List {
        /// As JSON, a line for the list each time an answer changes it; the last line is the list
        #[arg(long)]
        json: bool,
    },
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
        /// If the Mac is locked (or at LoginWindow), unlock it over Apple Screen Sharing (VNC/ARD) first
        #[arg(long)]
        unlock: bool,
        /// macOS username for --unlock (defaults to saved keyring user, $USER, or interactive prompt)
        #[arg(long)]
        user: Option<String>,
        /// Ignore saved keyring credentials and prompt interactively
        #[arg(long)]
        no_keyring: bool,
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
    /// Unlock a locked Mac via Apple Screen Sharing (VNC/ARD port 5900), then open Echo
    Unlock {
        /// Target Mac name, DNS name, or IP address
        target: String,
        /// macOS username (defaults to saved keyring user, $USER, or interactive prompt)
        #[arg(long)]
        user: Option<String>,
        /// Ignore saved keyring credentials and prompt interactively
        #[arg(long)]
        no_keyring: bool,
        /// Only unlock the Mac; do not open the Echo viewer window afterward
        #[arg(long)]
        no_connect: bool,
        /// Skip the Echo lock-state check and force sending the unlock sequence over VNC/ARD
        #[arg(long)]
        force: bool,
        /// Which Linux key acts as macOS Command when opening Echo
        #[arg(long, value_enum, default_value = "super")]
        cmd_key: CmdArg,
        /// Start Echo without grabbing Wayland/Hyprland compositor shortcuts
        #[arg(long)]
        no_grab: bool,
        /// Display name shown to the Mac during pairing/session (defaults to system hostname)
        #[arg(long)]
        name: Option<String>,
        /// Auto-confirm pairing code locally
        #[arg(long)]
        yes: bool,
    },
    /// Manage saved macOS unlock credentials in the Linux system keyring (GNOME Keyring / Secret Service)
    Auth {
        #[command(subcommand)]
        action: AuthCommands,
    },
    /// Forget a previously paired Mac locally
    Forget {
        /// Mac name, address, or key hash prefix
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
        #[arg(long)]
        cap: bool,
        #[arg(long)]
        copies: bool,
        #[arg(long)]
        quiet: bool,
    },
}

#[derive(Subcommand)]
enum AuthCommands {
    /// Save macOS unlock username + password in your system keyring for a Mac
    Set {
        /// Target Mac name, DNS name, or IP address
        target: String,
        /// macOS username (defaults to interactive prompt with $USER)
        #[arg(long)]
        user: Option<String>,
    },
    /// Remove saved unlock credentials from your system keyring for a Mac
    Clear {
        /// Target Mac name, DNS name, or IP address
        target: String,
    },
}

fn main() -> Result<()> {
    let cli = Cli::parse();
    let filter = tracing_subscriber::EnvFilter::try_from_default_env()
        .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info"));
    // What is said as events goes out alone, with the log beside it.
    if matches!(cli.command, Some(Commands::Connect { events: true, .. })) {
        tracing_subscriber::fmt().with_env_filter(filter).with_writer(io::stderr).init();
    } else {
        tracing_subscriber::fmt().with_env_filter(filter).init();
    }

    match cli.command.unwrap_or(Commands::Launch { tui: false }) {
        Commands::Launch { tui: true } => launcher::run_launcher(),
        Commands::Launch { tui: false } => cmd_launch_gui(),
        Commands::Share { name, port, announce_as } => share::run(name, port, announce_as),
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
        Commands::Stock { target, desk, sink, sink_class, other_class, fired, second_data, cap, copies, quiet } => {
            stock::run(stock::Options { target, desk, sink, sink_class, other_class, fired, second_data, cap, copies, quiet })
        }
        Commands::List { json } => cmd_list(json),
        Commands::Identity => cmd_identity(),
        Commands::Forget { target } => cmd_forget(&target),
        Commands::Rename { key, name } => {
            if !PairedStore::load()?.rename(&key, &name)? {
                anyhow::bail!("no paired Mac's key starts with {key}");
            }
            Ok(())
        }
        Commands::Auth { action } => cmd_auth(action),
        Commands::Connect {
            target,
            cmd_key,
            no_grab,
            unlock,
            user,
            no_keyring,
            name,
            yes,
            pair_only,
            dial,
            events,
        } => {
            if events {
                cmd_connect_events(&target, dial, cmd_key.into(), !no_grab, name)
            } else if unlock {
                cmd_unlock(
                    &target,
                    user.as_deref(),
                    !no_keyring,
                    true,
                    false,
                    cmd_key.into(),
                    !no_grab,
                    name,
                    yes,
                )
            } else {
                cmd_connect(&target, dial, cmd_key.into(), !no_grab, name, yes, false, pair_only, None)
            }
        }
        Commands::Unlock {
            target,
            user,
            no_keyring,
            no_connect,
            force,
            cmd_key,
            no_grab,
            name,
            yes,
        } => cmd_unlock(
            &target,
            user.as_deref(),
            !no_keyring,
            !no_connect,
            force,
            cmd_key.into(),
            !no_grab,
            name,
            yes,
        ),
    }
}

fn cmd_identity() -> Result<()> {
    let viewer_name = default_viewer_name();
    let id = Identity::load_or_create(&viewer_name)?;
    let dir = identity::data_dir()?;
    println!("Viewer name: {viewer_name}");
    println!("Key hash:    {}", id.key_hash.to_hex());
    println!("Data dir:    {}", dir.display());
    Ok(())
}

fn cmd_launch_gui() -> Result<()> {
    let rt = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()
        .context("creating tokio runtime")?;

    let event_loop = EventLoop::<AppEvent>::with_user_event().build()?;
    event_loop.set_control_flow(ControlFlow::Wait);
    let proxy = event_loop.create_proxy();

    let mut app = ViewerApp::new(rt.handle().clone(), proxy.clone(), default_viewer_name());
    app.launcher = Some(LauncherController::new(rt.handle().clone(), proxy));

    event_loop.run_app(&mut app)?;
    app.unlock_hold = None;
    Ok(())
}

fn cmd_auth(action: AuthCommands) -> Result<()> {
    match action {
        AuthCommands::Set { target, user } => {
            let (_dial, stable) = tailscale::resolve_target(&target);
            let existing = user
                .or_else(|| keyring::saved_username(&stable));
            let (username, mut password) = unlock::prompt_credentials(&stable, existing.as_deref())?;
            let res = keyring::store(&stable, &username, &password);
            unsafe {
                for b in password.as_bytes_mut() {
                    std::ptr::write_volatile(b, 0);
                }
            }
            password.clear();
            res?;
            println!("Saved unlock login for {stable} ({username}) in system keyring.");
            Ok(())
        }
        AuthCommands::Clear { target } => {
            let (_dial, stable) = tailscale::resolve_target(&target);
            keyring::clear(&stable)?;
            println!("Cleared saved unlock login for {stable} from system keyring.");
            Ok(())
        }
    }
}

fn cmd_list(json: bool) -> Result<()> {
    // A Mac's row with the login saved for it, which the list itself doesn't know of.
    let said = |list: &[found::Found]| {
        let rows: Vec<serde_json::Value> = list
            .iter()
            .map(|mac| {
                let mut row = serde_json::to_value(mac).unwrap_or_default();
                row["login"] = keyring::saved_username(&mac.address).into();
                row
            })
            .collect();
        println!("{}", serde_json::Value::from(rows));
    };
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    let list = runtime.block_on(found::look(|list| {
        if json {
            said(list);
        }
    }))?;
    if json {
        return Ok(());
    }
    if list.is_empty() {
        println!("No Mac is sharing on your tailnet or on this network. Open Echo there and turn sharing on.");
        return Ok(());
    }
    println!("{:<28} {:<22} {:<8} {:<16} {}", "NAME", "NOW", "PAIRED", "UNLOCK LOGIN", "ADDRESS");
    for mac in list {
        let now = match (mac.sharing, mac.other_key, mac.route) {
            (_, true, _) => "answers with another key",
            (Some(true), _, Some(found::Route::Network)) => "sharing, on this network",
            (Some(true), _, _) => "sharing, on your tailnet",
            _ => "away",
        };
        let login = keyring::saved_username(&mac.address).map(|user| format!("saved ({user})")).unwrap_or_else(|| "—".to_owned());
        println!(
            "{:<28} {:<22} {:<8} {:<16} {}",
            mac.name,
            now,
            if mac.paired { "yes" } else { "no" },
            login,
            mac.dial.as_deref().unwrap_or(&mac.address)
        );
    }
    Ok(())
}

fn cmd_forget(target: &str) -> Result<()> {
    let mut store = PairedStore::load()?;
    let removed = store.forget(target)?;
    println!("Forgot {removed} paired Mac(s) matching '{target}'.");
    Ok(())
}

pub(crate) enum LockProbe {
    Unlocked,
    Locked {
        link: EchoLink,
        may_unlock: bool,
        lid_closed: bool,
    },
    /// Echo responded on port 7678 with an incompatible wire version (e.g. Mac updated ahead of
    /// echo-linux or vice versa). Never touch VNC/ARD in this state.
    Incompatible(String),
    /// Could not reach or complete admission with Echo on port 7678. Never blindly type a saved
    /// password in this state because the Mac may be unlocked with Echo stopped/unshared.
    Unreachable(String),
}

pub(crate) async fn probe_echo_lock_state(
    dial_addr: &str,
    identity: &Identity,
    pinned_key: crate::identity::KeyHash,
    viewer_name: &str,
) -> LockProbe {
    let mut link = match EchoLink::dial(dial_addr, identity, Some(pinned_key), Duration::from_secs(3))
        .await
    {
        Ok(l) => l,
        Err(e) => return LockProbe::Unreachable(format!("{e:#}")),
    };
    if let Err(e) = link
        .admit(viewer_name, true, |_, _| async { false })
        .await
    {
        link.connection.close(0u32.into(), b"probe");
        let is_version_mismatch = e
            .chain()
            .any(|cause| matches!(cause.downcast_ref::<wire::WireError>(), Some(wire::WireError::OtherVersion(_))));
        let msg = format!("{e:#}");
        return if is_version_mismatch {
            LockProbe::Incompatible(msg)
        } else {
            LockProbe::Unreachable(msg)
        };
    }

    // Echo's HostSession immediately sends Notice::Locked (and on 0.3.0+, MayUnlock / Lid right
    // after) when the Mac is locked; when unlocked, it sends Displays and no Notice::Locked.
    let mut deadline = tokio::time::Instant::now() + Duration::from_millis(700);
    let mut locked = false;
    let mut may_unlock = false;
    let mut lid_closed = false;
    loop {
        let now = tokio::time::Instant::now();
        if now >= deadline {
            break;
        }
        match tokio::time::timeout(
            deadline - now,
            transport::recv_control_known(&mut link.control_rx, wire::Lane::Control.max_body_len()),
        )
        .await
        {
            Ok(Ok(wire::ControlMessage::Notice(wire::Notice::Locked))) => {
                locked = true;
                // Wait briefly for Echo 0.3.0+'s MayUnlock / Lid notices sent right behind Locked.
                deadline = (tokio::time::Instant::now() + Duration::from_millis(220)).min(deadline);
            }
            Ok(Ok(wire::ControlMessage::Notice(wire::Notice::Unlocked))) => {
                locked = false;
                break;
            }
            Ok(Ok(wire::ControlMessage::MayUnlock(allowed))) => {
                may_unlock = allowed;
                if locked && allowed {
                    break;
                }
            }
            Ok(Ok(wire::ControlMessage::Lid(closed))) => {
                lid_closed = closed;
            }
            Ok(Ok(_)) => continue,
            _ => break,
        }
    }
    if locked {
        // Keep the Echo link open so we can send native UnlockText (0.3.0+) or watch Notice::Unlocked.
        LockProbe::Locked {
            link,
            may_unlock,
            lid_closed,
        }
    } else {
        link.connection.close(0u32.into(), b"probe done");
        LockProbe::Unlocked
    }
}

/// Unlocks a Mac running Echo 0.3.0+ natively over EchoWire (`InputMessage::Unlock`) without VNC.
/// Wipes the password from memory immediately after sending and waits up to 6s for `Notice::Unlocked`.
pub(crate) async fn unlock_via_native_echo(
    link: &mut EchoLink,
    mut password: String,
) -> Result<bool> {
    info!("Unlocking Mac natively via Echo 0.3.0+ (no VNC needed)...");
    let send_res = transport::send_input(
        &mut link.input_tx,
        &InputMessage::Unlock {
            text: password.clone(),
            sent: 0,
        },
    )
    .await;
    unsafe {
        for b in password.as_bytes_mut() {
            std::ptr::write_volatile(b, 0);
        }
    }
    password.clear();
    send_res?;

    let deadline = tokio::time::Instant::now() + Duration::from_secs(6);
    loop {
        let now = tokio::time::Instant::now();
        if now >= deadline {
            return Ok(false);
        }
        match tokio::time::timeout(
            deadline - now,
            transport::recv_control_known(&mut link.control_rx, wire::Lane::Control.max_body_len()),
        )
        .await
        {
            Ok(Ok(wire::ControlMessage::Notice(wire::Notice::Unlocked))) => {
                info!("Echo confirmed Mac is now UNLOCKED (native)!");
                return Ok(true);
            }
            Ok(Ok(wire::ControlMessage::MayUnlock(false))) => {
                return Ok(false);
            }
            Ok(Ok(_)) => continue,
            _ => return Ok(false),
        }
    }
}

#[allow(clippy::too_many_arguments)]
fn cmd_unlock(
    target: &str,
    user: Option<&str>,
    use_keyring: bool,
    then_connect: bool,
    force: bool,
    cmd_mode: CmdKeyMode,
    grab_shortcuts: bool,
    name_override: Option<String>,
    auto_yes: bool,
) -> Result<()> {
    let viewer_name = name_override.clone().unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create(&viewer_name)?;
    let store = PairedStore::load()?;
    let (dial_addr, stable_addr) = tailscale::resolve_target(target);
    let pinned_key = store
        .key_for_address(&stable_addr)
        .or_else(|| store.key_for_address(&dial_addr))
        .or_else(|| store.key_for_address(target));

    let rt = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()
        .context("creating tokio runtime")?;

    let mut need_unlock = force;
    let wait_for_echo_startup = force;
    let mut watch_link: Option<EchoLink> = None;
    let mut native_may_unlock = false;

    if !force {
        let Some(key) = pinned_key else {
            anyhow::bail!(
                "{stable_addr} is not paired with Echo yet — pair first before auto-unlocking, or pass --force if you know it is at the macOS Login Screen."
            );
        };
        info!("Checking whether {stable_addr} is locked before touching VNC...");
        match rt.block_on(probe_echo_lock_state(&dial_addr, &identity, key, &viewer_name)) {
            LockProbe::Unlocked => {
                info!("{stable_addr} is already unlocked — skipping unlock.");
                need_unlock = false;
            }
            LockProbe::Locked {
                link,
                may_unlock,
                lid_closed,
            } => {
                if lid_closed {
                    link.connection.close(0u32.into(), b"lid closed");
                    anyhow::bail!(
                        "{stable_addr}'s lid is closed with nothing keeping it awake — open the lid to unlock it."
                    );
                }
                if may_unlock {
                    info!("{stable_addr} is locked — Echo 0.3.0+ native unlock is enabled!");
                } else {
                    info!("{stable_addr} is locked — proceeding with Apple Screen Sharing (ARD) unlock.");
                }
                watch_link = Some(link);
                native_may_unlock = may_unlock;
                need_unlock = true;
            }
            LockProbe::Incompatible(msg) => {
                anyhow::bail!(
                    "{msg} — update Echo on {stable_addr} or echo-linux (refusing to send unlock password)"
                );
            }
            LockProbe::Unreachable(msg) => {
                anyhow::bail!(
                    "Could not verify lock state on {stable_addr} ({msg}). Refusing to type unlock password blindly; pass --force only if you know the Mac is at the Login Screen."
                );
            }
        }
    }

    let mut unlock_hold: Option<(tokio::runtime::Runtime, unlock::UnlockHold)> = None;

    if need_unlock {
        let mut from_keyring = false;
        let (username, password) = if use_keyring
            && let Some((saved_user, saved_pass)) = keyring::lookup(&stable_addr)
        {
            info!("Using saved unlock login for {stable_addr} ({saved_user}) from system keyring.");
            from_keyring = true;
            let chosen_user = user.map(ToOwned::to_owned).unwrap_or(saved_user);
            (chosen_user, saved_pass)
        } else {
            unlock::prompt_credentials(&stable_addr, user)?
        };

        // Keep a copy only if we may offer to save interactively right after a successful unlock.
        let save_candidate = if !from_keyring && use_keyring && keyring::is_available() {
            Some((username.clone(), password.clone()))
        } else {
            None
        };

        let (unlocked, hold) = rt.block_on(async {
            if let Some(mut link) = watch_link.take() {
                if native_may_unlock {
                    let ok = unlock_via_native_echo(&mut link, password).await?;
                    link.connection.close(0u32.into(), b"unlock done");
                    return Ok::<(bool, Option<UnlockHold>), anyhow::Error>((ok, None));
                }
                let sig = unlock::UnlockSignal::default();
                let sig_bg = sig.clone();
                let conn = link.connection.clone();
                let watcher = tokio::spawn(async move {
                    while let Ok(msg) = transport::recv_control_known(
                        &mut link.control_rx,
                        wire::Lane::Control.max_body_len(),
                    )
                    .await
                    {
                        if matches!(msg, wire::ControlMessage::Notice(wire::Notice::Unlocked)) {
                            info!("Echo confirmed Mac is now UNLOCKED!");
                            sig_bg.mark_unlocked();
                            break;
                        }
                    }
                });
                let res =
                    unlock::unlock_via_ard(&dial_addr, &username, password, Some(sig), then_connect)
                        .await;
                watcher.abort();
                conn.close(0u32.into(), b"unlock done");
                res
            } else {
                unlock::unlock_via_ard(&dial_addr, &username, password, None, then_connect).await
            }
        })?;

        if let Some((u, mut p)) = save_candidate {
            if unlocked
                && launcher::prompt_yes_no(
                    &format!("Save unlock login for {stable_addr} in system keyring? [Y/n]: "),
                    true,
                )
            {
                if let Err(e) = keyring::store(&stable_addr, &u, &p) {
                    warn!("Could not save unlock login to keyring: {e:#}");
                } else {
                    info!("Saved unlock login for {stable_addr} in system keyring.");
                }
            }
            unsafe {
                for b in p.as_bytes_mut() {
                    std::ptr::write_volatile(b, 0);
                }
            }
            p.clear();
        }

        if !unlocked {
            warn!(
                "{stable_addr} still reported Locked after VNC unlock attempt (display may need a click into the password box or a slightly longer wake)."
            );
        }
        if let Some(h) = hold {
            unlock_hold = Some((rt, h));
        }
    }

    if then_connect {
        cmd_connect(
            target,
            None,
            cmd_mode,
            grab_shortcuts,
            name_override,
            auto_yes,
            wait_for_echo_startup,
            false,
            unlock_hold,
        )
    } else {
        Ok(())
    }
}

#[allow(clippy::too_many_arguments)]
fn cmd_connect(
    target: &str,
    dial: Option<String>,
    cmd_mode: CmdKeyMode,
    grab_shortcuts: bool,
    name_override: Option<String>,
    auto_yes: bool,
    retry_for_startup: bool,
    pair_only: bool,
    unlock_hold: Option<(tokio::runtime::Runtime, unlock::UnlockHold)>,
) -> Result<()> {
    let viewer_name = name_override.unwrap_or_else(default_viewer_name);
    let identity = Identity::load_or_create(&viewer_name)?;
    let mut store = PairedStore::load()?;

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
        let mut link = if retry_for_startup {
            let mut last_err = None;
            let mut connected = None;
            for attempt in 1..=15 {
                match EchoLink::dial(&dial_addr, &identity, pinned_key, Duration::from_secs(3)).await {
                    Ok(l) => {
                        connected = Some(l);
                        break;
                    }
                    Err(e) => {
                        last_err = Some(e);
                        info!("Waiting for Echo to start on {stable_addr} (attempt {attempt}/15)...");
                        tokio::time::sleep(Duration::from_secs(1)).await;
                    }
                }
            }
            match connected {
                Some(l) => l,
                None => return Err(last_err.unwrap()),
            }
        } else {
            EchoLink::dial(&dial_addr, &identity, pinned_key, Duration::from_secs(6)).await?
        };
        let knows_mac = store.contains_key(link.peer_key);

        let mac_name = link
            .admit(&viewer_name, knows_mac, |mac_name, code| async move {
                let grouped = format!("{} {}", &code[..3], &code[3..]);
                println!("\n=== Pair with {mac_name} ===");
                println!("Code:  {grouped}");
                println!("Confirm this code matches on {mac_name} and click Allow there.");
                if auto_yes {
                    println!("(--yes set: confirmed locally, waiting for {mac_name}...)");
                    return true;
                }
                tokio::task::spawn_blocking(move || {
                    print!("Does the code match? [Y/n]: ");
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

        store.remember(mac_name.clone(), stable_addr.clone(), link.peer_key)?;
        Ok::<_, anyhow::Error>((link, mac_name))
    });
    let (link, mac_name) = match admitted {
        Ok(admitted) => admitted,
        Err(error) => {
            // The question about the code may still wait at the keyboard, and nothing waits for it now.
            rt.shutdown_background();
            return Err(error);
        }
    };

    if pair_only {
        link.connection.close(0u32.into(), b"paired");
        info!("Paired with '{mac_name}'!");
        return Ok(());
    }

    info!(
        "Admitted to '{mac_name}'! Starting viewer window (Command key = {:?})...",
        cmd_mode
    );

    let here = viewer_name.clone();
    run_viewer(&rt, Opened { link, mac_name, here, dial_addr, stable_addr, cmd_mode, grab_shortcuts, events: false })?;
    // Explicitly drop the VNC unlock hold on exit (letting macOS re-lock if it was locked).
    drop(unlock_hold);
    Ok(())
}

/// The session's window, until the session is over. What ended it when that wasn't the person here: the words the
/// connection gave.
/// How a session ended that the person here hadn't ended.
struct EndedThere {
    /// What the connection said.
    text: String,
    /// Another account had come in front there, and Echo shares only the account in front.
    other_account: bool,
}

fn run_viewer(rt: &tokio::runtime::Runtime, opened: Opened) -> Result<Option<EndedThere>> {
    let event_loop = EventLoop::<AppEvent>::with_user_event().build()?;
    event_loop.set_control_flow(ControlFlow::Wait);
    let proxy = event_loop.create_proxy();

    let mut app = ViewerApp::new(rt.handle().clone(), proxy, opened.here);
    app.peer_key = opened.link.peer_key.to_hex();
    app.events = opened.events;
    app.pending_link = Some(opened.link);
    app.mac_name = opened.mac_name;
    app.dial_addr = opened.dial_addr;
    app.stable_addr = opened.stable_addr;
    app.cmd_mode = opened.cmd_mode;
    app.grab_enabled = opened.grab_shortcuts;

    event_loop.run_app(&mut app)?;
    app.unlock_hold = None;
    let other_account = app.other_account;
    Ok(app.ended_there.take().map(|text| EndedThere { text, other_account }))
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
///                                                 why: other-account where another account came in front there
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
    let identity = Identity::load_or_create(&viewer_name)?;
    let mut store = PairedStore::load()?;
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
            rt.shutdown_background();
            return Ok(());
        }
        Step::Stopped => {
            say(json!({"event": "stopped"}));
            rt.shutdown_background();
            return Ok(());
        }
    };
    store.remember(mac_name.clone(), stable_addr.clone(), link.peer_key)?;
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
    let ended = run_viewer(&rt, opened)?;
    say(json!({
        "event": "ended",
        "by": if ended.is_some() { "there" } else { "here" },
        "name": mac_name,
        "text": ended.as_ref().map(|ended| ended.text.as_str()),
        "why": ended.as_ref().filter(|ended| ended.other_account).map(|_| "other-account"),
    }));
    rt.shutdown_background();
    Ok(())
}

/// The key that takes control of the other computer and gives it back, as a keyboard names it.
const CONTROL_KEY: &str = "Right Ctrl";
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
    launcher: Option<LauncherController>,
    pending_link: Option<EchoLink>,
    unlock_hold: Option<UnlockHold>,
    mac_name: String,
    here: String,
    dial_addr: String,
    stable_addr: String,
    unlock_in_progress: bool,
    live_unlock_signal: Option<UnlockSignal>,
    unlock_try: UnlockTry,
    cmd_mode: CmdKeyMode,
    grab_enabled: bool,
    // Drop Wayland-bound resources (inhibitor, GPU surface) strictly before `window` and `EventLoop`.
    inhibitor: Option<ShortcutInhibitor>,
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
    modifiers: ModifiersState,
    remote_modifiers: u8,
    cursor_pos: (f64, f64),
    buttons_mask: u8,
    last_click: Option<(Instant, u8, (f64, f64))>,
    click_count: u8,
    focused: bool,
    last_status: Option<StatusInfo>,
    scale_mode: ScaleMode,
    remote_cursor: CursorIcon,
    cursor_shown: CursorIcon,
    // What the connection said when the session ended and the person here hadn't ended it.
    ended_there: Option<String>,
    // The other computer said another account came in front there.
    other_account: bool,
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
    /// Whether this computer's own sharing is followed yet, where it is asked, and what it last said.
    following: bool,
    host_port: u16,
    host: Option<serde_json::Value>,
    /// What the switch was asked for and when, until this computer's sharing is that.
    turning: Option<(bool, Instant)>,
    laptop: bool,
}

impl ViewerApp {
    fn new(rt_handle: tokio::runtime::Handle, proxy: EventLoopProxy<AppEvent>, here: String) -> Self {
        Self {
            rt_handle,
            launcher: None,
            pending_link: None,
            unlock_hold: None,
            mac_name: String::new(),
            here,
            dial_addr: String::new(),
            stable_addr: String::new(),
            unlock_in_progress: false,
            live_unlock_signal: None,
            unlock_try: UnlockTry::Idle,
            cmd_mode: CmdKeyMode::Super,
            grab_enabled: true,
            inhibitor: None,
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
            modifiers: ModifiersState::empty(),
            remote_modifiers: 0,
            cursor_pos: (0.0, 0.0),
            buttons_mask: 0,
            last_click: None,
            click_count: 1,
            focused: true,
            last_status: None,
            scale_mode: ScaleMode::Fit,
            remote_cursor: CursorIcon::Default,
            cursor_shown: CursorIcon::Default,
            ended_there: None,
            other_account: false,
            events: false,
            peer_key: String::new(),
            macs: Vec::new(),
            before: Vec::new(),
            looking: false,
            looked: None,
            following: false,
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
        if self.inhibitor.is_some() {
            info!("The desktop's shortcuts go to the other computer while it is controlled (grab={})", self.grab_enabled);
        }
        self.sync_frame_interval();
        self.follow_host();
        self.look_for_computers();
    }

    /// Hears what this computer shares for as long as the window stands, for the list's first row.
    fn follow_host(&mut self) {
        if self.following {
            return;
        }
        self.following = true;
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
        found.key.as_deref().is_some_and(|key| !self.peer_key.is_empty() && key == self.peer_key)
            || found::same(&found.address, &self.stable_addr)
    }

    /// The list of computers: this one and who uses it, those paired with it, and those found that are not.
    fn side(&self) -> Side {
        let host = self.host.as_ref();
        let guest = host.map(|host| &host["session"]).filter(|session| session.is_object()).map(|session| {
            let name = session["viewer"].as_str().unwrap_or_default().to_owned();
            Guest { machine: Machine::of_device(session["kind"].as_str(), &name), name }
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
    /// such window, Echo is started for it.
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
                (None, _) => std::env::current_exe().and_then(|this| start(&this, &["launch"])),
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
            watch_only: said(|s| s.watch_only),
            accessibility_off: said(|s| s.accessibility_off),
            displays: status.map(|s| s.displays.clone()).unwrap_or_default(),
            display: status.and_then(|s| s.display_id),
            actual_size: self.scale_mode == ScaleMode::Native1to1,
            stats_shown: self.stats_shown,
            full_screen: self.window.as_ref().is_some_and(|window| window.fullscreen().is_some()),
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
        .map(|(label, value)| (label.to_owned(), value))
        .collect()
    }

    /// Tells the chrome what is so, and lets go of the other computer as this one stops holding it.
    fn refresh(&mut self, now: Instant) {
        // The numbers stand as they were while their card goes.
        if self.stats_shown {
            self.stats = self.count();
        }
        let facts = self.facts();
        self.chrome.set_facts(facts, now);
        // Nothing goes to a picture the list or its question stands over.
        let holds = self.chrome.controls() && self.focused && !self.chrome.covered();
        if holds != self.holding {
            self.holding = holds;
            if !holds {
                // Once, as control stops: a visit only watched never lets go.
                self.buttons_mask = 0;
                self.send_input(InputMessage::LetGo);
            }
            if let Some(inhibitor) = &mut self.inhibitor {
                inhibitor.set_active(self.grab_enabled && holds);
            }
            info!("Keys and clicks go to {}", if holds { self.mac_name.as_str() } else { "this computer" });
        }
        self.sync_cursor();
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
        let wake = [self.chrome.next_wake(Instant::now()), self.viewport_due, self.look_due(), self.turn_due()]
            .into_iter()
            .flatten()
            .min();
        event_loop.set_control_flow(match wake {
            Some(at) => ControlFlow::WaitUntil(at),
            None => ControlFlow::Wait,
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

    /// Takes control of the other computer, or goes back to watching it: where its picture shows and it lets
    /// itself be controlled.
    fn set_controlling(&mut self, controlling: bool) {
        if self.chrome.live() && self.chrome.can_control() {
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
            Action::ShowDisplay(id) => self.command(SessionCommand::ShowDisplay(id)),
            Action::DragWindow => {
                // The desktop moves the window from here on, and keeps the button's release for itself.
                self.chrome_press = false;
                if let Some(window) = &self.window {
                    let _ = window.drag_window();
                }
            }
            Action::Unlock(password) => self.unlock_with(password),
            Action::RetryPicture => self.command(SessionCommand::RetryPicture),
        }
        self.draw();
    }

    /// Sends what the person typed for the other computer's lock screen, once. It types it there only while that
    /// lock screen still stands, and it is kept nowhere here. A password that can't be sent says so at once; one
    /// the other computer hasn't unlocked for in time says it is still locked.
    fn unlock_with(&mut self, mut password: String) {
        let locked = self.last_status.as_ref().is_some_and(|s| s.is_locked && s.may_unlock && !s.lid_closed);
        if self.unlock_in_progress || !locked {
            wipe(&mut password);
            return;
        }
        if password.is_empty() || password.len() > TYPED_TEXT_MAX_BYTES || password.chars().any(char::is_control) {
            wipe(&mut password);
            self.unlock_try = UnlockTry::CantType;
            return;
        }
        self.send_input(InputMessage::Unlock { text: password, sent: 0 });
        self.unlock_try = UnlockTry::Sending;
        self.await_unlock();
    }

    /// Waits for the other computer to unlock, as long as a password sent to it is given.
    fn await_unlock(&mut self) {
        let signal = UnlockSignal::default();
        self.live_unlock_signal = Some(signal.clone());
        self.unlock_in_progress = true;
        let proxy = self.proxy.clone();
        self.rt_handle.spawn(async move {
            let unlocked = signal.wait_timeout(UNLOCK_WAITS).await;
            let _ = proxy.send_event(AppEvent::Ui(UiEvent::UnlockFinished {
                unlocked,
                hold: None,
                error: None,
            }));
        });
    }

    /// Unlocks the other computer with the login saved for it in the keyring, where there is one.
    fn trigger_live_unlock(&mut self) {
        if self.unlock_in_progress {
            return;
        }
        let Some(status) = self.last_status.as_ref() else {
            return;
        };
        if !status.is_locked || status.lid_closed {
            return;
        }
        let use_native = status.may_unlock;
        let Some((username, password)) = keyring::lookup(&self.stable_addr) else {
            let note = format!("No login is saved for {}.", self.mac_name);
            self.chrome.show_note(&note, Instant::now());
            return;
        };
        if use_native {
            // Echo 0.3.0+ native unlock: send UnlockText straight over the active Echo session (zero VNC!).
            info!("Sending native Echo unlock over active session...");
            self.unlock_with(password);
            return;
        }
        let dial = self.dial_addr.clone();
        let sig = UnlockSignal::default();
        self.live_unlock_signal = Some(sig.clone());
        self.unlock_in_progress = true;
        self.unlock_try = UnlockTry::Sending;

        let proxy = self.proxy.clone();
        self.rt_handle.spawn(async move {
            let ev = match unlock::unlock_via_ard(&dial, &username, password, Some(sig), true).await {
                Ok((unlocked, hold)) => UiEvent::UnlockFinished {
                    unlocked,
                    hold,
                    error: None,
                },
                Err(e) => UiEvent::UnlockFinished {
                    unlocked: false,
                    hold: None,
                    error: Some(format!("Unlock failed: {e}")),
                },
            };
            let _ = proxy.send_event(AppEvent::Ui(ev));
        });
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
            self.send_input(InputMessage::LetGo);
        }
        let note = match self.cmd_mode {
            CmdKeyMode::Super => "Super is Command there.",
            CmdKeyMode::Alt => "Alt is Command there.",
        };
        self.chrome.show_note(note, Instant::now());
    }

    fn normalized_pointer(&self) -> (u16, u16) {
        let Some(renderer) = &self.renderer else {
            return (0, 0);
        };
        let rect = renderer.picture_rect();
        if rect.width <= 0.0 || rect.height <= 0.0 {
            return (0, 0);
        }
        let fx = ((self.cursor_pos.0 - rect.x) / rect.width).clamp(0.0, 1.0);
        let fy = ((self.cursor_pos.1 - rect.y) / rect.height).clamp(0.0, 1.0);
        ((fx * 65535.0).round() as u16, (fy * 65535.0).round() as u16)
    }

    fn send_input(&mut self, msg: InputMessage) {
        match &msg {
            InputMessage::Key { modifiers, .. } | InputMessage::Paste { modifiers, .. } => {
                self.remote_modifiers = *modifiers;
            }
            InputMessage::LetGo => self.remote_modifiers = 0,
            _ => {}
        }
        if let Some(tx) = &self.cmd_tx {
            let _ = tx.send(SessionCommand::Input(msg));
        }
    }

    /// Reconciles the Mac's held modifier state (`EchoHost`'s `InputState.modifiers`) with Linux's
    /// actual `ModifiersState`, so modifiers can never stick across XKB remaps (`altwin:swap_lalt_lwin`,
    /// `ctrl:nocaps`) or compositor-intercepted key releases.
    fn sync_remote_modifiers(&mut self, allow_press: bool) {
        let mut target = to_echo_modifiers(self.modifiers, self.cmd_mode);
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

/// Overwrites a password where it lies before it is given back.
fn wipe(password: &mut String) {
    // SAFETY: zero bytes are valid UTF-8, and the string is emptied right after.
    unsafe {
        for b in password.as_bytes_mut() {
            std::ptr::write_volatile(b, 0);
        }
    }
    password.clear();
}

/// A count of bytes as a person reads it, the way a Mac writes it: 512 bytes, 38 KB, 1.2 MB, 4.07 GB.
/// A time in whole milliseconds with the unit after a space, as the other numbers have theirs: "31 ms".
fn milliseconds(ns: u64) -> String {
    format!("{:.0} ms", ns as f64 / 1e6)
}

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
        let mut attrs = WindowAttributes::default().with_title("Echo").with_name("echo-linux", "echo-linux");
        attrs = if self.launcher.is_some() {
            attrs.with_inner_size(LogicalSize::new(460.0, 440.0))
        } else {
            attrs
                .with_inner_size(LogicalSize::new(FIRST_SIZE.0, FIRST_SIZE.1))
                .with_min_inner_size(LogicalSize::new(LEAST_SIZE.0, LEAST_SIZE.1))
        };
        let window = match event_loop.create_window(attrs) {
            Ok(w) => Arc::new(w),
            Err(e) => {
                warn!("failed to create window: {e}");
                event_loop.exit();
                return;
            }
        };

        let mut renderer = match Renderer::new(window.clone()) {
            Ok(r) => r,
            Err(e) => {
                warn!("failed to initialize GPU renderer: {e:#}");
                event_loop.exit();
                return;
            }
        };

        if let Some(launcher) = &mut self.launcher {
            launcher.draw(&mut renderer, window.scale_factor());
            self.window = Some(window);
            self.renderer = Some(renderer);
            if let Some(l) = &self.launcher {
                l.update_control_flow(event_loop);
            }
            return;
        }

        self.window = Some(window);
        self.renderer = Some(renderer);
        self.begin_viewing();
        self.draw();
        self.update_control_flow(event_loop);

        if let Some(link) = self.pending_link.take() {
            let tx = spawn_session(
                link,
                self.mac_name.clone(),
                self.viewport(),
                self.frame_slot.clone(),
                self.proxy.clone(),
                &self.rt_handle,
            );
            self.cmd_tx = Some(tx);
        }
    }

    fn exiting(&mut self, _event_loop: &ActiveEventLoop) {
        if let Some(l) = &mut self.launcher {
            l.cancel_inflight();
        }
        self.command(SessionCommand::Disconnect);
        self.teardown_wayland();
        self.unlock_hold = None;
    }

    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        if let Some(launcher) = &mut self.launcher {
            if launcher.on_about_to_wait()
                && let (Some(r), Some(w)) = (&mut self.renderer, &self.window)
            {
                launcher.draw(r, w.scale_factor());
            }
            launcher.update_control_flow(event_loop);
            return;
        }
        let now = Instant::now();
        if self.viewport_due.is_some_and(|due| due <= now) {
            self.send_current_viewport();
        }
        if self.look_due().is_some_and(|due| due <= now) {
            self.look_for_computers();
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
            AppEvent::Launcher(lev) => {
                let connected = self.launcher.as_mut().and_then(|l| l.on_event(lev));
                if let Some(conn) = connected {
                    // Transition seamlessly from launcher -> live 4:4:4 Echo viewer in the SAME window!
                    self.launcher = None;
                    self.modifiers = ModifiersState::empty();
                    self.remote_modifiers = 0;
                    self.mac_name = conn.mac_name;
                    self.peer_key = conn.link.peer_key.to_hex();
                    self.dial_addr = conn.dial_addr;
                    self.stable_addr = conn.stable_addr;
                    self.unlock_hold = conn.unlock_hold;
                    // A size the desktop gives at once comes with no word of it after: it is taken up here.
                    let mut given = None;
                    if let Some(win) = &self.window {
                        win.set_cursor(CursorIcon::Default);
                        win.set_min_inner_size(Some(LogicalSize::new(LEAST_SIZE.0, LEAST_SIZE.1)));
                        given = win.request_inner_size(LogicalSize::new(FIRST_SIZE.0, FIRST_SIZE.1));
                    }
                    if let Some(renderer) = &mut self.renderer {
                        // The launcher's own picture goes.
                        renderer.set_overlay_layout(0.0, 0.0, 0, 0, 0.0);
                        if let Some(size) = given.filter(|size| size.width > 0 && size.height > 0) {
                            renderer.resize(size.width, size.height);
                        }
                    }
                    self.cursor_shown = CursorIcon::Default;
                    self.begin_viewing();
                    let tx = spawn_session(
                        conn.link,
                        self.mac_name.clone(),
                        self.viewport(),
                        self.frame_slot.clone(),
                        self.proxy.clone(),
                        &self.rt_handle,
                    );
                    self.cmd_tx = Some(tx);
                    self.draw();
                    self.update_control_flow(event_loop);
                } else if let Some(launcher) = &mut self.launcher {
                    if let (Some(r), Some(w)) = (&mut self.renderer, &self.window) {
                        launcher.draw(r, w.scale_factor());
                    }
                    launcher.update_control_flow(event_loop);
                }
            }
            AppEvent::Ui(event) => {
                match event {
                    UiEvent::PictureReady => {
                        if let Some((pic, arrival)) = self.frame_slot.take()
                            && let Some(renderer) = &mut self.renderer
                        {
                            renderer.upload_picture(&pic);
                            self.draw();
                            self.frame_slot.shown(&arrival);
                        }
                    }
                    UiEvent::StatusUpdate(info) => {
                        let info = self.pretended(info);
                        if !info.is_locked
                            && let Some(sig) = self.live_unlock_signal.take()
                        {
                            sig.mark_unlocked();
                        }
                        // A try belongs to the lock screen it was made at: once that goes, leave to unlock it
                        // does, or the lid closes, it is over.
                        if !(info.is_locked && info.may_unlock) || info.lid_closed {
                            self.unlock_try = UnlockTry::Idle;
                        }
                        self.last_status = Some(info);
                        self.draw();
                    }
                    UiEvent::UnlockFinished {
                        unlocked,
                        hold,
                        error,
                    } => {
                        self.unlock_in_progress = false;
                        self.live_unlock_signal = None;
                        if let Some(h) = hold {
                            self.unlock_hold = Some(h);
                        }
                        if let Some(err) = error {
                            warn!("{err}");
                        }
                        let locked = self.last_status.as_ref().is_some_and(|s| s.is_locked);
                        if self.unlock_try == UnlockTry::Sending {
                            self.unlock_try = if unlocked || !locked { UnlockTry::Idle } else { UnlockTry::Missed };
                        }
                        self.draw();
                    }
                    UiEvent::PointerShape(shape) => {
                        self.remote_cursor = pointer_shape_to_cursor(shape);
                        self.sync_cursor();
                    }
                    UiEvent::ClipboardSynced(msg) => info!("{msg}"),
                    UiEvent::Note(text) => {
                        self.chrome.show_note(&text, Instant::now());
                        self.draw();
                    }
                    UiEvent::OtherAccount => self.other_account = true,
                    UiEvent::Disconnected(reason) => {
                        info!("Disconnected: {reason}");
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
        if let Some(launcher) = &mut self.launcher {
            match event {
                WindowEvent::CloseRequested => {
                    launcher.cancel_inflight();
                    self.teardown_wayland();
                    event_loop.exit();
                }
                WindowEvent::Resized(sz) => {
                    if sz.width > 0 && sz.height > 0 {
                        if let (Some(r), Some(w)) = (&mut self.renderer, &self.window) {
                            r.resize(sz.width, sz.height);
                            launcher.draw(r, w.scale_factor());
                        }
                    }
                }
                WindowEvent::RedrawRequested => {
                    if let (Some(r), Some(w)) = (&mut self.renderer, &self.window) {
                        launcher.draw(r, w.scale_factor());
                    }
                }
                other => {
                    let (redraw, exit) = if let Some(w) = &self.window {
                        launcher.on_window_event(&other, w)
                    } else {
                        (false, false)
                    };
                    if exit {
                        launcher.cancel_inflight();
                        self.teardown_wayland();
                        event_loop.exit();
                        return;
                    }
                    if redraw
                        && let (Some(r), Some(w)) = (&mut self.renderer, &self.window)
                    {
                        launcher.draw(r, w.scale_factor());
                    }
                    launcher.update_control_flow(event_loop);
                }
            }
            return;
        }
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
                let own = self.buttons_mask == 0 && self.chrome.captures(position.x, position.y, now);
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
                if self.holding && !own {
                    let (x, y) = self.normalized_pointer();
                    self.send_input(InputMessage::Pointer {
                        x,
                        y,
                        buttons: self.buttons_mask,
                        sent: 0,
                        place: 0,
                    });
                }
            }
            WindowEvent::MouseInput { state, button, .. } => {
                let down = state == ElementState::Pressed;
                let (x, y) = self.cursor_pos;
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
                if self.chrome_press || (self.buttons_mask == 0 && self.chrome.captures(x, y, now)) {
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
                let (btn_num, mask) = match button {
                    MouseButton::Left => (0u8, pointer_buttons::LEFT),
                    MouseButton::Right => (1u8, pointer_buttons::RIGHT),
                    MouseButton::Middle => (2u8, pointer_buttons::OTHER),
                    MouseButton::Back => (3u8, pointer_buttons::OTHER),
                    MouseButton::Forward => (4u8, pointer_buttons::OTHER),
                    MouseButton::Other(n) => ((n as u8).min(31), pointer_buttons::OTHER),
                };
                if down {
                    self.buttons_mask |= mask;
                    if let Some((prev_t, prev_btn, (px, py))) = self.last_click
                        && prev_btn == btn_num
                        && now.duration_since(prev_t) < Duration::from_millis(400)
                        && (self.cursor_pos.0 - px).hypot(self.cursor_pos.1 - py) < 8.0
                    {
                        self.click_count = self.click_count.saturating_add(1).min(3);
                    } else {
                        self.click_count = 1;
                    }
                    self.last_click = Some((now, btn_num, self.cursor_pos));
                } else {
                    self.buttons_mask &= !mask;
                }
                self.sync_remote_modifiers(true);
                let (x, y) = self.normalized_pointer();
                self.send_input(InputMessage::Click {
                    button: btn_num,
                    down,
                    count: self.click_count.max(1),
                    x,
                    y,
                    sent: 0,
                    place: 0,
                });
            }
            WindowEvent::MouseWheel { delta, .. } => {
                if !self.holding || self.chrome.captures(self.cursor_pos.0, self.cursor_pos.1, now) {
                    return;
                }
                self.sync_remote_modifiers(true);
                let (dx, dy, lines) = match delta {
                    MouseScrollDelta::LineDelta(x, y) => {
                        ((x * 100.0).round() as i32, (y * 100.0).round() as i32, true)
                    }
                    MouseScrollDelta::PixelDelta(p) => (
                        (p.x * 100.0).round() as i32,
                        (p.y * 100.0).round() as i32,
                        false,
                    ),
                };
                self.send_input(InputMessage::Scroll {
                    dx,
                    dy,
                    lines,
                    phase: ScrollPhase::None,
                    momentum: ScrollMomentum::None,
                    sent: 0,
                    place: 0,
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
                use winit::keyboard::KeyCode;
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

                // The same and a few things more, for a keyboard without that key: Ctrl + Alt + Shift with G for
                // control, K for the key that is Command there, U to unlock with a saved login, C for the
                // clipboard.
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
                        KeyCode::KeyU => {
                            self.trigger_live_unlock();
                            true
                        }
                        KeyCode::KeyC => {
                            self.command(SessionCommand::SyncClipboard);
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
                                if let Some(mut pasted) = clipboard::read_text() {
                                    self.chrome.key_text(&pasted, now);
                                    wipe(&mut pasted);
                                }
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

                if let Some((mac_code, mod_bit)) =
                    resolve_key(code, &logical_key, location, self.cmd_mode)
                {
                    let mut echo_mods = to_echo_modifiers(self.modifiers, self.cmd_mode);
                    if let Some(bit) = mod_bit {
                        if down {
                            echo_mods |= bit;
                        } else {
                            echo_mods &= !bit;
                        }
                    }

                    // Send local Linux Wayland clipboard + ⌘V atomically via EchoWire v5 Paste!
                    if down
                        && is_cmd_v(mac_code, echo_mods)
                        && let Some(text) = clipboard::read_text()
                        && text.len() <= CLIPBOARD_MAX_BYTES
                    {
                        self.send_input(InputMessage::Paste {
                            text,
                            code: mac_code,
                            down: true,
                            modifiers: echo_mods,
                            sent: 0,
                        });
                    } else {
                        self.send_input(InputMessage::Key {
                            code: mac_code,
                            down,
                            modifiers: echo_mods,
                            sent: 0,
                        });
                    }
                }
            }
            WindowEvent::DroppedFile(path) => {
                if self.holding {
                    let (x, y) = self.normalized_pointer();
                    self.command(SessionCommand::DropFile { path, x, y });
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
fn start(program: &std::path::Path, words: &[&str]) -> io::Result<()> {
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
