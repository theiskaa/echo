//! What the person at this computer sees and decides while it is shared: who is connected, a device asking to
//! connect, the code a new device scans, and the devices they allowed. The bar's panel and `echo-linux host` read
//! it and answer over a socket only this user can open; the terminal `echo-linux share` runs in still takes a yes.

use crate::files::Keeping;
use crate::identity::{KeyHash, data_dir, write_private_file};
use crate::invite::{self, Invites};
use crate::sound;
use crate::turn::Turns;
use crate::wire::{INVITE_SECRET_SIZE, Invite, InviteSpent, TailnetRoute, TailnetRouteKind, ViewerKind};
use anyhow::{Context, Result, bail};
use rand::RngCore;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};
use std::collections::{BTreeMap, BTreeSet, HashMap, VecDeque};
use std::io::{BufRead, Write};
use std::net::IpAddr;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::{UnixListener, UnixStream};
use tokio::sync::{Notify, mpsc, oneshot, watch};
use tracing::{debug, warn};

/// How long a request stays up for the person here to answer.
pub const DECISION_WINDOW: Duration = Duration::from_secs(60);
// Enough for a second try, too few to keep trying until a code matches another viewer's or a secret is guessed.
const TRIES_PER_MINUTE: usize = 3;
// A new code this often while one shows, so two are good at once at most: the one on screen and the one before it,
// which a device may have read in its last second there.
const CODE_EVERY: Duration = Duration::from_secs(30);
// Five minutes of codes, then none until the person asks again: a panel left open isn't a way in all day.
const CODES_MOST: usize = 10;
// How long Tailscale and Avahi are given to say this computer's names and addresses.
const PLACES_LIMIT: Duration = Duration::from_secs(2);
const TICK: Duration = Duration::from_millis(500);
// How long Stop keeps a device out: past its whole time of trying again, where the notice that its session ended was
// lost on a stalled link. `HostService.stopHolds` is why it is this long.
const STOP_HOLDS: Duration = Duration::from_secs(150);

/// How this computer ends a session.
#[derive(Clone, Copy, PartialEq, Eq)]
pub enum End {
    No,
    /// The person here stopped it, or another viewer took its place: it is told the session ended, and given a
    /// moment to close.
    Goodbye,
    /// Its own viewer came back on a new connection, as one does when this one stalls: it just closes, so the
    /// viewer doesn't take it for the end of its visit.
    HandOver,
}

/// A viewer's session as it begins: its number, and what the person here may change of it while it lasts.
pub struct Seated {
    pub session: u64,
    pub ended: watch::Receiver<End>,
    pub may_hear: watch::Receiver<bool>,
    pub may_unlock: watch::Receiver<bool>,
    /// What is asked of this computer's sound: by the viewer, and by the person here, who may stop it.
    pub ask_sound: mpsc::UnboundedSender<sound::Ask>,
    pub sound_asked: mpsc::UnboundedReceiver<sound::Ask>,
}

/// How long after a device left a yes is still not taken: what it clicked as it left gets here after it, by as long as
/// the window takes to start `echo-linux host`. Not measured. It is shorter than the 800 ms that Allow takes to come up
/// where Stop was (`arming` in `Approval.qml`), so no button that is lit is refused.
const LAST_CLICKS: Duration = Duration::from_millis(500);

/// What the person here lets a device do beyond seeing this computer and controlling it, only once they say so.
#[derive(Clone, Copy)]
enum May {
    /// Hear all that this computer plays.
    Hear,
    /// Type this computer's password at its lock screen.
    Unlock,
}

/// The viewers the person here allowed to connect, kept in `allowed.json` beside this computer's key. A viewer is
/// here only because the person here said yes to it, never because this computer connected to it.
#[derive(Debug, Default, Serialize, Deserialize)]
struct AllowedViewers {
    // By the hex of the viewer's key hash.
    viewers: BTreeMap<String, AllowedViewer>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct AllowedViewer {
    name: String,
    // Neither is known of a viewer allowed before they were kept.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    kind: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    added: Option<u64>,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    hear: bool,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    unlock: bool,
}

impl AllowedViewers {
    fn load(path: &Path) -> Result<Self> {
        if !path.exists() {
            return Ok(Self::default());
        }
        let raw = std::fs::read_to_string(path).with_context(|| format!("reading {}", path.display()))?;
        serde_json::from_str(&raw).with_context(|| format!("parsing {}", path.display()))
    }

    fn save(&self, path: &Path) -> Result<()> {
        write_private_file(path, serde_json::to_string_pretty(self)?.as_bytes())
    }
}

fn kind_word(kind: ViewerKind) -> &'static str {
    match kind {
        ViewerKind::Mac => "mac",
        ViewerKind::IPhone => "iphone",
        ViewerKind::IPad => "ipad",
    }
}

fn millis(time: SystemTime) -> u64 {
    time.duration_since(UNIX_EPOCH).map_or(0, |since| since.as_millis() as u64)
}

// A device asking to connect, until the person answers, its minute ends or it leaves.
struct Waiting {
    id: u64,
    viewer: String,
    kind: ViewerKind,
    // The digits both sides show; none for a device that scanned this computer's code.
    code: Option<String>,
    until: SystemTime,
    answer: oneshot::Sender<bool>,
}

// A device whose asking ended with no answer in time.
struct Lapsed {
    viewer: String,
    kind: ViewerKind,
    at: SystemTime,
}

/// How files crossed.
#[derive(Clone, Copy)]
pub enum How {
    /// They are in Downloads/Echo.
    Saved,
    /// They are on the clipboard here.
    Pasted,
    /// They were dropped on a program here, which took them.
    Dropped,
    /// They were copied here, and the device has them.
    Taken,
}

// Files a device sent here, or took.
struct Landed {
    viewer: String,
    // The first item's name as it was saved, and how many came beside each other.
    name: String,
    count: usize,
    how: How,
    at: SystemTime,
}

// The panel's view that shows codes, open: codes are made for as long as it is.
struct Sheet {
    // The socket connection that opened it; codes end when it closes.
    owner: u64,
    made: usize,
    last: Option<Instant>,
    // Why no code can be made, in the person's words.
    problem: Option<String>,
}

// The code on show.
struct Shown {
    text: String,
    // The code's modules a row at a time, `1` for a dark one, with no quiet zone around them.
    rows: Vec<String>,
    replaced: SystemTime,
    ends: Instant,
}

struct Session {
    id: u64,
    key: KeyHash,
    viewer: String,
    kind: ViewerKind,
    since: SystemTime,
    end: watch::Sender<End>,
    may_hear: watch::Sender<bool>,
    may_unlock: watch::Sender<bool>,
    ask_sound: mpsc::UnboundedSender<sound::Ask>,
    hears: bool,
    // When it first asked to hear this computer and may not: said here once, with how to let it.
    asked_sound: Option<SystemTime>,
    // The display it shows and the size it asked for.
    showing: Option<(String, u32, u32)>,
}

#[derive(Default)]
struct Inner {
    tries: VecDeque<Instant>,
    exchanging: bool,
    waiting: Option<Waiting>,
    asked: u64,
    // The last asking nobody answered, said with its time: what asked the person shows it for a moment after.
    lapsed: Option<Lapsed>,
    // The last files that came, said with their time: what shows the banner shows it for a moment after.
    landed: Option<Landed>,
    invites: Invites,
    sheet: Option<Sheet>,
    shown: Option<Shown>,
    session: Option<Session>,
    sessions: u64,
    // The last device that was connected, by name, and when it left.
    left: Option<(String, Instant)>,
    // When the person here last stopped each device's session.
    stopped: HashMap<KeyHash, Instant>,
    routes: Vec<TailnetRoute>,
    local: Option<String>,
    // The socket connections that put a device's asking in front of the person wherever they are on this
    // computer, as the bar does. While there is one, nothing else needs to show the question.
    cards: BTreeSet<u64>,
}

impl Inner {
    fn prune(&mut self, now: Instant) {
        while self.tries.front().is_some_and(|at| now.duration_since(*at) >= Duration::from_secs(60)) {
            self.tries.pop_front();
        }
    }

    // Whether the person here stopped this device's session too recently for it to have another.
    fn keeps_out(&self, key: KeyHash, now: Instant) -> bool {
        self.stopped.get(&key).is_some_and(|at| now.duration_since(*at) < STOP_HOLDS)
    }

    // Refuses a yes that may still be a click of the device that just left.
    fn past_last_clicks(&self, now: Instant) -> Result<(), String> {
        match &self.left {
            Some((viewer, at)) if now.duration_since(*at) < LAST_CLICKS => {
                Err(format!("\"{viewer}\" was connected a moment ago. Try again."))
            }
            _ => Ok(()),
        }
    }

    // No code shows while a device is connected or one waits for the person: this computer's whole screen is
    // what a viewer sees, a code on it too, and whoever is in a session moves its pointer.
    fn hides_codes(&self) -> Option<&'static str> {
        if self.session.is_some() {
            Some("A device is connected. Stop its session to show a code.")
        } else if self.waiting.is_some() {
            Some("A device is waiting for your answer.")
        } else {
            None
        }
    }

    // No code made before is good from now. The next is due as soon as one may show again, not when the one
    // shown would have been replaced.
    fn end_codes(&mut self) {
        self.invites.end_good();
        self.shown = None;
        if let Some(sheet) = self.sheet.as_mut() {
            sheet.last = None;
        }
    }
}

pub struct Host {
    pub name: String,
    pub key: KeyHash,
    port: u16,
    // Where the devices allowed are kept. It is changed, and read to give a device its session, only while `inner` is
    // held: a device forgotten meanwhile gets none.
    allowed: PathBuf,
    inner: Mutex<Inner>,
    pub turns: Arc<Turns>,
    pub kept: Keeping,
    changed: watch::Sender<u64>,
    quit: Notify,
}

impl Host {
    pub fn new(name: String, key: KeyHash, port: u16, allowed: PathBuf) -> Arc<Self> {
        let (changed, _) = watch::channel(0);
        let (inner, turns, quit) = (Mutex::new(Inner::default()), Arc::default(), Notify::new());
        Arc::new(Self { name, key, port, allowed, inner, turns, kept: Keeping::default(), changed, quit })
    }

    fn inner(&self) -> MutexGuard<'_, Inner> {
        self.inner.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn touch(&self) {
        self.changed.send_modify(|count| *count += 1);
    }

    /// Resolves once the person here turned sharing off.
    pub async fn quit(&self) {
        self.quit.notified().await;
    }

    // ---------------------------------------------------------------------------------------------------------
    // Admission: one exchange at a time, a few a minute at most.
    // ---------------------------------------------------------------------------------------------------------

    /// Whether the person here allowed this viewer. A list that can't be read allows nobody.
    pub fn allows(&self, key: KeyHash) -> bool {
        AllowedViewers::load(&self.allowed).is_ok_and(|list| list.viewers.contains_key(&key.to_hex()))
    }

    /// The person here said yes to this viewer: it may connect from now on, whatever Stop said before.
    pub fn allow(&self, key: KeyHash, name: &str, kind: ViewerKind) -> Result<()> {
        let mut inner = self.inner();
        let mut list = AllowedViewers::load(&self.allowed)?;
        let viewer = AllowedViewer {
            name: name.to_owned(),
            kind: Some(kind_word(kind).to_owned()),
            added: Some(millis(SystemTime::now())),
            hear: false,
            unlock: false,
        };
        list.viewers.insert(key.to_hex(), viewer);
        list.save(&self.allowed)?;
        inner.stopped.remove(&key);
        Ok(())
    }

    pub fn begin(&self) -> bool {
        let mut inner = self.inner();
        let now = Instant::now();
        inner.prune(now);
        if inner.exchanging || inner.tries.len() >= TRIES_PER_MINUTE {
            return false;
        }
        inner.tries.push_back(now);
        inner.exchanging = true;
        true
    }

    pub fn end_exchange(&self) {
        self.inner().exchanging = false;
    }

    /// Whether a proof matches a code still good, using nothing. A proof that matches none counts as a try, so a
    /// secret can't be guessed at any faster than a code: once the minute's tries are spent no proof is looked
    /// at, and `begin`, asked next, says no as it does to a code.
    pub fn check(&self, proof: &[u8; 32], viewer: KeyHash) -> Option<InviteSpent> {
        let mut inner = self.inner();
        let now = Instant::now();
        inner.prune(now);
        if inner.tries.len() >= TRIES_PER_MINUTE {
            return None;
        }
        let spent = inner.invites.check(proof, self.key, viewer, now);
        if spent == Some(InviteSpent::RanOut) {
            inner.tries.push_back(now);
        }
        spent
    }

    /// Uses the code a proof matches: none shown before is good from now.
    pub fn spend(&self, proof: &[u8; 32], viewer: KeyHash) -> Option<InviteSpent> {
        let spent = {
            let mut inner = self.inner();
            let spent = inner.invites.spend(proof, self.key, viewer, Instant::now());
            if spent.is_none() {
                inner.end_codes();
            }
            spent
        };
        self.touch();
        spent
    }

    /// Asks the person here whether a device may connect, with the digits it shows, or none for one that scanned
    /// this computer's code. No answer in time, or a device that leaves, is a no.
    pub async fn ask(
        &self,
        viewer: &str,
        kind: ViewerKind,
        code: Option<&str>,
        left: impl Future<Output = quinn::ConnectionError>,
    ) -> bool {
        let (answer, answered) = oneshot::channel();
        let id = {
            let mut inner = self.inner();
            if inner.waiting.is_some() {
                return false;
            }
            inner.asked += 1;
            let waiting = Waiting {
                id: inner.asked,
                viewer: viewer.to_owned(),
                kind,
                code: code.map(str::to_owned),
                until: SystemTime::now() + DECISION_WINDOW,
                answer,
            };
            inner.waiting = Some(waiting);
            inner.lapsed = None;
            inner.end_codes();
            inner.asked
        };
        self.touch();
        println!("\n\"{viewer}\" wants to connect to this computer.");
        match code {
            Some(code) => {
                println!("Code: {} {}", &code[..3], &code[3..]);
                println!("If \"{viewer}\" shows the same code, allow it in Echo's panel, or type yes here.");
            }
            None => println!("It scanned this computer's code. Allow it in Echo's panel, or type yes here."),
        }
        let (allowed, ran_out) = tokio::select! {
            answer = answered => (answer.unwrap_or(false), false),
            _ = tokio::time::sleep(DECISION_WINDOW) => (false, true),
            _ = left => (false, false),
        };
        {
            let mut inner = self.inner();
            if inner.waiting.as_ref().is_some_and(|waiting| waiting.id == id) {
                inner.waiting = None;
            }
            if ran_out {
                inner.lapsed = Some(Lapsed { viewer: viewer.to_owned(), kind, at: SystemTime::now() });
            }
        }
        self.touch();
        println!("{}", if allowed { format!("\"{viewer}\" may connect.") } else { format!("\"{viewer}\" was not allowed.") });
        allowed
    }

    /// The person's answer to the request with this id. A yes is not taken while a device is connected, or just after:
    /// what it does here can't be told from what the person does, and a device in a session doesn't let another in.
    pub fn answer(&self, id: u64, allowed: bool) -> Result<(), String> {
        {
            let mut inner = self.inner();
            if inner.waiting.as_ref().is_none_or(|waiting| waiting.id != id) {
                return Err("That request is no longer waiting.".to_owned());
            }
            if allowed && let Some(session) = &inner.session {
                return Err(format!("\"{}\" is connected. Stop its session, then allow.", session.viewer));
            }
            if allowed {
                inner.past_last_clicks(Instant::now())?;
            }
            if let Some(waiting) = inner.waiting.take() {
                let _ = waiting.answer.send(allowed);
            }
        }
        self.touch();
        Ok(())
    }

    /// Reads the terminal this runs in for as long as there is one: a line typed while a device waits answers it,
    /// yes or anything else.
    pub fn hear_terminal(self: &Arc<Self>) {
        let host = self.clone();
        // A blocked read of the terminal can't be cancelled, so one thread reads it for the life of the process.
        std::thread::spawn(move || {
            for line in std::io::stdin().lock().lines().map_while(std::result::Result::ok) {
                let Some(id) = host.inner().waiting.as_ref().map(|waiting| waiting.id) else {
                    continue;
                };
                let yes = matches!(line.trim().to_ascii_lowercase().as_str(), "y" | "yes");
                if let Err(why) = host.answer(id, yes) {
                    println!("{why}");
                }
            }
        });
    }

    // ---------------------------------------------------------------------------------------------------------
    // The session: one viewer at a time.
    // ---------------------------------------------------------------------------------------------------------

    /// A viewer was let in: it takes the place of the one before it, and no code is good from now. None for one the
    /// person here forgot while it was being let in, or stopped a moment ago.
    pub fn connected(&self, key: KeyHash, viewer: &str, kind: ViewerKind) -> Option<Seated> {
        let (end, ended) = watch::channel(End::No);
        let (ask_sound, sound_asked) = mpsc::unbounded_channel();
        let (session, may_hear, may_unlock) = {
            let mut inner = self.inner();
            let mut list = AllowedViewers::load(&self.allowed).unwrap_or_default();
            let known = list.viewers.get_mut(&key.to_hex())?;
            if inner.keeps_out(key, Instant::now()) {
                return None;
            }
            let (hears, may_hear) = watch::channel(known.hear);
            let (unlocks, may_unlock) = watch::channel(known.unlock);
            // It may have been renamed since. A list that can't be saved keeps the old name, and it still gets in.
            let said = Some(kind_word(kind).to_owned());
            if known.name != viewer || known.kind != said {
                (known.name, known.kind) = (viewer.to_owned(), said);
                if let Err(error) = list.save(&self.allowed) {
                    warn!("The device's new name wasn't saved: {error:#}");
                }
            }
            inner.sessions += 1;
            let session = Session {
                id: inner.sessions,
                key,
                viewer: viewer.to_owned(),
                kind,
                since: SystemTime::now(),
                end,
                may_hear: hears,
                may_unlock: unlocks,
                ask_sound: ask_sound.clone(),
                hears: false,
                asked_sound: None,
                showing: None,
            };
            if let Some(before) = inner.session.replace(session) {
                let _ = before.end.send(if before.key == key { End::HandOver } else { End::Goodbye });
            }
            inner.end_codes();
            (inner.sessions, may_hear, may_unlock)
        };
        self.touch();
        Some(Seated { session, ended, may_hear, may_unlock, ask_sound, sound_asked })
    }

    pub fn showing(&self, id: u64, display: &str, width: u32, height: u32) {
        self.tell_of(id, |session| session.showing = Some((display.to_owned(), width, height)));
    }

    /// The viewer started to hear this computer, or stopped.
    pub fn hears(&self, id: u64, hears: bool) {
        self.tell_of(id, |session| session.hears = hears);
    }

    /// The viewer asked to hear this computer, which the person here hasn't let it.
    pub fn asked_sound(&self, id: u64) {
        self.tell_of(id, |session| _ = session.asked_sound.get_or_insert_with(SystemTime::now));
    }

    fn tell_of(&self, id: u64, change: impl FnOnce(&mut Session)) {
        {
            let mut inner = self.inner();
            let Some(session) = inner.session.as_mut().filter(|session| session.id == id) else {
                return;
            };
            change(session);
        }
        self.touch();
    }

    /// Files a device sent are here, or it has those it took. It may have left by now, and another come.
    pub fn landed(&self, viewer: &str, name: &str, count: usize, how: How) {
        let (viewer, name) = (viewer.to_owned(), name.to_owned());
        let landed = Landed { viewer, name, count, how, at: SystemTime::now() };
        self.inner().landed = Some(landed);
        self.touch();
    }

    /// Whether the person here ended this device's session: stopped it, or forgot the device.
    pub fn turned_away(&self, key: KeyHash) -> bool {
        self.inner().keeps_out(key, Instant::now()) || !self.allows(key)
    }

    pub fn left(&self, id: u64) {
        {
            let mut inner = self.inner();
            let Some(session) = inner.session.take_if(|session| session.id == id) else {
                return;
            };
            inner.left = Some((session.viewer, Instant::now()));
        }
        self.touch();
    }

    /// Ends the session of the device using this computer, and keeps it out for a while.
    pub fn stop(&self) -> Result<(), String> {
        let mut inner = self.inner();
        let Some(session) = &inner.session else {
            return Err("No device is connected.".to_owned());
        };
        let _ = session.end.send(End::Goodbye);
        let key = session.key;
        inner.stopped.insert(key, Instant::now());
        Ok(())
    }

    /// Stops what the device using this computer hears of it, until it asks again.
    fn mute(&self) -> Result<(), String> {
        let inner = self.inner();
        let session = inner.session.as_ref().filter(|session| session.hears).ok_or("No device hears this computer.")?;
        let _ = session.ask_sound.send(sound::Ask::Stop);
        Ok(())
    }

    /// The person here chose whether this device may do one thing more. A yes is not taken while a device is connected
    /// or just after, as `answer` takes none, and lets in again one that was stopped to give it. A no counts at once,
    /// before it is saved.
    fn let_it(&self, may: May, key: &str, allowed: bool) -> Result<(), String> {
        {
            let mut inner = self.inner();
            if allowed && let Some(session) = &inner.session {
                let what = match may {
                    May::Hear => "Sound",
                    May::Unlock => "Unlock",
                };
                return Err(format!("\"{}\" is connected. Disconnect it, then turn on {what}.", session.viewer));
            }
            if allowed {
                inner.past_last_clicks(Instant::now())?;
            }
            if let Some(session) = inner.session.as_ref().filter(|session| session.key.to_hex() == key) {
                let told = match may {
                    May::Hear => &session.may_hear,
                    May::Unlock => &session.may_unlock,
                };
                told.send_replace(allowed);
            }
            let failed = |error: anyhow::Error| format!("{error:#}");
            let mut list = AllowedViewers::load(&self.allowed).map_err(failed)?;
            let device = list.viewers.get_mut(key).ok_or("No such device.")?;
            match may {
                May::Hear => device.hear = allowed,
                May::Unlock => device.unlock = allowed,
            }
            list.save(&self.allowed).map_err(failed)?;
            if allowed {
                inner.stopped.retain(|stopped, _| stopped.to_hex() != key);
            }
        }
        self.touch();
        Ok(())
    }

    // The device is asked about again the next time it connects; its session, if it is in one, ends.
    fn forget(&self, key: &str) -> Result<(), String> {
        {
            let inner = self.inner();
            let failed = |error: anyhow::Error| format!("{error:#}");
            let mut list = AllowedViewers::load(&self.allowed).map_err(failed)?;
            if list.viewers.remove(key).is_none() {
                return Err("No such device.".to_owned());
            }
            list.save(&self.allowed).map_err(failed)?;
            if let Some(session) = inner.session.as_ref().filter(|session| session.key.to_hex() == key) {
                let _ = session.end.send(End::Goodbye);
            }
        }
        self.kept.forget(key);
        self.touch();
        Ok(())
    }

    // ---------------------------------------------------------------------------------------------------------
    // Codes: made while the panel's view of them is open.
    // ---------------------------------------------------------------------------------------------------------

    fn show_codes(&self, owner: u64) {
        self.inner().sheet = Some(Sheet { owner, made: 0, last: None, problem: None });
        self.touch();
    }

    // Ends every code, as when it stops showing: none is good from now.
    fn hide_codes(&self, owner: Option<u64>) {
        {
            let mut inner = self.inner();
            if inner.sheet.as_ref().is_none_or(|sheet| owner.is_some_and(|owner| owner != sheet.owner)) {
                return;
            }
            inner.sheet = None;
            inner.shown = None;
            inner.invites.end();
        }
        self.touch();
    }

    // A connection says it shows a device's asking over everything; it stops when it closes.
    fn shows_card(&self, client: u64, shows: bool) {
        let changed = {
            let mut inner = self.inner();
            if shows { inner.cards.insert(client) } else { inner.cards.remove(&client) }
        };
        if changed {
            self.touch();
        }
    }

    // What time passing changes: a code due, or one whose minute ended.
    async fn tick(&self) {
        let (due, mut changed) = {
            let mut inner = self.inner();
            let now = Instant::now();
            let ended = inner.shown.as_ref().is_some_and(|shown| now >= shown.ends);
            if ended {
                inner.shown = None;
            }
            let hides = inner.hides_codes().is_some();
            let due = inner.sheet.as_ref().is_some_and(|sheet| {
                !hides && sheet.made < CODES_MOST && sheet.last.is_none_or(|last| now.duration_since(last) >= CODE_EVERY)
            });
            (due, ended)
        };
        if due {
            let (routes, local) = places().await;
            changed |= self.new_code(routes, local);
        }
        if changed {
            self.touch();
        }
    }

    // A new code good from now, beside the one shown before it. It carries this computer's `.local` name and its
    // one address in the tailnet; with neither, a code would say nowhere to dial, and none is made.
    fn new_code(&self, routes: Vec<TailnetRoute>, local: Option<String>) -> bool {
        let mut inner = self.inner();
        let now = Instant::now();
        (inner.routes, inner.local) = (routes, local);
        if inner.sheet.is_none() || inner.hides_codes().is_some() {
            return false;
        }
        let mut secret = [0u8; INVITE_SECRET_SIZE];
        rand::thread_rng().fill_bytes(&mut secret);
        // IPv4 first, as a viewer dials them.
        let route = [TailnetRouteKind::Ipv4, TailnetRouteKind::Ipv6]
            .iter()
            .find_map(|kind| inner.routes.iter().find(|route| route.kind == *kind))
            .cloned();
        // A local host name a code can't carry is left out, as the route still reaches this computer.
        let invite = Invite::new(self.key.0, secret, &self.name, inner.local.as_deref(), route.clone())
            .or_else(|| Invite::new(self.key.0, secret, &self.name, None, route))
            .filter(|invite| invite.address().is_some());
        let made = invite.and_then(|invite| {
            let text = invite.text();
            Some((modules(&text)?, text))
        });
        let Some(sheet) = inner.sheet.as_mut() else {
            return false;
        };
        sheet.last = Some(now);
        let Some((rows, text)) = made else {
            let problem = "This computer has no address a code could carry. Turn Tailscale on, then try again.";
            let changed = sheet.problem.as_deref() != Some(problem);
            sheet.problem = Some(problem.to_owned());
            return changed;
        };
        sheet.problem = None;
        sheet.made += 1;
        inner.invites.show(secret, now);
        inner.shown = Some(Shown { text, rows, replaced: SystemTime::now() + CODE_EVERY, ends: now + invite::LASTING });
        true
    }

    // ---------------------------------------------------------------------------------------------------------
    // What the panel shows.
    // ---------------------------------------------------------------------------------------------------------

    fn state(&self) -> Value {
        let devices = AllowedViewers::load(&self.allowed).unwrap_or_default();
        let inner = self.inner();
        let connected = inner.session.as_ref().map(|session| session.key.to_hex());
        let devices: Vec<Value> = devices
            .viewers
            .iter()
            .map(|(key, viewer)| {
                json!({
                    "key": key,
                    "name": viewer.name,
                    "kind": viewer.kind,
                    "added": viewer.added,
                    "hear": viewer.hear,
                    "unlock": viewer.unlock,
                    "connected": connected.as_deref() == Some(key),
                })
            })
            .collect();
        let mut addresses: Vec<String> = inner.routes.iter().filter_map(route_text).collect();
        addresses.extend(inner.local.clone());
        json!({
            "name": self.name,
            "port": self.port,
            "key": self.key.to_hex(),
            "addresses": addresses,
            "session": inner.session.as_ref().map(|session| json!({
                "viewer": session.viewer,
                "kind": kind_word(session.kind),
                "since": millis(session.since),
                "hears": session.hears,
                "askedSound": session.asked_sound.map(millis),
                "display": session.showing.as_ref().map(|showing| &showing.0),
                "width": session.showing.as_ref().map(|showing| showing.1),
                "height": session.showing.as_ref().map(|showing| showing.2),
            })),
            "request": inner.waiting.as_ref().map(|waiting| json!({
                "id": waiting.id,
                "viewer": waiting.viewer,
                "kind": kind_word(waiting.kind),
                "code": waiting.code,
                "until": millis(waiting.until),
                "blocked": inner.session.as_ref().map(|session| &session.viewer),
            })),
            "lapsed": inner.lapsed.as_ref().map(|lapsed| json!({
                "viewer": lapsed.viewer,
                "kind": kind_word(lapsed.kind),
                "at": millis(lapsed.at),
            })),
            "landed": inner.landed.as_ref().map(|landed| json!({
                "viewer": landed.viewer,
                "name": landed.name,
                "count": landed.count,
                "how": match landed.how {
                    How::Saved => "saved",
                    How::Pasted => "pasted",
                    How::Dropped => "dropped",
                    How::Taken => "taken",
                },
                "at": millis(landed.at),
            })),
            "pairing": inner.sheet.as_ref().map(|sheet| json!({
                "problem": sheet.problem.as_deref().or(inner.hides_codes()),
                "stopped": sheet.made >= CODES_MOST && inner.shown.is_none(),
            })),
            "code": inner.shown.as_ref().map(|shown| json!({
                "text": shown.text,
                "side": shown.rows.len(),
                "rows": shown.rows,
                "replaced": millis(shown.replaced),
            })),
            "devices": devices,
            "card": !inner.cards.is_empty(),
        })
    }

    // One line the panel or `echo-linux host` sent; what is said back.
    fn command(&self, line: &str, client: u64) -> Result<(), String> {
        let mut words = line.split_whitespace();
        let id = |word: Option<&str>| word.and_then(|word| word.parse::<u64>().ok()).ok_or("Which request?".to_owned());
        let on = |word: Option<&str>| match word {
            Some("on") => Ok(true),
            Some("off") => Ok(false),
            _ => Err("On or off?".to_owned()),
        };
        match (words.next().unwrap_or_default(), words.next()) {
            ("state", None) => {
                self.touch();
                Ok(())
            }
            ("code", Some("show")) => Ok(self.show_codes(client)),
            // Only its own: the bar has a panel on each monitor, and one closing leaves another's code alone.
            ("code", Some("hide")) => Ok(self.hide_codes(Some(client))),
            ("card", None) => Ok(self.shows_card(client, true)),
            ("allow", word) => self.answer(id(word)?, true),
            ("deny", word) => self.answer(id(word)?, false),
            ("stop", None) => self.stop(),
            ("mute", None) => self.mute(),
            ("forget", Some(key)) => self.forget(key),
            ("hear", Some(key)) => self.let_it(May::Hear, key, on(words.next())?),
            ("unlock", Some(key)) => self.let_it(May::Unlock, key, on(words.next())?),
            ("quit", None) => {
                self.quit.notify_one();
                Ok(())
            }
            _ => Err(format!("Not something Echo does: {line}")),
        }
    }

    /// Answers the panel and `echo-linux host` until the process ends: each connection is told what this computer
    /// shares now and again whenever that changes, and what it asks is done.
    pub async fn serve_panel(self: Arc<Self>) -> Result<()> {
        let path = socket_path(self.port)?;
        // What a copy of this that ended left behind: this one holds the port, so no other is listening there.
        let _ = std::fs::remove_file(&path);
        let listener = UnixListener::bind(&path).with_context(|| format!("listening on {}", path.display()))?;
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600))?;

        let (routes, local) = places().await;
        {
            let mut inner = self.inner();
            (inner.routes, inner.local) = (routes, local);
        }
        let ticking = self.clone();
        tokio::spawn(async move {
            let mut ticks = tokio::time::interval(TICK);
            loop {
                ticks.tick().await;
                ticking.tick().await;
            }
        });

        let mut clients = 0u64;
        loop {
            let stream = match listener.accept().await {
                Ok((stream, _)) => stream,
                Err(error) => {
                    // As when too many files are open. Without the panel nobody here can answer a device or stop one,
                    // so it is tried again in a moment.
                    warn!("A panel couldn't be answered: {error}");
                    tokio::time::sleep(TICK).await;
                    continue;
                }
            };
            // The folder lets nobody else in; this is asked all the same.
            if stream.peer_cred().is_ok_and(|peer| peer.uid() != unsafe { libc::getuid() }) {
                continue;
            }
            clients += 1;
            let (host, client) = (self.clone(), clients);
            tokio::spawn(async move {
                // A panel that closes while it is being told something has only left.
                if let Err(error) = host.talk(stream, client).await {
                    debug!("A panel left: {error:#}");
                }
                // Its codes were on a panel that is gone, and it shows no question any more.
                host.hide_codes(Some(client));
                host.shows_card(client, false);
            });
        }
    }

    async fn talk(&self, stream: UnixStream, client: u64) -> Result<()> {
        let (read, mut write) = stream.into_split();
        let mut lines = BufReader::new(read).lines();
        let mut changes = self.changed.subscribe();
        loop {
            let state = json!({ "state": self.state() });
            write.write_all(format!("{state}\n").as_bytes()).await?;
            loop {
                tokio::select! {
                    line = lines.next_line() => {
                        let Some(line) = line? else {
                            return Ok(());
                        };
                        // A panel asks this as it opens. Where this computer is reached is read again for it:
                        // Tailscale may have come up, or gone, since this started.
                        if line.trim() == "state" {
                            let (routes, local) = places().await;
                            let mut inner = self.inner();
                            (inner.routes, inner.local) = (routes, local);
                        }
                        let reply = match self.command(line.trim(), client) {
                            Ok(()) => json!({ "reply": { "ok": true } }),
                            Err(why) => json!({ "reply": { "ok": false, "error": why } }),
                        };
                        write.write_all(format!("{reply}\n").as_bytes()).await?;
                    }
                    changed = changes.changed() => {
                        changed?;
                        break;
                    }
                }
            }
        }
    }

    /// Takes the socket away as this computer stops sharing, so a panel sees at once that it has.
    pub fn close_panel(&self) {
        if let Ok(path) = socket_path(self.port) {
            let _ = std::fs::remove_file(path);
        }
    }
}

// The code's modules at level Q, which Echo's scanner is made for; none for text no code holds.
fn modules(text: &str) -> Option<Vec<String>> {
    let code = qrcode::QrCode::with_error_correction_level(text.as_bytes(), qrcode::EcLevel::Q).ok()?;
    let dark = |module: &qrcode::Color| if *module == qrcode::Color::Dark { '1' } else { '0' };
    Some(code.to_colors().chunks(code.width()).map(|row| row.iter().map(dark).collect()).collect())
}

fn route_text(route: &TailnetRoute) -> Option<String> {
    match (route.kind, route.bytes.as_slice()) {
        (TailnetRouteKind::Name, name) => String::from_utf8(name.to_vec()).ok(),
        (TailnetRouteKind::Ipv4, [a, b, c, d]) => Some(std::net::Ipv4Addr::new(*a, *b, *c, *d).to_string()),
        (TailnetRouteKind::Ipv6, bytes) => Some(std::net::Ipv6Addr::from(<[u8; 16]>::try_from(bytes).ok()?).to_string()),
        _ => None,
    }
}

async fn said(program: &str, arguments: &[&str]) -> Option<Value> {
    let asked = tokio::process::Command::new(program).args(arguments).kill_on_drop(true).output();
    let answer = tokio::time::timeout(PLACES_LIMIT, asked).await.ok()?.ok()?;
    serde_json::from_slice(&answer.stdout).ok()
}

/// This computer's name and addresses on its tailnet, as Tailscale says them: a viewer keeps them, and reaches this
/// computer by them from anywhere. None without Tailscale.
pub async fn tailnet_routes() -> Vec<TailnetRoute> {
    let Some(status) = said("tailscale", &["status", "--json"]).await else {
        return Vec::new();
    };
    // Tailscale keeps this computer's name and addresses while it is signed out or stopped: nothing reaches it by
    // them then.
    if status["BackendState"].as_str() != Some("Running") {
        return Vec::new();
    }
    let own = &status["Self"];
    let mut routes = Vec::new();
    let name = own["DNSName"].as_str().unwrap_or_default().trim_end_matches('.');
    let named = |byte: u8| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'.';
    if !name.is_empty() && name.len() <= 253 && name.bytes().all(named) {
        routes.push(TailnetRoute { kind: TailnetRouteKind::Name, bytes: name.as_bytes().to_vec() });
    }
    for address in own["TailscaleIPs"].as_array().into_iter().flatten().filter_map(|address| address.as_str()) {
        // Only what is in Tailscale's own ranges is a way to this computer over it.
        match address.parse::<IpAddr>() {
            Ok(IpAddr::V4(v4)) if v4.octets()[0] == 100 && v4.octets()[1] & 0xC0 == 64 => {
                routes.push(TailnetRoute { kind: TailnetRouteKind::Ipv4, bytes: v4.octets().to_vec() });
            }
            Ok(IpAddr::V6(v6)) if v6.segments()[..3] == [0xfd7a, 0x115c, 0xa1e0] => {
                routes.push(TailnetRoute { kind: TailnetRouteKind::Ipv6, bytes: v6.octets().to_vec() });
            }
            _ => {}
        }
    }
    routes
}

// The `.local` name Avahi answers to for this computer, which is not its own name when another on the network had
// that first. None when Avahi isn't running: nothing here would answer to a name then.
pub(crate) async fn local_host() -> Option<String> {
    let call = ["--system", "--json=short", "call", "org.freedesktop.Avahi", "/", "org.freedesktop.Avahi.Server", "GetHostNameFqdn"];
    let answer = said("busctl", &call).await?;
    answer["data"][0].as_str().map(str::to_owned)
}

async fn places() -> (Vec<TailnetRoute>, Option<String>) {
    tokio::join!(tailnet_routes(), local_host())
}

/// The one host a device that heard of this computer on the local network is told to dial: its tailnet name, or
/// its address there, when Tailscale runs, as that reaches it from any network and through a firewall that lets
/// the local network in no further; else the `.local` name Avahi answers to.
pub(crate) async fn host_to_dial() -> Option<String> {
    let (routes, local) = places().await;
    let reached = |route: &&TailnetRoute| matches!(route.kind, TailnetRouteKind::Name | TailnetRouteKind::Ipv4);
    routes.iter().find(reached).and_then(route_text).or(local)
}

// In a folder only this user opens. A copy on another port, as a test runs one, has its own.
fn socket_path(port: u16) -> Result<PathBuf> {
    let folder = match std::env::var("XDG_RUNTIME_DIR") {
        Ok(runtime) if !runtime.is_empty() => PathBuf::from(runtime).join("echo"),
        _ => data_dir()?,
    };
    std::fs::create_dir_all(&folder)?;
    std::fs::set_permissions(&folder, std::fs::Permissions::from_mode(0o700))?;
    let name = if port == crate::transport::ECHO_PORT { "host.sock".to_owned() } else { format!("host-{port}.sock") };
    Ok(folder.join(name))
}

// =============================================================================================================
// `echo-linux host`: the panel's questions and answers, from a terminal.
// =============================================================================================================

#[derive(clap::Subcommand)]
pub enum Ask {
    /// What this computer shares now: who is connected, who is asking, and the devices allowed
    State {
        /// As the panel reads it
        #[arg(long)]
        json: bool,
    },
    /// Show a code for a new iPhone or iPad to scan, here in the terminal, until Ctrl-C
    Code,
    /// Allow the device that is asking to connect
    Allow { id: u64 },
    /// Refuse the device that is asking to connect
    Deny { id: u64 },
    /// End the session of the device using this computer, and keep it out for about 3 minutes
    Stop,
    /// Stop what the device using this computer hears of it, until it asks again
    Mute,
    /// Forget an allowed device, by its key as `state` lists it: it is asked about again next time
    Forget { key: String },
    /// Let an allowed device, by its key as `state` lists it, hear all that this computer plays, or not
    Hear {
        key: String,
        #[arg(value_parser = ["on", "off"])]
        allowed: String,
    },
    /// Let an allowed device, by its key as `state` lists it, type this computer's password at its lock screen, or not
    Unlock {
        key: String,
        #[arg(value_parser = ["on", "off"])]
        allowed: String,
    },
    /// Share this computer from now on, at every login
    On,
    /// Stop sharing this computer
    Off,
    /// What the bar's panel runs: a line for each change in what this computer shares, and a line for each thing asked
    Watch,
}

const UNIT: &str = "echo-host.service";
// How often the bar's panel looks for a copy of this that started sharing.
const LOOK_EVERY: Duration = Duration::from_millis(500);

struct Panel {
    lines: std::io::Lines<std::io::BufReader<std::os::unix::net::UnixStream>>,
    stream: std::os::unix::net::UnixStream,
}

impl Panel {
    fn open(port: u16) -> Result<Self> {
        let path = socket_path(port)?;
        let stream = std::os::unix::net::UnixStream::connect(&path)
            .with_context(|| format!("Echo isn't sharing this computer (nothing answers at {})", path.display()))?;
        Ok(Self { lines: std::io::BufReader::new(stream.try_clone()?).lines(), stream })
    }

    fn next(&mut self) -> Result<Value> {
        let line = self.lines.next().context("Echo stopped sharing this computer")??;
        serde_json::from_str(&line).context("reading what Echo said")
    }

    fn state(&mut self) -> Result<Value> {
        loop {
            if let Some(state) = self.next()?.get_mut("state") {
                return Ok(state.take());
            }
        }
    }

    fn say(&mut self, line: &str) -> Result<()> {
        writeln!(self.stream, "{line}").context("asking Echo")
    }

    fn ask(&mut self, line: &str) -> Result<()> {
        self.say(line)?;
        loop {
            let said = self.next()?;
            let Some(reply) = said.get("reply") else {
                continue;
            };
            if reply["ok"] == true {
                return Ok(());
            }
            bail!("{}", reply["error"].as_str().unwrap_or("Echo refused"));
        }
    }
}

/// What this computer shares, told to a window that shows it beside something else: each time it changes, and none
/// while nothing shares it. It ends once `tell` says nobody listens.
pub fn follow(port: u16, mut tell: impl FnMut(Option<Value>) -> bool) {
    let mut said_off = false;
    loop {
        if let Ok(mut panel) = Panel::open(port) {
            said_off = false;
            while let Ok(state) = panel.state() {
                if !tell(Some(state)) {
                    return;
                }
            }
        }
        if !said_off {
            if !tell(None) {
                return;
            }
            said_off = true;
        }
        std::thread::sleep(LOOK_EVERY);
    }
}

fn systemctl(arguments: &[&str]) -> Result<()> {
    // What it prints goes with what went wrong: the bar's panel reads this one's own lines.
    let status = std::process::Command::new("systemctl")
        .arg("--user")
        .args(arguments)
        .stdout(std::io::stderr())
        .status()
        .context("running systemctl")?;
    if !status.success() {
        bail!("systemctl --user {} failed", arguments.join(" "));
    }
    Ok(())
}

pub fn ask(ask: Ask, port: Option<u16>) -> Result<()> {
    let port = port.unwrap_or(crate::transport::ECHO_PORT);
    match ask {
        Ask::State { json } => {
            let state = Panel::open(port)?.state()?;
            if json { println!("{state}") } else { print_state(&state) }
        }
        Ask::Code => show_code(Panel::open(port)?)?,
        Ask::Allow { id } => Panel::open(port)?.ask(&format!("allow {id}"))?,
        Ask::Deny { id } => Panel::open(port)?.ask(&format!("deny {id}"))?,
        Ask::Stop => Panel::open(port)?.ask("stop")?,
        Ask::Mute => Panel::open(port)?.ask("mute")?,
        Ask::Forget { key } => Panel::open(port)?.ask(&format!("forget {key}"))?,
        Ask::Hear { key, allowed } => Panel::open(port)?.ask(&format!("hear {key} {allowed}"))?,
        Ask::Unlock { key, allowed } => Panel::open(port)?.ask(&format!("unlock {key} {allowed}"))?,
        Ask::On => turn_on(port)?,
        Ask::Off => turn_off(port)?,
        Ask::Watch => watch(port)?,
    }
    Ok(())
}

fn turn_on(port: u16) -> Result<()> {
    // The service is the copy on Echo's own port; one on another port was run by hand.
    if port != crate::transport::ECHO_PORT {
        bail!("only the copy on Echo's own port starts at login");
    }
    // The file NVIDIA's driver makes. Without it nothing here can encode the screen, and a device let in sees nothing.
    if !std::path::Path::new("/proc/driver/nvidia/version").exists() {
        bail!("This computer has no NVIDIA GPU with NVIDIA's driver.");
    }
    systemctl(&["enable", "--now", UNIT])
}

fn turn_off(port: u16) -> Result<()> {
    // The service first, so it isn't started again; then a copy run by hand, which no service stops.
    if port == crate::transport::ECHO_PORT
        && let Err(error) = systemctl(&["disable", "--now", UNIT])
    {
        warn!("{error:#}");
    }
    if let Ok(mut panel) = Panel::open(port) {
        panel.ask("quit")?;
    }
    Ok(())
}

enum Heard {
    // A line the bar's panel wrote, or none as it closed.
    Asked(Option<String>),
    // A line Echo said on the connection numbered so, or none as it closed.
    Said(u64, Option<String>),
}

// For as long as the bar's panel is loaded. Each line Echo says is passed on as it is, and `{"state":null}` says
// that this computer isn't shared. Each line read is asked of Echo, but `on` and `off`, done here: while it is
// off nothing is listening to be asked. It ends when its input does, as when the shell stops, and a code it asked
// for ends with it.
fn watch(port: u16) -> Result<()> {
    let path = socket_path(port)?;
    let (tell, heard) = std::sync::mpsc::channel();
    let asked = tell.clone();
    std::thread::spawn(move || {
        for line in std::io::stdin().lines().map_while(Result::ok) {
            if asked.send(Heard::Asked(Some(line))).is_err() {
                return;
            }
        }
        let _ = asked.send(Heard::Asked(None));
    });

    let mut out = std::io::stdout().lock();
    let mut say = move |line: &str| writeln!(out, "{line}").and_then(|()| out.flush()).context("telling the panel");
    let reply = |done: Result<()>| match done {
        Ok(()) => json!({ "reply": { "ok": true } }).to_string(),
        Err(error) => json!({ "reply": { "ok": false, "error": format!("{error:#}") } }).to_string(),
    };
    let mut link: Option<(u64, std::os::unix::net::UnixStream)> = None;
    let mut links = 0u64;
    let mut said_off = false;
    loop {
        if link.is_none() {
            match std::os::unix::net::UnixStream::connect(&path) {
                Ok(stream) => {
                    links += 1;
                    let (id, lines, tell) = (links, std::io::BufReader::new(stream.try_clone()?).lines(), tell.clone());
                    std::thread::spawn(move || {
                        for line in lines.map_while(Result::ok) {
                            if tell.send(Heard::Said(id, Some(line))).is_err() {
                                return;
                            }
                        }
                        let _ = tell.send(Heard::Said(id, None));
                    });
                    link = Some((id, stream));
                    said_off = false;
                }
                Err(_) if !said_off => {
                    say(r#"{"state":null}"#)?;
                    said_off = true;
                }
                Err(_) => {}
            }
        }
        match heard.recv_timeout(LOOK_EVERY) {
            Err(std::sync::mpsc::RecvTimeoutError::Timeout) => {}
            Err(std::sync::mpsc::RecvTimeoutError::Disconnected) | Ok(Heard::Asked(None)) => return Ok(()),
            Ok(Heard::Asked(Some(line))) => match (line.trim(), link.as_mut()) {
                ("", _) => {}
                ("on", _) => say(&reply(turn_on(port)))?,
                ("off", _) => say(&reply(turn_off(port)))?,
                // One that can't be written is on a connection that closed, which is heard of next.
                (line, Some((_, stream))) => drop(writeln!(stream, "{line}")),
                (_, None) => say(&reply(Err(anyhow::anyhow!("Echo isn't sharing this computer."))))?,
            },
            Ok(Heard::Said(id, said)) if link.as_ref().is_some_and(|(open, _)| *open == id) => match said {
                Some(line) => say(&line)?,
                None => link = None,
            },
            // From a connection that was replaced.
            Ok(Heard::Said(..)) => {}
        }
    }
}

fn print_state(state: &Value) {
    let text = |value: &Value| value.as_str().unwrap_or_default().to_owned();
    println!("Sharing this computer as \"{}\" on UDP port {}.", text(&state["name"]), state["port"]);
    let addresses: Vec<String> = state["addresses"].as_array().into_iter().flatten().map(text).collect();
    if !addresses.is_empty() {
        println!("Reached at {}.", addresses.join(", "));
    }
    match &state["session"] {
        Value::Null => println!("No device is connected."),
        session => {
            let hears = if session["hears"] == true { ", and hears this computer" } else { "" };
            println!("\"{}\" is connected ({}){hears}.", text(&session["viewer"]), text(&session["kind"]));
        }
    }
    if let Some(request) = state["request"].as_object() {
        let how = match request["code"].as_str() {
            Some(code) => format!("shows the code {} {}", &code[..3], &code[3..]),
            None => "scanned this computer's code".to_owned(),
        };
        println!("\"{}\" wants to connect and {how}: echo-linux host allow {} (or deny).", text(&request["viewer"]), request["id"]);
    }
    let devices = state["devices"].as_array().map(Vec::as_slice).unwrap_or_default();
    println!("{}", if devices.is_empty() { "No device is allowed yet." } else { "Allowed devices:" });
    for device in devices {
        let may = match (device["hear"] == true, device["unlock"] == true) {
            (true, true) => " (may hear and unlock this computer)",
            (true, false) => " (may hear this computer)",
            (false, true) => " (may unlock this computer)",
            (false, false) => "",
        };
        println!("  {}  {}{may}", text(&device["key"]), text(&device["name"]));
    }
}

// The code as text a camera reads: two modules a line, dark on light whatever the terminal's colors, with the
// quiet zone a scanner looks for around it.
fn draw(rows: &[String]) -> String {
    const QUIET: usize = 4;
    let side = rows.len() + QUIET * 2;
    let dark = |x: usize, y: usize| {
        let inside = (QUIET..side - QUIET).contains(&x) && (QUIET..side - QUIET).contains(&y);
        inside && rows[y - QUIET].as_bytes()[x - QUIET] == b'1'
    };
    let mut drawn = String::new();
    for y in (0..side).step_by(2) {
        drawn.push_str("\x1b[47;30m");
        for x in 0..side {
            drawn.push(match (dark(x, y), y + 1 < side && dark(x, y + 1)) {
                (true, true) => '█',
                (true, false) => '▀',
                (false, true) => '▄',
                (false, false) => ' ',
            });
        }
        drawn.push_str("\x1b[0m\n");
    }
    drawn
}

fn show_code(mut panel: Panel) -> Result<()> {
    panel.say("code show")?;
    let mut shown = String::new();
    let mut asked = 0;
    loop {
        let state = panel.state()?;
        let text = state["code"]["text"].as_str().unwrap_or_default();
        let request = state["request"].as_object();
        if let Some(request) = request.filter(|request| request["id"].as_u64() != Some(asked)) {
            asked = request["id"].as_u64().unwrap_or_default();
            let viewer = request["viewer"].as_str().unwrap_or_default();
            println!("\n\"{viewer}\" scanned the code. Allow it in Echo's panel, or: echo-linux host allow {asked}");
        } else if !text.is_empty() && text != shown {
            let rows: Vec<String> = state["code"]["rows"].as_array().into_iter().flatten().filter_map(|row| row.as_str().map(str::to_owned)).collect();
            println!("\nScan with Echo on your iPhone or iPad. A new code shows every 30 seconds.\n\n{}", draw(&rows));
        } else if text.is_empty() && request.is_none() && let Some(problem) = state["pairing"]["problem"].as_str() {
            println!("\n{problem}");
        } else if state["pairing"]["stopped"] == true {
            println!("\nNo more codes: run this again for a new one.");
            return Ok(());
        }
        shown = text.to_owned();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // A host whose list is its own, taken away with it.
    struct Alone(Arc<Host>);

    impl std::ops::Deref for Alone {
        type Target = Arc<Host>;
        fn deref(&self) -> &Arc<Host> {
            &self.0
        }
    }

    impl Drop for Alone {
        fn drop(&mut self) {
            let _ = std::fs::remove_file(&self.0.allowed);
        }
    }

    fn host() -> Alone {
        static MADE: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
        let number = MADE.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
        let list = std::env::temp_dir().join(format!("echo-allowed-{}-{number}.json", std::process::id()));
        Alone(Host::new("Studio".to_owned(), KeyHash([1; 32]), 7, list))
    }

    // A device the person here allowed, connected.
    fn connect(host: &Host, key: KeyHash, name: &str, kind: ViewerKind) -> (u64, watch::Receiver<End>) {
        host.allow(key, name, kind).unwrap();
        let seated = host.connected(key, name, kind).unwrap();
        (seated.session, seated.ended)
    }

    fn route() -> Vec<TailnetRoute> {
        vec![
            TailnetRoute { kind: TailnetRouteKind::Name, bytes: b"studio.tail.ts.net".to_vec() },
            TailnetRoute { kind: TailnetRouteKind::Ipv6, bytes: vec![0xfd, 0x7a, 0x11, 0x5c, 0xa1, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1] },
            TailnetRoute { kind: TailnetRouteKind::Ipv4, bytes: vec![100, 101, 102, 103] },
        ]
    }

    fn shown(host: &Host) -> Option<Invite> {
        host.inner().shown.as_ref().map(|shown| Invite::from_text(&shown.text).unwrap())
    }

    #[test]
    fn a_device_may_hear_or_unlock_only_once_the_person_here_says_so_and_a_no_reaches_its_session() {
        for (what, other) in [("hear", "unlock"), ("unlock", "hear")] {
            let host = host();
            let phone = KeyHash([3; 32]);
            let key = phone.to_hex();
            let may = |what: &str| host.state()["devices"][0][what] == true;
            host.allow(phone, "Phone", ViewerKind::IPhone).unwrap();
            assert!(!may(what));
            host.command(&format!("{what} {key} on"), 1).unwrap();
            assert!(may(what) && !may(other));

            // What a connected device does here can't be told from what the person does.
            let seated = host.connected(phone, "Red Phone", ViewerKind::IPhone).unwrap();
            let told = if what == "hear" { &seated.may_hear } else { &seated.may_unlock };
            assert!(*told.borrow() && *seated.may_hear.borrow() != *seated.may_unlock.borrow());
            assert!(host.command(&format!("{what} {key} on"), 1).unwrap_err().contains("Red Phone"));
            host.command(&format!("{what} {key} off"), 1).unwrap();
            assert!(!*told.borrow() && !may(what));

            // Nor what it clicked as it left.
            host.stop().unwrap();
            host.left(seated.session);
            assert!(host.command(&format!("{what} {key} on"), 1).unwrap_err().contains("a moment ago"));
            host.inner().left.as_mut().unwrap().1 -= LAST_CLICKS;

            // It was stopped to turn this on, and may come back at once.
            assert!(host.inner().keeps_out(phone, Instant::now()));
            host.command(&format!("{what} {key} on"), 1).unwrap();
            assert!(!host.inner().keeps_out(phone, Instant::now()));

            // One allowed again starts without it.
            host.allow(phone, "Red Phone", ViewerKind::IPhone).unwrap();
            assert!(!may(what));
        }
    }

    #[test]
    fn a_device_that_hears_this_computer_is_said_to_and_can_be_stopped() {
        let host = host();
        let phone = KeyHash([3; 32]);
        host.allow(phone, "Phone", ViewerKind::IPhone).unwrap();
        let mut seated = host.connected(phone, "Phone", ViewerKind::IPhone).unwrap();
        assert!(host.command("mute", 1).is_err() && host.state()["session"]["hears"] == false);
        host.hears(seated.session, true);
        assert!(host.state()["session"]["hears"] == true);
        host.command("mute", 1).unwrap();
        assert!(matches!(seated.sound_asked.try_recv(), Ok(sound::Ask::Stop)));
    }

    #[test]
    fn a_device_that_asks_to_hear_this_computer_and_may_not_is_said_to_once_a_session() {
        let host = host();
        let phone = KeyHash([3; 32]);
        let asked = || host.state()["session"]["askedSound"].as_u64();
        host.allow(phone, "Phone", ViewerKind::IPhone).unwrap();
        let seated = host.connected(phone, "Phone", ViewerKind::IPhone).unwrap();
        assert!(asked().is_none());
        host.asked_sound(seated.session);
        assert!(asked().is_some());
        host.inner().session.as_mut().unwrap().asked_sound = Some(UNIX_EPOCH);
        host.asked_sound(seated.session);
        assert_eq!(asked(), Some(0), "the first time stands");
        host.connected(phone, "Phone", ViewerKind::IPhone).unwrap();
        assert!(asked().is_none());
    }

    #[test]
    fn a_code_carries_the_local_name_and_the_tailnet_address() {
        let host = host();
        assert!(!host.new_code(route(), Some("studio.local".to_owned())), "no code is made with no view open");
        host.show_codes(1);
        assert!(host.new_code(route(), Some("studio.local".to_owned())));
        let invite = shown(&host).unwrap();
        assert_eq!((invite.key, invite.name.as_str(), invite.host.as_deref()), ([1; 32], "Studio", Some("studio.local")));
        assert_eq!(invite.route, Some(TailnetRoute { kind: TailnetRouteKind::Ipv4, bytes: vec![100, 101, 102, 103] }));

        // A name no code carries is left out, and the address still reaches this computer.
        assert!(host.new_code(route(), Some("studio.lan".to_owned())));
        let invite = shown(&host).unwrap();
        assert_eq!((invite.host.as_deref(), invite.address().as_deref()), (None, Some("100.101.102.103")));
    }

    #[test]
    fn a_code_that_says_nowhere_to_dial_is_not_made() {
        let host = host();
        host.show_codes(1);
        assert!(host.new_code(Vec::new(), None));
        assert!(shown(&host).is_none());
        assert!(host.state()["pairing"]["problem"].as_str().is_some_and(|problem| problem.contains("Tailscale")));
        assert!(host.new_code(Vec::new(), Some("studio.local".to_owned())));
        assert_eq!(shown(&host).unwrap().address().as_deref(), Some("studio.local"));
    }

    #[test]
    fn the_code_drawn_is_the_code_made() {
        let host = host();
        host.show_codes(1);
        host.new_code(route(), Some("studio.local".to_owned()));
        let state = host.state();
        let side = state["code"]["side"].as_u64().unwrap() as usize;
        let rows = state["code"]["rows"].as_array().unwrap();
        // A version is 17 modules and four more a step; every row is as long as the code is tall.
        assert!(side >= 21 && (side - 17) % 4 == 0 && rows.len() == side);
        assert!(rows.iter().all(|row| row.as_str().unwrap().len() == side));
        // The finder in each corner but the last starts with seven dark modules.
        assert!(rows[0].as_str().unwrap().starts_with("1111111") && rows[0].as_str().unwrap().ends_with("1111111"));
        assert!(rows[side - 1].as_str().unwrap().starts_with("1111111"));
    }

    #[test]
    fn a_scanned_code_is_good_once_and_ends_the_one_before_it() {
        let host = host();
        let viewer = KeyHash([2; 32]);
        host.show_codes(1);
        host.new_code(route(), None);
        let first = shown(&host).unwrap();
        host.new_code(route(), None);
        let second = shown(&host).unwrap();
        let proof = |invite: &Invite| invite::proof(&invite.secret, host.key, viewer);
        assert_eq!(host.check(&proof(&first), viewer), None);
        assert_eq!(host.spend(&proof(&second), viewer), None);
        assert!(shown(&host).is_none(), "a code used stops showing");
        let other = KeyHash([3; 32]);
        assert_eq!(host.spend(&invite::proof(&second.secret, host.key, other), other), Some(InviteSpent::Used));
        assert_eq!(host.check(&proof(&first), viewer), Some(InviteSpent::RanOut));
    }

    #[test]
    fn proofs_for_no_code_are_tries() {
        let host = host();
        let viewer = KeyHash([2; 32]);
        host.show_codes(1);
        host.new_code(route(), None);
        let good = invite::proof(&shown(&host).unwrap().secret, host.key, viewer);
        for _ in 0..TRIES_PER_MINUTE {
            assert_eq!(host.check(&[9; 32], viewer), Some(InviteSpent::RanOut));
        }
        // Not looked at once the tries are spent, and no exchange begins: a good proof gets a plain no too.
        assert_eq!(host.check(&[9; 32], viewer), None);
        assert_eq!(host.check(&good, viewer), None);
        assert!(!host.begin());
    }

    #[test]
    fn closing_the_view_ends_its_codes() {
        let host = host();
        let viewer = KeyHash([2; 32]);
        host.show_codes(1);
        host.new_code(route(), None);
        let proof = invite::proof(&shown(&host).unwrap().secret, host.key, viewer);
        // Another panel closing isn't this one closing.
        host.hide_codes(Some(2));
        assert_eq!(host.check(&proof, viewer), None);
        host.hide_codes(Some(1));
        assert_eq!(host.check(&proof, viewer), Some(InviteSpent::RanOut));
        assert!(host.state()["code"].is_null() && host.state()["pairing"].is_null());
    }

    #[test]
    fn a_device_connecting_ends_every_code_and_none_is_made_while_it_stays() {
        let host = host();
        let viewer = KeyHash([2; 32]);
        host.show_codes(1);
        host.new_code(route(), None);
        let proof = invite::proof(&shown(&host).unwrap().secret, host.key, viewer);
        let (id, _ended) = connect(&host, KeyHash([3; 32]), "Phone", ViewerKind::IPhone);
        assert!(shown(&host).is_none());
        assert_eq!(host.check(&proof, viewer), Some(InviteSpent::RanOut));
        assert!(!host.new_code(route(), None));
        assert!(host.state()["pairing"]["problem"].as_str().is_some_and(|problem| problem.contains("connected")));
        host.left(id);
        assert!(host.new_code(route(), None));
    }

    #[tokio::test]
    async fn a_yes_is_not_taken_while_a_device_is_connected() {
        let host = host();
        let (session, mut ended) = connect(&host, KeyHash([3; 32]), "Phone", ViewerKind::IPhone);
        let asking = host.clone();
        let asked = tokio::spawn(async move {
            asking.ask("Tablet", ViewerKind::IPad, Some("123456"), std::future::pending()).await
        });
        while host.state()["request"].is_null() {
            tokio::task::yield_now().await;
        }
        let state = host.state();
        let id = state["request"]["id"].as_u64().unwrap();
        assert_eq!((state["request"]["code"].as_str(), state["request"]["blocked"].as_str()), (Some("123456"), Some("Phone")));
        assert!(host.answer(id, true).is_err());
        assert!(host.answer(id + 1, false).is_err());

        // The person stops the session, and then their yes counts.
        host.stop().unwrap();
        ended.changed().await.unwrap();
        assert!(*ended.borrow() == End::Goodbye);
        host.left(session);
        assert!(host.state()["request"]["blocked"].is_null());
        assert!(host.answer(id, true).unwrap_err().contains("a moment ago"), "what it clicked as it left");
        host.inner().left.as_mut().unwrap().1 -= LAST_CLICKS;
        host.answer(id, true).unwrap();
        assert!(asked.await.unwrap());
        assert!(host.state()["request"].is_null());
    }

    #[tokio::test]
    async fn a_device_that_leaves_is_no_longer_asked_about() {
        let host = host();
        let (leave, left) = oneshot::channel::<()>();
        let asking = host.clone();
        let asked = tokio::spawn(async move {
            let left = async move {
                let _ = left.await;
                quinn::ConnectionError::LocallyClosed
            };
            asking.ask("Tablet", ViewerKind::IPad, None, left).await
        });
        while host.state()["request"].is_null() {
            tokio::task::yield_now().await;
        }
        assert!(host.state()["request"]["code"].is_null());
        leave.send(()).unwrap();
        assert!(!asked.await.unwrap());
        assert!(host.state()["request"].is_null());
    }

    #[test]
    fn one_exchange_at_a_time_and_a_few_a_minute() {
        let host = host();
        assert!(host.begin());
        assert!(!host.begin(), "another is under way");
        host.end_exchange();
        assert!(host.begin());
        host.end_exchange();
        assert!(host.begin());
        host.end_exchange();
        assert!(!host.begin(), "the minute's tries are spent");
    }

    #[test]
    fn the_same_viewer_coming_back_takes_its_own_place_quietly() {
        let host = host();
        let (_, first) = connect(&host, KeyHash([3; 32]), "Phone", ViewerKind::IPhone);
        let (_, second) = connect(&host, KeyHash([3; 32]), "Phone", ViewerKind::IPhone);
        assert!(*first.borrow() == End::HandOver);
        let (third, _ended) = connect(&host, KeyHash([4; 32]), "Tablet", ViewerKind::IPad);
        assert!(*second.borrow() == End::Goodbye);
        assert_eq!(host.state()["session"]["viewer"].as_str(), Some("Tablet"));
        host.showing(third, "DP-2", 1179, 2556);
        assert_eq!(host.state()["session"]["display"].as_str(), Some("DP-2"));
    }

    #[test]
    fn a_device_renamed_is_listed_by_its_new_name() {
        let host = host();
        let phone = KeyHash([3; 32]);
        connect(&host, phone, "Phone", ViewerKind::IPhone);
        host.connected(phone, "Red Phone", ViewerKind::IPhone).unwrap();
        assert_eq!(host.state()["devices"][0]["name"].as_str(), Some("Red Phone"));
    }

    #[test]
    fn a_device_forgotten_as_it_is_let_in_gets_no_session() {
        let host = host();
        let phone = KeyHash([3; 32]);
        host.allow(phone, "Phone", ViewerKind::IPhone).unwrap();
        assert!(host.allows(phone));
        host.forget(&phone.to_hex()).unwrap();
        assert!(host.connected(phone, "Phone", ViewerKind::IPhone).is_none());
    }

    #[test]
    fn a_device_stopped_is_kept_out_until_its_tries_are_over() {
        let host = host();
        let phone = KeyHash([3; 32]);
        let (session, _ended) = connect(&host, phone, "Phone", ViewerKind::IPhone);
        let before = Instant::now();
        host.stop().unwrap();
        host.left(session);
        assert!(host.connected(phone, "Phone", ViewerKind::IPhone).is_none());
        assert!(!host.inner().keeps_out(KeyHash([4; 32]), before), "another device isn't");
        assert!(host.inner().keeps_out(phone, before + STOP_HOLDS - Duration::from_millis(1)));
        assert!(!host.inner().keeps_out(phone, Instant::now() + STOP_HOLDS));
    }

    #[test]
    fn a_device_allowed_again_is_kept_out_no_more() {
        let host = host();
        let phone = KeyHash([3; 32]);
        connect(&host, phone, "Phone", ViewerKind::IPhone);
        host.stop().unwrap();
        connect(&host, phone, "Phone", ViewerKind::IPhone);
    }

    #[test]
    fn the_code_drawn_for_a_terminal_has_its_quiet_zone() {
        let drawn = draw(&["101".to_owned(), "010".to_owned(), "111".to_owned()]);
        let lines: Vec<&str> = drawn.lines().collect();
        // Eleven modules a side, two to a line.
        assert_eq!(lines.len(), 6);
        assert!(lines.iter().all(|line| line.chars().filter(|c| " █▀▄".contains(*c)).count() == 11));
        assert!(lines[2].contains("▀▄▀") && lines[3].contains("▀▀▀"));
    }
}
