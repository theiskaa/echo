//! The window round another computer's picture, drawn as a Mac's Echo draws it: a band of controls over a dark
//! card, the picture on the card with a ring round it while it is controlled, notes over the picture, and a
//! message in the card where there is no picture to show. The list of computers comes over all of it from the
//! side, and picking another computer there asks first whether the open one is to be left.
//!
//! The window tells this what is so ([`Facts`]) and where the pointer and the keys go. This lays everything out,
//! says what a press asks for ([`Action`]), and paints what changed onto the renderer's layers.

mod files;
pub use files::Files;
mod header;
mod message;
mod motion;
mod notes;
mod side;
mod tone;

pub use side::{Guest, Machine, Side, SideRow};

use crate::paint::{Fonts, Glyph, Ink, Painter, Type, Weight};
use crate::render::{LayerSlot, Renderer, Room, Shape, ShapeSlot};
use crate::sound::Standing;
use crate::wire::{Password, TYPED_TEXT_MAX_BYTES};
use message::Kind;
use motion::{Curve, Fade, Passing, Spring, Wake};
use notes::{Pick, Row};
use std::collections::hash_map::DefaultHasher;
use std::fmt::{self, Write as _};
use std::hash::Hasher;
use std::time::{Duration, Instant};
use tone::Tone;

/// The band over the card, and the line its controls are centred on.
const BAND: f32 = 52.0;
const CENTRE: f32 = 26.0;
/// From the window's edge to the card, and how round the card's corners are.
const CARD_INSET: f32 = 8.0;
const CARD_RADIUS: f32 = 8.0;
/// From the card's edge to the picture, and how round the picture's corners are.
const STAGE_INSET: f32 = 10.0;
const SCREEN_RADIUS: f32 = 6.0;
/// How high a control on the band is, and from one to the next.
const CONTROL: f32 = 32.0;
const CONTROL_GAP: f32 = 8.0;

const HEADLINE: Type = Type::new(13.0, Weight::Semibold);
const CALLOUT: Type = Type::new(12.0, Weight::Medium);
const SMALL: Type = Type::new(12.0, Weight::Regular);
const BODY: Type = Type::new(13.0, Weight::Regular);
const STATE_TITLE: Type = Type::new(17.0, Weight::Semibold);
const STATS: Type = Type::new(11.0, Weight::Medium).tabular();
const KEYCAP: Type = Type::new(11.0, Weight::Regular).tracked(0.6);
const HELP: Type = Type::new(11.5, Weight::Regular);
const HELP_STRONG: Type = Type::new(11.5, Weight::Semibold);
const MENU: Type = Type::new(13.0, Weight::Regular);
const CAPTION: Type = Type::new(11.0, Weight::Regular);

const GROUND: Ink = Ink::rgb(0x18181a);
const CARD: Ink = Ink::rgb(0x18191d);
const CARD_STROKE: Ink = Ink::white(0.07);
const INK_ON_STAGE: Ink = Ink::rgb(0xf5f5f7);
const SECONDARY_ON_STAGE: Ink = Ink {
    a: 0.55,
    ..INK_ON_STAGE
};
const PRIMARY: Ink = Ink::white(0.85);
const SECONDARY: Ink = Ink::white(0.55);
const TERTIARY: Ink = Ink::white(0.25);
const GLASS: Ink = Ink::white(0.10);
const SEGMENT: Ink = Ink::white(0.17);
const FILL: Ink = Ink::white(0.09);
const FILL_PRESSED: Ink = Ink::white(0.13);
const OVERLAY: Ink = Ink {
    a: 0.82,
    ..Ink::rgb(0x161618)
};
const OVERLAY_TEXT: Ink = Ink::rgb(0xf5f5f7);
const LIVE: Ink = Ink::rgb(0x30d158);
const WAITING: Ink = Ink::rgb(0xff9230);
const ACCENT: Ink = Ink::rgb(0x007aff);
const BADGE_GREY: Ink = Ink::rgb(0x6c6c70);
const DESTRUCTIVE: Ink = Ink::rgb(0xff4245);
const DARK_INK: Ink = Ink::rgb(0x161618);

const DISCONNECT: &str = "Disconnect";
const CANCEL: &str = "Cancel";

/// How the hint of taking control comes, stays and goes, and how far it rises as it comes.
const HINT: (f32, f32, f32) = (0.5, 2.86, 0.84);
const HINT_RISE: f32 = 8.0;
/// The same for the note that control was taken, and how long a passing note stays.
const CONTROL_NOTE: (f32, f32, f32) = (0.15, 2.4, 0.3);
const NOTE_HOLD: Duration = Duration::from_millis(2400);
/// The files card stands beside a note over the picture from this width on, and over it in less.
const FILES_BESIDE: f32 = 1000.0;
const FILES_RAISE: f32 = 44.0;
const FILES_INSET: f32 = 12.0;
/// After this long with no picture, the window says that it hasn't come.
const PICTURE_LATE: Duration = Duration::from_secs(5);
/// From one step of a wheel to the next, and from the caret's showing to its hiding, in thousandths of a second.
const SPIN_STEP: u64 = 90;
const CARET_BLINK: u64 = 500;
/// How long Control's arrow swells where a click asked for it.
const PULSE: f32 = 0.45;
/// A field shaken after a wrong password: how long each swing takes, and where each ends.
const SWING: f32 = 0.08;
const SWINGS: [f32; 7] = [0.0, 10.0, -6.0, 3.6, -2.16, 1.3, 0.0];
/// How near the top of a screen the pointer brings the band down, and how far under it the band stays.
const BAR_EDGE: f32 = 2.0;
const BAR_STAY: f32 = 8.0;
/// From a menu to the window's edge at the nearest, and where under the band it opens.
const MENU_EDGE: f32 = 8.0;
const MENU_TOP: f32 = 46.0;

/// The speaker's button and how far it stands from the corner of the picture's room.
const SPEAKER: f32 = 32.0;
const SPEAKER_INSET: f32 = 8.0;
/// How many steps of the wheel its glyph takes to fade and come back while sound is on its way.
const SPEAKER_PULSE: u64 = 12;

const LAYERS: usize = 12;

/// A rectangle, in points.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
struct R {
    x: f32,
    y: f32,
    w: f32,
    h: f32,
}

impl R {
    const fn new(x: f32, y: f32, w: f32, h: f32) -> Self {
        Self { x, y, w, h }
    }

    fn contains(&self, x: f32, y: f32) -> bool {
        x >= self.x && x < self.x + self.w && y >= self.y && y < self.y + self.h
    }

    fn right(&self) -> f32 {
        self.x + self.w
    }

    fn bottom(&self) -> f32 {
        self.y + self.h
    }

    fn cx(&self) -> f32 {
        self.x + self.w / 2.0
    }

    fn cy(&self) -> f32 {
        self.y + self.h / 2.0
    }
}

/// What of the window a point is on.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
enum Hit {
    Sidebar,
    Watch,
    Control,
    Fit,
    Actual,
    Stats,
    FullScreen,
    Display,
    More,
    Leave,
    /// Plays the other computer's sound, or stops it.
    Speaker,
    /// A row of the open menu.
    Row(usize),
    /// The disc that sends a password.
    Send,
    Field,
    Retry,
    /// In the list of computers: the switch that shares this one, the button that stops the device using it,
    /// a paired computer, the row that pairs, a computer that isn't paired, and the gear.
    Share,
    StopGuest,
    /// On the files card, the last two of the copy with this number.
    CancelFiles,
    Bring(u32),
    CancelBring(u32),
    Mac(usize),
    PairRow,
    Near(usize),
    Gear,
    /// The answers to whether the open computer is left.
    Stay,
    Go,
}

/// What a press or a key asks the window to do. It can carry a password, so it is never printed.
#[derive(Clone, PartialEq)]
pub enum Action {
    Watch,
    Control,
    Fit,
    Actual,
    ToggleStats,
    ToggleFullScreen,
    /// Whether the other computer is to be heard.
    Sound(bool),
    Disconnect,
    ShowDisplay(u32),
    /// The band was pressed where it is empty: the window moves with the pointer.
    DragWindow,
    Unlock(Password),
    RetryPicture,
    /// The list of computers came out: they are looked for again.
    LookForComputers,
    /// The open computer is left for another: what the other is picked by.
    Switch(String),
    /// The open computer is left so that another can be paired.
    LeaveToPair,
    Settings,
    /// Whether this computer is to be shared.
    Share(bool),
    /// The device that uses this computer is stopped.
    StopGuest,
    /// The files on their way there go no further.
    CancelFiles,
    /// What was copied there and is offered under this number comes here, or doesn't.
    Bring(u32),
    CancelBring(u32),
}

/// How the last password typed here fared.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum UnlockTry {
    #[default]
    Idle,
    Sending,
    /// The other computer is still locked.
    Missed,
    /// It has a character that can't be typed there.
    CantType,
}

/// What is so in a visit, as far as the window shows it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Facts {
    /// The other computer, and this one.
    pub name: String,
    pub here: String,
    pub has_picture: bool,
    /// Whether this computer's keys and clicks are meant for the other.
    pub controlling: bool,
    pub locked: bool,
    /// Whether the other computer takes its password from here.
    pub may_unlock: bool,
    pub lid_closed: bool,
    pub screen_recording_off: bool,
    pub picture_failed: bool,
    /// This computer can't show the picture that comes: it doesn't decode, or is larger than the graphics take.
    pub cant_decode: bool,
    /// The other computer hasn't answered for a moment: nothing typed or clicked goes there until it does.
    pub silent: bool,
    /// Where the wish to hear the other computer stands.
    pub sound: Standing,
    pub watch_only: bool,
    pub accessibility_off: bool,
    /// The other computer's displays, and the one shown.
    pub displays: Vec<(u32, String)>,
    pub display: Option<u32>,
    /// The picture pixel for pixel, not fitted.
    pub actual_size: bool,
    pub stats_shown: bool,
    pub full_screen: bool,
    /// Whether the window has the keys, without which nobody is reading it.
    pub focused: bool,
    /// The numbers of the visit: what each is, and how much.
    pub stats: Vec<(String, String)>,
    /// The keys that take control and give it back, as they are named on a key.
    pub keys: String,
    pub unlock: UnlockTry,
    /// What the list of computers shows.
    pub side: Side,
}

/// A menu that is open.
struct Menu {
    /// The button it opened from.
    anchor: Hit,
    rows: Vec<Row>,
    lay: notes::MenuLay,
    x: f32,
    y: f32,
}

impl Menu {
    /// The row at a point that does something.
    fn row_at(&self, x: f32, y: f32) -> Option<usize> {
        if x < self.x || x >= self.x + self.lay.w {
            return None;
        }
        let y = y - self.y;
        self.rows
            .iter()
            .zip(&self.lay.spans)
            .position(|(row, (top, high))| matches!(row, Row::Item { .. }) && y >= *top && y < top + high)
    }
}

/// What a layer was painted from, as a number: a layer is painted again only when this changes.
struct Key(DefaultHasher);

impl fmt::Write for Key {
    fn write_str(&mut self, text: &str) -> fmt::Result {
        self.0.write(text.as_bytes());
        Ok(())
    }
}

fn key(of: &impl fmt::Debug) -> u64 {
    let mut key = Key(DefaultHasher::new());
    let _ = write!(key, "{of:?}");
    key.0.finish()
}

fn since(start: Instant, now: Instant) -> f32 {
    now.saturating_duration_since(start).as_secs_f32()
}

/// How many steps of so many thousandths of a second have gone since a start.
fn steps(start: Instant, every: u64, now: Instant) -> u64 {
    now.saturating_duration_since(start).as_millis() as u64 / every
}

/// When the next of those steps comes.
fn next_step(start: Instant, every: u64, now: Instant) -> Instant {
    start + Duration::from_millis((steps(start, every, now) + 1) * every)
}

/// Where a shaken field is, this long after the shake began.
fn shaken(t: f32) -> f32 {
    let at = t / SWING;
    let swing = at.floor() as usize;
    if swing + 1 >= SWINGS.len() {
        return 0.0;
    }
    let part = Curve::Ease.at(at - swing as f32);
    SWINGS[swing] + (SWINGS[swing + 1] - SWINGS[swing]) * part
}

pub struct Chrome {
    fonts: Fonts,
    tone: Tone,
    scale: f32,
    /// The window in pixels, and in points.
    px: (u32, u32),
    width: f32,
    height: f32,
    /// From one frame to the next on this display.
    frame: Duration,
    facts: Facts,
    kind: Option<Kind>,
    /// Since when no picture has come, and whether that is long.
    waiting_since: Instant,
    slow: bool,

    bar: header::Bar,
    dot: Ink,
    /// The message that shows, or the last that did while it goes.
    words: Option<message::Words>,
    laid: Option<message::Laid>,
    /// The password as far as it is typed. It is handed over once and written nowhere.
    typed: String,
    caret_since: Instant,
    shake: Option<Instant>,

    mode: Spring,
    fit: Spring,
    stats_lit: Fade,
    stats_card: Fade,
    ring: Fade,
    picture: Fade,
    message_fade: Fade,
    toggle_hover: Fade,
    /// How far down the band is: wholly, in a window.
    bar_shown: Fade,
    menu_fade: Fade,
    note_fade: Fade,
    hint: Option<Passing>,
    control_note: Option<Passing>,
    /// A note that passes, and until when it stays.
    passing: Option<(String, Instant)>,
    /// What the small note says, or last said.
    note_text: String,
    /// The files that go to the other computer or come from it.
    files: files::Shelf,
    /// Whether files are held over the picture, to be let go.
    drags: bool,
    pulse: Option<Instant>,
    /// Whether this visit has shown a picture, and has said that control was taken.
    arrived: bool,
    noted_control: bool,

    pointer: Option<(f32, f32)>,
    pressed: Option<Hit>,
    /// A press that only closed a menu: its release does nothing.
    swallowed: bool,
    menu: Option<Menu>,
    /// Where the menu's layer was put, in pixels: it goes from there after the menu has closed.
    menu_at: (f32, f32),
    hovered: Option<usize>,

    /// The list of computers: how it is laid out, whether it is out, how far, and what of it the pointer is on.
    side_laid: side::Laid,
    side_out: bool,
    /// How far down its rows are scrolled, in points.
    side_scroll: f32,
    slide: Spring,
    side_hover: Option<Hit>,
    /// What was picked from the list while a computer is open, and the question about it as it is laid out:
    /// that stays while the question goes.
    picked: Option<side::Picked>,
    asked: Option<side::Ask>,
    ask_fade: Fade,

    keys: [Option<u64>; LAYERS],
    /// What each painted sheet shows, and the clear room round it, in points.
    sizes: [(f32, f32, f32); LAYERS],
    began: Instant,
    last_apply: Instant,
}

impl Chrome {
    pub fn new(scale: f64, now: Instant) -> Self {
        let fonts = Fonts::load();
        let scale = (scale as f32).max(0.5);
        let bar = header::lay(
            &fonts,
            &header::Asked {
                width: 0.0,
                scale,
                name: "",
                words: "",
                display: None,
                bare: true,
                leave: CANCEL,
            },
        );
        let facts = Facts::default();
        let mut chrome = Self {
            fonts,
            tone: Tone::load(),
            scale,
            px: (1, 1),
            width: 1.0 / scale,
            height: 1.0 / scale,
            frame: Duration::from_micros(16_667),
            kind: message::kind(&facts),
            facts,
            waiting_since: now,
            slow: false,
            bar,
            dot: WAITING,
            words: None,
            laid: None,
            typed: String::new(),
            caret_since: now,
            shake: None,
            mode: Spring::at(0.0, 0.35, 0.12, now),
            fit: Spring::at(0.0, 0.35, 0.12, now),
            stats_lit: Fade::at(0.0, now),
            stats_card: Fade::at(0.0, now),
            ring: Fade::at(0.0, now),
            picture: Fade::at(0.0, now),
            message_fade: Fade::at(1.0, now),
            toggle_hover: Fade::at(0.0, now),
            bar_shown: Fade::at(1.0, now),
            menu_fade: Fade::at(0.0, now),
            note_fade: Fade::at(0.0, now),
            hint: None,
            control_note: None,
            passing: None,
            note_text: String::new(),
            files: files::Shelf::new(now),
            drags: false,
            pulse: None,
            arrived: false,
            noted_control: false,
            pointer: None,
            pressed: None,
            swallowed: false,
            menu: None,
            menu_at: (0.0, 0.0),
            hovered: None,
            side_laid: side::Laid::default(),
            side_out: false,
            side_scroll: 0.0,
            slide: Spring::at(0.0, 0.35, 0.0, now),
            side_hover: None,
            picked: None,
            asked: None,
            ask_fade: Fade::at(0.0, now),
            keys: [None; LAYERS],
            sizes: [(0.0, 0.0, 0.0); LAYERS],
            began: now,
            last_apply: now,
        };
        chrome.relay();
        chrome
    }

    /// How many pixels a point is.
    pub fn set_scale(&mut self, scale: f64) {
        let scale = (scale as f32).max(0.5);
        if (scale - self.scale).abs() < f32::EPSILON {
            return;
        }
        self.scale = scale;
        self.keys = [None; LAYERS];
        let (width, height) = self.px;
        self.resize(width, height);
    }

    pub fn set_frame_interval(&mut self, frame: Duration) {
        self.frame = frame.clamp(Duration::from_millis(4), Duration::from_millis(50));
    }

    /// The window's size, in pixels.
    pub fn resize(&mut self, width: u32, height: u32) {
        self.px = (width.max(1), height.max(1));
        self.width = self.px.0 as f32 / self.scale;
        self.height = self.px.1 as f32 / self.scale;
        // A menu stands where its button was: it goes at once.
        self.menu = None;
        self.menu_fade.jump(0.0, Instant::now());
        self.hovered = None;
        self.relay();
    }

    /// Reads the colour of control again: it may have been changed in Echo's settings.
    pub fn reload_tone(&mut self) {
        let tone = Tone::load();
        if tone != self.tone {
            self.tone = tone;
            self.relay();
        }
    }

    /// Whether a picture shows and nothing is said in its place.
    pub fn live(&self) -> bool {
        self.facts.has_picture && self.kind.is_none()
    }

    // Whether the button that plays the other computer's sound is there: as on a Mac, only over a picture that goes on.
    fn has_speaker(&self) -> bool {
        self.live() && !self.facts.silent
    }

    /// Whether the other computer's sound has to stop, as the button that would stop it is gone.
    pub fn mutes(&self) -> bool {
        self.facts.sound.is_active() && !self.has_speaker()
    }

    /// Whether the other computer can be controlled from here now: it allows it, and answers.
    pub fn can_control(&self) -> bool {
        !self.facts.watch_only && !self.facts.accessibility_off && !self.facts.silent
    }

    /// Whether keys and clicks go to the other computer now.
    pub fn controls(&self) -> bool {
        self.live() && self.can_control() && self.facts.controlling
    }

    /// Whether the list of computers or a question stands over the picture: nothing goes to the other computer
    /// meanwhile.
    pub fn covered(&self) -> bool {
        self.side_out || self.picked.is_some()
    }

    /// Whether the window takes what is typed for itself.
    pub fn wants_keys(&self) -> bool {
        self.menu.is_some() || self.kind == Some(Kind::Unlock) || self.covered()
    }

    /// Where the picture may be, in pixels.
    pub fn room(&self) -> Room {
        let (wide, high) = (self.px.0 as f32, self.px.1 as f32);
        if self.facts.full_screen {
            return Room {
                x: 0.0,
                y: 0.0,
                w: wide,
                h: high,
                radius: 0.0,
            };
        }
        let side = ((CARD_INSET + STAGE_INSET) * self.scale).round();
        let top = ((BAND + STAGE_INSET) * self.scale).round();
        Room {
            x: side,
            y: top,
            w: (wide - side * 2.0).max(1.0),
            h: (high - top - side).max(1.0),
            radius: SCREEN_RADIUS * self.scale,
        }
    }

    /// The size the other computer is asked to send its picture at.
    pub fn picture_room_size(&self) -> (u32, u32) {
        let room = self.room();
        (room.w as u32, room.h as u32)
    }

    /// What is so now. What follows from a change follows here: the hint as a first picture comes, the note as
    /// control is taken. Whether anything is other than it was.
    pub fn set_facts(&mut self, facts: Facts, now: Instant) -> bool {
        if facts == self.facts {
            return false;
        }
        let (was_live, was_controlling, was_full) = (self.live(), self.controls(), self.facts.full_screen);
        let (was_kind, was_try) = (self.kind, self.facts.unlock);
        self.facts = facts;
        self.kind = message::kind(&self.facts);
        let (live, controlling, full) = (self.live(), self.controls(), self.facts.full_screen);
        let can = self.can_control();

        if self.kind == Some(Kind::Connecting) && was_kind != Some(Kind::Connecting) {
            self.waiting_since = now;
            self.slow = false;
        }
        if self.kind == Some(Kind::Unlock) && was_kind != Some(Kind::Unlock) {
            self.caret_since = now;
        }
        if was_kind == Some(Kind::Unlock) && self.kind != Some(Kind::Unlock) {
            self.forget_typed();
        }
        if self.facts.unlock != was_try && matches!(self.facts.unlock, UnlockTry::Missed | UnlockTry::CantType) {
            self.shake = Some(now);
        }

        if live && !was_live && !self.arrived && can && !controlling {
            self.show_hint(now);
        }
        if controlling && !was_controlling {
            if let Some(hint) = &mut self.hint {
                hint.cut(now);
            }
            // Said the first time in a visit, and every time where the picture has the screen.
            if !self.noted_control || full {
                self.control_note = Some(Passing::new(CONTROL_NOTE, Curve::Strong, now));
                self.noted_control = true;
            }
        }
        if !controlling && was_controlling {
            if let Some(note) = &mut self.control_note {
                note.cut(now);
            }
            if full && live && can {
                self.show_hint(now);
            }
        }
        if full && !was_full && live && can && !controlling {
            self.show_hint(now);
        }
        if !live && was_live {
            if let Some(hint) = &mut self.hint {
                hint.cut(now);
            }
            if let Some(note) = &mut self.control_note {
                note.cut(now);
            }
        }
        if full != was_full {
            self.close_menu(now);
        }
        self.relay();
        self.sync(now);
        self.settle_pointer(now);
        true
    }

    /// A click on a picture that is only watched: Control's arrow swells, and where the picture has the screen
    /// the hint says again how control is taken.
    pub fn pulse(&mut self, now: Instant) {
        if self.live() && self.can_control() && !self.controls() {
            self.pulse = Some(now);
            self.remind(now);
        }
    }

    /// A key on a picture that is only watched: where the picture has the screen, the hint comes again.
    pub fn remind(&mut self, now: Instant) {
        if self.facts.full_screen && self.live() && self.can_control() && !self.controls() {
            self.show_hint(now);
        }
    }

    /// Says something over the picture for a moment.
    pub fn show_note(&mut self, text: &str, now: Instant) {
        self.passing = Some((text.to_owned(), now + NOTE_HOLD));
        self.sync(now);
    }

    /// Files are over the picture, to be let go there, or no longer. Whether that is new.
    pub fn show_drag(&mut self, drags: bool, now: Instant) -> bool {
        let is_new = self.drags != drags;
        self.drags = drags;
        self.sync(now);
        is_new
    }

    /// Whether files let go on the picture now would go to the other computer.
    pub fn takes_drops(&self) -> bool {
        self.live() && self.can_control() && !self.covered()
    }

    /// How files that go to the other computer, or come from it, are getting on. Those that began last show.
    pub fn show_files(&mut self, files: Files, now: Instant) {
        self.files.show(files, now);
        self.sync(now);
    }

    /// Whether a point of the window is the window's own, and not the picture's.
    pub fn captures(&self, x: f64, y: f64, now: Instant) -> bool {
        let (x, y) = self.points(x, y);
        self.pressed.is_some()
            || self.swallowed
            || self.menu.is_some()
            || self.kind.is_some()
            || self.covered()
            || y < BAND * self.bar_shown.value(now)
            || self.files.at.is_some_and(|card| card.contains(x, y))
            || (self.has_speaker() && self.speaker(now).contains(x, y))
    }

    /// Whether anything looks different for it.
    pub fn pointer_moved(&mut self, x: f64, y: f64, now: Instant) -> bool {
        self.pointer = Some(self.points(x, y));
        self.settle_pointer(now)
    }

    pub fn pointer_left(&mut self, now: Instant) -> bool {
        self.pointer = None;
        self.settle_pointer(now)
    }

    /// Scrolls the list of computers so many points down, where the pointer is on it. Whether anything looks different.
    pub fn scroll(&mut self, x: f64, y: f64, down: f32, now: Instant) -> bool {
        let (x, _) = self.points(x, y);
        let to = (self.side_scroll + down).clamp(0.0, self.side_laid.most);
        if !self.side_out || self.menu.is_some() || x >= side::WIDTH || to == self.side_scroll {
            return false;
        }
        self.side_scroll = to;
        self.relay();
        self.settle_pointer(now);
        true
    }

    pub fn press(&mut self, x: f64, y: f64, now: Instant) -> Option<Action> {
        let (x, y) = self.points(x, y);
        self.pointer = Some((x, y));
        self.swallowed = false;
        if let Some(menu) = &self.menu {
            match menu.row_at(x, y) {
                Some(row) => self.pressed = Some(Hit::Row(row)),
                None => {
                    self.pressed = None;
                    self.swallowed = true;
                    self.close_menu(now);
                }
            }
            return None;
        }
        let hit = self.hit(x, y, now);
        self.pressed = hit;
        match hit {
            // A menu opens as its button goes down, so a row can be picked in the same press.
            Some(anchor @ (Hit::Display | Hit::More)) => {
                self.open_menu(anchor, now);
                None
            }
            Some(_) => None,
            None if !self.facts.full_screen && y < BAND => Some(Action::DragWindow),
            None => {
                // A press beside the list puts it away, and one beside a question answers that this stays.
                if self.covered() {
                    self.swallowed = true;
                    let within = if self.side_out {
                        x < side::WIDTH
                    } else {
                        self.asked.as_ref().is_some_and(|ask| ask.r.contains(x, y))
                    };
                    if !within {
                        self.uncover(now);
                        self.settle_pointer(now);
                    }
                }
                None
            }
        }
    }

    pub fn release(&mut self, x: f64, y: f64, now: Instant) -> Option<Action> {
        let (x, y) = self.points(x, y);
        let pressed = self.pressed.take();
        if std::mem::take(&mut self.swallowed) {
            return None;
        }
        if let Some(menu) = &self.menu {
            let row = menu.row_at(x, y)?;
            let picked = match pressed {
                Some(Hit::Row(at)) => at == row,
                Some(Hit::Display | Hit::More) => true,
                _ => false,
            };
            let Some(Row::Item { pick, .. }) = menu.rows.get(row).filter(|_| picked) else {
                return None;
            };
            let action = match *pick {
                Pick::Display(id) => Action::ShowDisplay(id),
                Pick::Fit => Action::Fit,
                Pick::Actual => Action::Actual,
                Pick::Stats => Action::ToggleStats,
                Pick::FullScreen => Action::ToggleFullScreen,
            };
            self.close_menu(now);
            return Some(action);
        }
        let hit = self.hit(x, y, now).filter(|hit| pressed == Some(*hit))?;
        let action = match hit {
            Hit::Sidebar => {
                // With a question up, the list comes back in its place.
                let out = !self.side_out;
                self.uncover(now);
                self.side_out = out;
                if out {
                    self.side_scroll = 0.0;
                    self.relay();
                }
                self.slide.set(if out { 1.0 } else { 0.0 }, now);
                out.then_some(Action::LookForComputers)
            }
            Hit::Watch => Some(Action::Watch),
            Hit::Control => self.can_control().then(|| {
                // Control is taken of a picture that shows.
                self.uncover(now);
                Action::Control
            }),
            Hit::Fit => Some(Action::Fit),
            Hit::Actual => Some(Action::Actual),
            Hit::Stats => Some(Action::ToggleStats),
            Hit::FullScreen => Some(Action::ToggleFullScreen),
            Hit::Leave => Some(Action::Disconnect),
            Hit::Speaker => Some(Action::Sound(!self.facts.sound.is_active())),
            Hit::Send => self.send(),
            Hit::Retry => Some(Action::RetryPicture),
            Hit::Display | Hit::More | Hit::Field | Hit::Row(_) => None,
            Hit::Mac(at) | Hit::Near(at) => {
                let side = &self.facts.side;
                let rows = if matches!(hit, Hit::Mac(_)) { &side.rows } else { &side.nearby };
                let row = rows.get(at).cloned();
                // The list goes as the question comes, so the picture is never uncovered in between.
                self.uncover(now);
                match row {
                    Some(row) if !row.open => self.ask(
                        side::Picked::Mac {
                            id: row.id,
                            name: row.name,
                        },
                        now,
                    ),
                    // The open computer is here already.
                    _ => None,
                }
            }
            Hit::PairRow => {
                self.uncover(now);
                self.ask(side::Picked::Pair, now)
            }
            Hit::Share => {
                let side = &self.facts.side;
                side.turning.is_none().then_some(Action::Share(!side.shared))
            }
            Hit::StopGuest => Some(Action::StopGuest),
            Hit::CancelFiles => Some(Action::CancelFiles),
            Hit::Bring(id) => Some(Action::Bring(id)),
            Hit::CancelBring(id) => Some(Action::CancelBring(id)),
            Hit::Gear => Some(Action::Settings),
            Hit::Stay => {
                self.uncover(now);
                None
            }
            Hit::Go => self.go(now),
        };
        self.settle_pointer(now);
        action
    }

    /// Escape closes a menu; with none open it answers a question with staying, or puts the list of computers
    /// away. Whether there was any of them.
    pub fn key_escape(&mut self, now: Instant) -> bool {
        if self.menu.is_some() {
            self.close_menu(now);
            return true;
        }
        let was = self.uncover(now);
        if was {
            self.settle_pointer(now);
        }
        was
    }

    /// What is typed goes to the password, where one is asked for.
    pub fn key_text(&mut self, text: &str, now: Instant) {
        if !self.takes_password() {
            return;
        }
        // All the room it may take at once, as one that grows leaves what was typed behind.
        self.typed.reserve(TYPED_TEXT_MAX_BYTES.saturating_sub(self.typed.len()));
        self.typed.extend(text.chars().filter(|c| !c.is_control()));
        self.caret_since = now;
    }

    pub fn key_backspace(&mut self, now: Instant) {
        if self.takes_password() {
            self.typed.pop();
            self.caret_since = now;
        }
    }

    /// Return answers a question with leaving; where a password is asked for, it sends it.
    pub fn key_return(&mut self, now: Instant) -> Option<Action> {
        if self.picked.is_some() {
            let action = self.go(now);
            self.settle_pointer(now);
            return action;
        }
        if self.side_out {
            return None;
        }
        self.send()
    }

    /// When there is next something new to draw. `None` while everything is at rest.
    pub fn next_wake(&self, now: Instant) -> Option<Instant> {
        let mut wake = Wake::moving(self.moving(now));
        if let Some(hint) = &self.hint {
            wake = wake.sooner(hint.wake(now));
        }
        if let Some(note) = &self.control_note {
            wake = wake.sooner(note.wake(now));
        }
        if let Some((_, until)) = &self.passing {
            wake = wake.sooner(Wake::At(*until));
        }
        if let Some(until) = self.files.ends() {
            wake = wake.sooner(Wake::At(until));
        }
        if self.message_fade.target() > 0.5 {
            if self.words.as_ref().is_some_and(message::Words::turns) {
                wake = wake.sooner(Wake::At(next_step(self.began, SPIN_STEP, now)));
            }
            if self.takes_password() {
                wake = wake.sooner(Wake::At(next_step(self.caret_since, CARET_BLINK, now)));
            }
            if self.kind == Some(Kind::Connecting) && !self.slow {
                wake = wake.sooner(Wake::At(self.waiting_since + PICTURE_LATE));
            }
        }
        if self.has_speaker() && matches!(self.facts.sound, Standing::Starting | Standing::Asking) {
            wake = wake.sooner(Wake::At(next_step(self.began, SPIN_STEP, now)));
        }
        match wake {
            Wake::Never => None,
            Wake::At(at) => Some(at),
            Wake::Frame => Some(self.last_apply + self.frame),
        }
    }

    /// Puts the window as it is now on the renderer: the picture's room, the card and the ring, and every
    /// layer where it belongs, painted again where it looks different.
    pub fn apply(&mut self, renderer: &mut Renderer, now: Instant) {
        let size = renderer.surface_size();
        if size != self.px {
            self.resize(size.0, size.1);
        }
        self.sync(now);
        self.last_apply = now;

        let scale = self.scale;
        let px = |v: f32| (v * scale).round();
        let full = self.facts.full_screen;
        let (wide, high) = (self.px.0 as f32, self.px.1 as f32);

        let ground = if full { CARD } else { GROUND };
        renderer.set_clear([ground.r, ground.g, ground.b]);
        let room = self.room();
        renderer.set_room(room);
        renderer.set_picture_opacity(self.picture.value(now));
        let (inset, band) = (px(CARD_INSET), px(BAND));
        renderer.set_shape(
            ShapeSlot::Card,
            (!full).then(|| Shape {
                x: inset,
                y: band,
                w: wide - inset * 2.0,
                h: high - band - inset,
                radius: CARD_RADIUS * scale,
                fill: CARD.array(),
                stroke: CARD_STROKE.array(),
                stroke_width: 1.0,
                opacity: 1.0,
            }),
        );
        renderer.set_shape(ShapeSlot::Bar, None);

        // Whether the open computer is left: the card darkens, and the question stands on it.
        let fade = self.ask_fade.value(now);
        renderer.set_shape(
            ShapeSlot::Scrim,
            (fade > 0.001).then(|| {
                let (x, y, w, h, radius) = if full {
                    (0.0, 0.0, wide, high, 0.0)
                } else {
                    (inset, band, wide - inset * 2.0, high - band - inset, CARD_RADIUS * scale)
                };
                Shape {
                    x,
                    y,
                    w,
                    h,
                    radius,
                    fill: Ink::black(0.30).array(),
                    stroke: [0.0; 4],
                    stroke_width: 0.0,
                    opacity: fade,
                }
            }),
        );
        let pressed = self.pressed.filter(|hit| matches!(hit, Hit::Stay | Hit::Go));
        let asked = self
            .asked
            .as_ref()
            .filter(|_| fade > 0.001)
            .map(|ask| (key(&(ask, pressed, scale)), ask.r.x, ask.r.y));
        let at = asked.and_then(|(key, x, y)| {
            self.sheet(renderer, LayerSlot::Prompt, key, |chrome| {
                side::ask_sheet(&chrome.fonts, scale, chrome.asked.as_ref()?, pressed)
            })
            .map(|(_, _, margin)| (px(x - margin), px(y - margin)))
        });
        match at {
            Some((x, y)) => renderer.place_layer(LayerSlot::Prompt, x, y, fade),
            None => renderer.hide_layer(LayerSlot::Prompt),
        }

        // The list of computers, as far out as it has come.
        let out = self.slide.value(now).clamp(0.0, 1.0);
        let painted = out > 0.001 && {
            let (words, dot) = self.status();
            let look = side::Look {
                tone: self.tone,
                words: &words,
                dot,
                hover: self.side_hover,
                pressed: self
                    .pressed
                    .filter(|hit| matches!(hit, Hit::Mac(_) | Hit::Near(_) | Hit::PairRow | Hit::StopGuest | Hit::Gear)),
            };
            let height = self.height;
            self.layer(
                renderer,
                LayerSlot::Sidebar,
                key(&(&self.facts.side, &look, self.side_scroll, height, scale)),
                |chrome| side::paint(&chrome.fonts, scale, &chrome.facts.side, &chrome.side_laid, &look, height),
            )
        };
        if painted {
            let away = (side::WIDTH + side::SHADOW) * (1.0 - out);
            renderer.place_layer(LayerSlot::Sidebar, -px(away), 0.0, 1.0);
        } else {
            renderer.hide_layer(LayerSlot::Sidebar);
        }

        // Where the picture shows: the ring goes round it, and the notes stand over it.
        let shown = renderer.shown_rect();
        let ring = self.ring.value(now);
        renderer.set_shape(
            ShapeSlot::Ring,
            (ring > 0.001).then(|| Shape {
                x: shown.x as f32,
                y: shown.y as f32,
                w: shown.width as f32,
                h: shown.height as f32,
                radius: room.radius,
                fill: [0.0; 4],
                stroke: self.tone.fill.array(),
                stroke_width: (2.0 * scale).round().max(1.0),
                opacity: ring,
            }),
        );
        let picture = R::new(
            shown.x as f32 / scale,
            shown.y as f32 / scale,
            shown.width as f32 / scale,
            shown.height as f32 / scale,
        );

        // The band.
        let down = self.bar_shown.value(now);
        let look = header::Look {
            tone: self.tone,
            dot: self.dot,
            mode: self.mode.value(now),
            fit: self.fit.value(now),
            stats_lit: self.stats_lit.value(now),
            pressed: self.pressed,
            open: self.menu.as_ref().map(|menu| menu.anchor),
            can_control: self.can_control(),
            zoom: self.zoom(now),
            full_screen: full,
            opaque: full,
        };
        let width = self.width;
        let painted = self.layer(renderer, LayerSlot::Header, key(&(&self.bar, &look, width)), |chrome| {
            let mut painter = Painter::new(width, BAND, scale)?;
            header::paint(&mut painter, &chrome.fonts, &chrome.bar, &look, width);
            Some(painter)
        });
        if painted && down > 0.001 {
            renderer.place_layer(LayerSlot::Header, 0.0, -(band * (1.0 - down)).round(), 1.0);
        } else {
            renderer.hide_layer(LayerSlot::Header);
        }
        // The toggle of the list is on a layer of its own: it stays over the list it brought out.
        let hover = self.toggle_hover.value(now);
        let pressed = self.pressed == Some(Hit::Sidebar);
        let painted = self.layer(
            renderer,
            LayerSlot::Toggle,
            key(&(self.bar.toggle, hover, pressed, scale)),
            |chrome| {
                let mut painter = Painter::new(header::TOGGLE_ROOM, BAND, scale)?;
                header::toggle(&mut painter, &chrome.bar, hover, pressed);
                Some(painter)
            },
        );
        if painted && down > 0.001 {
            renderer.place_layer(LayerSlot::Toggle, 0.0, -(band * (1.0 - down)).round(), 1.0);
        } else {
            renderer.hide_layer(LayerSlot::Toggle);
        }

        // What stands in the card in the picture's place.
        let fade = self.message_fade.value(now);
        let message = match (&self.words, &self.laid) {
            (Some(words), Some(laid)) if fade > 0.001 => {
                let look = message::Look {
                    tone: self.tone,
                    rings: if words.rings() {
                        (since(self.waiting_since, now) * 1000.0) as u32
                    } else {
                        0
                    },
                    typed: self.typed.chars().count(),
                    caret: self.takes_password() && steps(self.caret_since, CARET_BLINK, now) % 2 == 0,
                    shake: self.shake.map_or(0.0, |at| shaken(since(at, now))),
                    spin: if words.turns() {
                        (steps(self.began, SPIN_STEP, now) % 8) as usize
                    } else {
                        0
                    },
                    pressed: self.pressed.filter(|hit| matches!(hit, Hit::Send | Hit::Retry)),
                };
                Some((key(&(words, laid, &look, scale)), look, px(laid.x), px(laid.y)))
            }
            _ => None,
        };
        match message {
            Some((key, look, x, y))
                if self.layer(renderer, LayerSlot::Message, key, |chrome| {
                    message::paint(&chrome.fonts, scale, chrome.words.as_ref()?, chrome.laid.as_ref()?, &look)
                }) =>
            {
                renderer.place_layer(LayerSlot::Message, x, y, fade);
            }
            _ => renderer.hide_layer(LayerSlot::Message),
        }

        // How control is taken: in the card's middle, near its bottom, rising as it comes.
        let hint = self
            .hint
            .as_ref()
            .map(|hint| (hint.opacity(now), hint.arrival(now)))
            .filter(|(opacity, _)| *opacity > 0.001);
        let sheet = hint.and_then(|_| {
            self.sheet(renderer, LayerSlot::Hint, key(&(&self.facts.keys, scale)), |chrome| {
                notes::hint(&chrome.fonts, scale, &chrome.facts.keys)
            })
        });
        match (hint, sheet) {
            (Some((opacity, arrival)), Some((w, h, margin))) => {
                let card = self.card();
                let bottom = if full { self.height - 22.0 } else { card.bottom() - 32.0 };
                let rise = HINT_RISE * (1.0 - arrival);
                renderer.place_layer(
                    LayerSlot::Hint,
                    px(card.cx() - w / 2.0 - margin),
                    px(bottom - h - margin + rise),
                    opacity,
                );
            }
            _ => renderer.hide_layer(LayerSlot::Hint),
        }

        // The small note, and over it the note that control was taken.
        let fade = self.note_fade.value(now);
        let sheet = (fade > 0.001 && !self.note_text.is_empty())
            .then(|| {
                self.sheet(
                    renderer,
                    LayerSlot::Momentary,
                    key(&(&self.note_text, picture.w, scale)),
                    |chrome| notes::momentary(&chrome.fonts, scale, &chrome.note_text, picture.w),
                )
            })
            .flatten();
        match sheet {
            Some((w, h, margin)) => renderer.place_layer(
                LayerSlot::Momentary,
                px(picture.cx() - w / 2.0 - margin),
                px(picture.bottom() - 12.0 - h - margin),
                fade,
            ),
            None => renderer.hide_layer(LayerSlot::Momentary),
        }
        let opacity = self
            .control_note
            .as_ref()
            .map_or(0.0, |note| note.opacity(now));
        let sheet = (opacity > 0.001)
            .then(|| {
                self.sheet(
                    renderer,
                    LayerSlot::Note,
                    key(&(&self.facts.name, &self.facts.keys, picture.w, scale)),
                    |chrome| notes::control_note(&chrome.fonts, scale, &chrome.facts.name, &chrome.facts.keys, picture.w),
                )
            })
            .flatten();
        match sheet {
            Some((w, h, margin)) => {
                let under = if self.note_fade.target() > 0.5 { 48.0 } else { 22.0 };
                renderer.place_layer(
                    LayerSlot::Note,
                    px(picture.cx() - w / 2.0 - margin),
                    px(picture.bottom() - under - h - margin),
                    opacity,
                );
            }
            None => renderer.hide_layer(LayerSlot::Note),
        }

        // The files that go or come, at its lower corner.
        let fade = self.files.fade.value(now);
        let pressed = self.pressed;
        let said = self.files.card(&self.facts.name, now);
        let mut buttons = std::mem::take(&mut self.files.buttons);
        let sheet = said.and_then(|said| {
            let room = picture.w - FILES_INSET * 2.0;
            self.sheet(renderer, LayerSlot::Files, key(&(&said, pressed, room, scale)), |chrome| {
                let (sheet, laid) = files::card(&chrome.fonts, scale, &said, room, pressed)?;
                buttons = laid;
                Some(sheet)
            })
        });
        self.files.buttons = buttons;
        match sheet {
            Some((w, h, margin)) => {
                let raise = if picture.w < FILES_BESIDE { FILES_RAISE } else { 0.0 };
                let (x, y) = (picture.right() - FILES_INSET - w, picture.bottom() - FILES_INSET - raise - h);
                self.files.at = Some(R::new(x, y, w, h));
                renderer.place_layer(LayerSlot::Files, px(x - margin), px(y - margin), fade);
            }
            None => {
                self.files.at = None;
                renderer.hide_layer(LayerSlot::Files);
            }
        }

        // The numbers of the visit, at the picture's upper corner.
        let fade = self.stats_card.value(now);
        let top = picture.y + 44.0 + if full { BAND * down } else { 0.0 };
        let needs = self.facts.stats.len() as f32 * notes::STATS_ROW + notes::STATS_PADDING * 2.0;
        let columns = if needs > picture.bottom() - 12.0 - top { 2 } else { 1 };
        let sheet = (fade > 0.001 && !self.facts.stats.is_empty())
            .then(|| {
                self.sheet(
                    renderer,
                    LayerSlot::Stats,
                    key(&(&self.facts.stats, columns, scale)),
                    |chrome| notes::stats(&chrome.fonts, scale, &chrome.facts.stats, columns),
                )
            })
            .flatten();
        match sheet {
            Some((w, _, margin)) => renderer.place_layer(
                LayerSlot::Stats,
                px(picture.right() - 12.0 - w - margin),
                px(top - margin),
                fade,
            ),
            None => renderer.hide_layer(LayerSlot::Stats),
        }

        // The speaker.
        let sheet = self
            .has_speaker()
            .then(|| {
                let sound = self.facts.sound;
                let (glyph, mut strength) = match sound {
                    Standing::Off => (Glyph::SpeakerSlash, 1.0),
                    Standing::Starting | Standing::Asking => {
                        let through = (steps(self.began, SPIN_STEP, now) % SPEAKER_PULSE) as f32 / SPEAKER_PULSE as f32;
                        (Glyph::Speaker, 0.65 + 0.35 * (through * std::f32::consts::TAU).cos())
                    }
                    Standing::On => (Glyph::SpeakerWaves, 1.0),
                    Standing::Denied => (Glyph::SpeakerSlash, 0.5),
                    Standing::Unavailable | Standing::CantPlay => (Glyph::SpeakerAlert, 0.5),
                };
                if self.pressed == Some(Hit::Speaker) {
                    strength *= 0.7;
                }
                self.sheet(renderer, LayerSlot::Speaker, key(&(glyph, strength, scale)), |_| {
                    notes::speaker(scale, SPEAKER, glyph, strength)
                })
            })
            .flatten();
        match sheet {
            Some((_, _, margin)) => {
                let at = self.speaker(now);
                let (x, y) = (px(at.x - margin), px(at.y - margin));
                renderer.place_layer(LayerSlot::Speaker, x, y, self.picture.value(now));
            }
            None => renderer.hide_layer(LayerSlot::Speaker),
        }

        // A menu. One that has closed goes from where it stood.
        let fade = self.menu_fade.value(now);
        if let Some((key, x, y)) = self
            .menu
            .as_ref()
            .map(|menu| (key(&(&menu.rows, self.hovered, scale)), menu.x, menu.y))
        {
            let sheet = self.sheet(renderer, LayerSlot::Menu, key, |chrome| {
                let menu = chrome.menu.as_ref()?;
                notes::menu(&chrome.fonts, scale, &menu.rows, &menu.lay, chrome.hovered)
            });
            if let Some((_, _, margin)) = sheet {
                self.menu_at = (px(x - margin), px(y - margin));
            }
        }
        if fade > 0.001 && self.keys[LayerSlot::Menu as usize].is_some() {
            renderer.place_layer(LayerSlot::Menu, self.menu_at.0, self.menu_at.1, fade);
        } else {
            renderer.hide_layer(LayerSlot::Menu);
        }
    }

    /// Paints a layer where it looks different from what it was last painted from. Whether it has pixels.
    fn layer(
        &mut self,
        renderer: &mut Renderer,
        slot: LayerSlot,
        key: u64,
        paint: impl FnOnce(&Self) -> Option<Painter>,
    ) -> bool {
        let at = slot as usize;
        if self.keys[at] == Some(key) {
            return true;
        }
        self.keys[at] = None;
        let Some(painter) = paint(self) else {
            return false;
        };
        let (width, height) = painter.size();
        renderer.set_layer(slot, width, height, painter.data());
        self.keys[at] = Some(key);
        true
    }

    /// The same for a sheet: what it shows and the clear room round it, in points.
    fn sheet(
        &mut self,
        renderer: &mut Renderer,
        slot: LayerSlot,
        key: u64,
        make: impl FnOnce(&Self) -> Option<notes::Sheet>,
    ) -> Option<(f32, f32, f32)> {
        let at = slot as usize;
        let mut size = self.sizes[at];
        let painted = self.layer(renderer, slot, key, |chrome| {
            let sheet = make(chrome)?;
            size = (sheet.w, sheet.h, sheet.margin);
            Some(sheet.painter)
        });
        self.sizes[at] = size;
        painted.then_some(size)
    }

    fn points(&self, x: f64, y: f64) -> (f32, f32) {
        (x as f32 / self.scale, y as f32 / self.scale)
    }

    /// The card, in points: the whole window where the picture has the screen.
    fn card(&self) -> R {
        if self.facts.full_screen {
            R::new(0.0, 0.0, self.width, self.height)
        } else {
            R::new(
                CARD_INSET,
                BAND,
                self.width - CARD_INSET * 2.0,
                self.height - BAND - CARD_INSET,
            )
        }
    }

    /// Where the speaker stands: in the upper corner of the picture's room, and under the band where that is over it.
    fn speaker(&self, now: Instant) -> R {
        let room = self.room();
        let down = if self.facts.full_screen { BAND * self.bar_shown.value(now) } else { 0.0 };
        let right = (room.x + room.w) / self.scale - SPEAKER_INSET;
        R::new(right - SPEAKER, room.y / self.scale + SPEAKER_INSET + down, SPEAKER, SPEAKER)
    }

    /// What the other computer is doing, and the colour of the dot before it.
    fn status(&self) -> (String, Ink) {
        match self.kind {
            Some(Kind::LidClosed) => ("Lid closed".to_owned(), WAITING),
            Some(Kind::Unlock | Kind::Locked) => ("Locked".to_owned(), WAITING),
            Some(Kind::ScreenRecordingOff) => (format!("Waiting for {}", self.facts.name), WAITING),
            Some(Kind::PictureFailed | Kind::CantDecode) => ("No picture".to_owned(), TERTIARY),
            Some(Kind::Connecting) => ("Connecting…".to_owned(), WAITING),
            None if self.facts.silent => ("Reconnecting…".to_owned(), WAITING),
            None if !self.can_control() => ("Watching only".to_owned(), LIVE),
            None if self.facts.controlling => ("Controlling".to_owned(), self.tone.fill),
            None => ("Watching".to_owned(), LIVE),
        }
    }

    /// The display shown, where the other computer has more than one.
    fn shown_display(&self) -> Option<&(u32, String)> {
        let displays = &self.facts.displays;
        if displays.len() < 2 {
            return None;
        }
        displays
            .iter()
            .find(|(id, _)| Some(*id) == self.facts.display)
            .or_else(|| displays.first())
    }

    /// Lays the band and the message out again: for what is so, in the window as it is.
    fn relay(&mut self) {
        let (words, dot) = self.status();
        let bar = header::lay(
            &self.fonts,
            &header::Asked {
                width: self.width,
                scale: self.scale,
                name: &self.facts.name,
                words: &words,
                display: self.shown_display().map(|(_, name)| name.as_str()),
                bare: !self.live(),
                leave: if self.kind == Some(Kind::Connecting) {
                    CANCEL
                } else {
                    DISCONNECT
                },
            },
        );
        self.bar = bar;
        self.dot = dot;
        if let Some(kind) = self.kind {
            let words = message::says(kind, &self.facts, self.slow);
            self.laid = Some(message::lay(&self.fonts, &words, self.card(), self.scale));
            self.words = Some(words);
        }
        self.side_laid = side::lay(&self.fonts, &self.facts.side, self.height, self.side_scroll);
        self.side_scroll = self.side_scroll.min(self.side_laid.most);
        if let Some(picked) = &self.picked {
            let card = self.card();
            self.asked = Some(side::ask(&self.fonts, self.scale, card, &self.facts.name, picked));
        }
    }

    /// Sends everything that moves to where it now belongs. Sent where it already goes, it keeps its way.
    fn sync(&mut self, now: Instant) {
        let live = self.live();
        let controlling = self.controls();
        let slow = self.kind == Some(Kind::Connecting)
            && now.saturating_duration_since(self.waiting_since) >= PICTURE_LATE;
        if slow != self.slow {
            self.slow = slow;
            self.relay();
        }

        let to = |on: bool| if on { 1.0 } else { 0.0 };
        self.mode.set(to(controlling), now);
        self.fit.set(to(self.facts.actual_size), now);
        self.stats_lit.set(to(self.facts.stats_shown), 0.15, Curve::Strong, now);
        self.stats_card
            .set(to(self.facts.stats_shown && live), 0.15, Curve::Strong, now);
        // The ring is there at once, and goes quickly.
        if controlling {
            self.ring.jump(1.0, now);
        } else {
            self.ring.set(0.0, 0.12, Curve::Strong, now);
        }
        if live {
            if self.picture.target() < 1.0 {
                // A visit's first picture comes in slowly.
                let dur = if self.arrived { 0.15 } else { 0.45 };
                self.arrived = true;
                self.picture.set(1.0, dur, Curve::Ease, now);
            }
        } else {
            self.picture.set(0.0, 0.15, Curve::Ease, now);
        }
        self.message_fade
            .set(to(self.kind.is_some()), 0.15, Curve::Ease, now);

        if self.passing.as_ref().is_some_and(|(_, until)| now >= *until) {
            self.passing = None;
        }
        let is_read = live && self.facts.focused && !self.covered();
        self.files.settle(live, is_read, now);
        // What is so now comes before what is only said in passing.
        let name = &self.facts.name;
        let note = if live && self.facts.silent {
            Some(format!("{name} isn't answering. Nothing you type is sent."))
        } else if live && self.facts.accessibility_off {
            Some(format!("To control {name}, turn on Accessibility for Echo there."))
        } else if live && self.facts.watch_only {
            Some(format!("{name} lets you watch, not control."))
        } else if live && self.drags {
            let takes = if self.facts.controlling { "" } else { "take control and " };
            Some(format!("Drop to {takes}send to {name}."))
        } else {
            self.passing.as_ref().map(|(text, _)| text.clone())
        };
        match note {
            Some(text) => {
                self.note_text = text;
                self.note_fade.set(1.0, 0.15, Curve::Strong, now);
            }
            None => self.note_fade.set(0.0, 0.3, Curve::Strong, now),
        }
    }

    fn moving(&self, now: Instant) -> bool {
        let fades = [
            &self.stats_lit,
            &self.stats_card,
            &self.ring,
            &self.picture,
            &self.message_fade,
            &self.toggle_hover,
            &self.bar_shown,
            &self.menu_fade,
            &self.note_fade,
            &self.files.fade,
            &self.ask_fade,
        ];
        self.mode.active(now)
            || self.fit.active(now)
            || self.slide.active(now)
            || fades.iter().any(|fade| fade.active(now))
            || self.pulse.is_some_and(|at| since(at, now) < PULSE)
            || self
                .shake
                .is_some_and(|at| since(at, now) < SWING * (SWINGS.len() - 1) as f32)
            || (self.message_fade.target() > 0.5 && self.words.as_ref().is_some_and(message::Words::rings))
    }

    /// How large Control's arrow is.
    fn zoom(&self, now: Instant) -> f32 {
        let through = self.pulse.map_or(1.0, |at| since(at, now) / PULSE);
        if through >= 1.0 {
            1.0
        } else {
            1.0 + 0.22 * (through * std::f32::consts::PI).sin()
        }
    }

    fn show_hint(&mut self, now: Instant) {
        match &mut self.hint {
            Some(hint) => hint.again(now),
            None => self.hint = Some(Passing::new(HINT, Curve::Ease, now)),
        }
    }

    /// What of the window is at a point.
    fn hit(&self, x: f32, y: f32, now: Instant) -> Option<Hit> {
        let down = self.bar_shown.value(now);
        let on_band = down > 0.5 && y < BAND * down;
        let band_y = y + BAND * (1.0 - down);
        // The toggle stays over the list; the rest of the band's start is under it.
        if on_band && self.bar.toggle.contains(x, band_y) {
            return Some(Hit::Sidebar);
        }
        if self.side_out && x < side::WIDTH {
            return self.side_laid.hit(x, y);
        }
        if on_band {
            return self.bar.hit(x, band_y);
        }
        if self.picked.is_some() {
            return self.asked.as_ref().and_then(|ask| ask.hit(x, y));
        }
        if self.kind.is_some() {
            return self.laid.as_ref().and_then(|laid| laid.hit(x, y));
        }
        let speaker = || (self.has_speaker() && self.speaker(now).contains(x, y)).then_some(Hit::Speaker);
        self.files.hit(x, y).or_else(speaker)
    }

    /// Puts the list of computers away, and answers a question with staying. Whether there was either.
    fn uncover(&mut self, now: Instant) -> bool {
        let was = self.covered();
        if std::mem::take(&mut self.side_out) {
            self.slide.set(0.0, now);
        }
        if self.picked.take().is_some() {
            self.ask_fade.set(0.0, 0.15, Curve::Ease, now);
        }
        was
    }

    /// Asks whether the open computer is left for what was picked. Until that is answered it is only watched.
    fn ask(&mut self, picked: side::Picked, now: Instant) -> Option<Action> {
        let card = self.card();
        self.asked = Some(side::ask(&self.fonts, self.scale, card, &self.facts.name, &picked));
        self.picked = Some(picked);
        self.ask_fade.set(1.0, 0.15, Curve::Ease, now);
        Some(Action::Watch)
    }

    /// The question answered with leaving.
    fn go(&mut self, now: Instant) -> Option<Action> {
        let picked = self.picked.take()?;
        self.ask_fade.set(0.0, 0.15, Curve::Ease, now);
        Some(match picked {
            side::Picked::Mac { id, .. } => Action::Switch(id),
            side::Picked::Pair => Action::LeaveToPair,
        })
    }

    /// What follows from where the pointer is: the toggle's wash, the menu's lit row, what of the list is under
    /// it, and the band over a picture that has the screen. Whether anything looks different.
    fn settle_pointer(&mut self, now: Instant) -> bool {
        let mut changed = false;
        let on = match (&self.menu, self.pointer) {
            (None, Some((x, y))) => self.hit(x, y, now),
            _ => None,
        };
        let over = on == Some(Hit::Sidebar);
        let to = if over { 1.0 } else { 0.0 };
        if self.toggle_hover.target() != to {
            self.toggle_hover
                .set(to, if over { 0.12 } else { 0.2 }, Curve::Ease, now);
            changed = true;
        }
        let side_hover = on.filter(|hit| matches!(hit, Hit::Mac(_) | Hit::Near(_) | Hit::PairRow | Hit::Gear));
        if side_hover != self.side_hover {
            self.side_hover = side_hover;
            changed = true;
        }
        let row = match (&self.menu, self.pointer) {
            (Some(menu), Some((x, y))) => menu.row_at(x, y),
            _ => None,
        };
        if row != self.hovered {
            self.hovered = row;
            changed = true;
        }

        if !self.facts.full_screen {
            if self.bar_shown.target() != 1.0 || self.bar_shown.active(now) {
                self.bar_shown.jump(1.0, now);
                changed = true;
            }
            return changed;
        }
        // Over a picture that has the screen, the band comes down as the pointer reaches the top, and stays
        // while the pointer is on it, a menu hangs from it, the picture is covered, or there is none to cover.
        let is_down = self.bar_shown.target() > 0.5;
        let near = self
            .pointer
            .is_some_and(|(_, y)| y <= BAR_EDGE / self.scale || (is_down && y <= BAND + BAR_STAY));
        let wanted = near || self.menu.is_some() || self.pressed.is_some() || !self.live() || self.covered();
        let to = if wanted { 1.0 } else { 0.0 };
        if self.bar_shown.target() != to {
            self.bar_shown.set(to, 0.25, Curve::Strong, now);
            changed = true;
        }
        changed
    }

    fn open_menu(&mut self, anchor: Hit, now: Instant) {
        let shown = self.shown_display().map(|(id, _)| *id);
        let displays = self.facts.displays.iter().map(|(id, name)| Row::Item {
            words: name.clone(),
            ticked: Some(*id) == shown,
            pick: Pick::Display(*id),
        });
        let item = |words: &str, ticked: bool, pick: Pick| Row::Item {
            words: words.to_owned(),
            ticked,
            pick,
        };
        let mut rows = Vec::new();
        let edge = match anchor {
            Hit::Display => {
                rows.extend(displays);
                self.bar.display.as_ref().map(|(r, _)| (r.x, false))
            }
            Hit::More => {
                if shown.is_some() {
                    rows.push(Row::Title("Display".to_owned()));
                    rows.extend(displays);
                    rows.push(Row::Divider);
                }
                let actual = self.facts.actual_size;
                rows.push(item(header::FIT, !actual, Pick::Fit));
                rows.push(item(header::ACTUAL, actual, Pick::Actual));
                rows.push(Row::Divider);
                let stats = if self.facts.stats_shown {
                    "Hide Stats"
                } else {
                    "Show Stats"
                };
                rows.push(item(stats, false, Pick::Stats));
                let screen = if self.facts.full_screen {
                    "Exit Full Screen"
                } else {
                    "Full Screen"
                };
                rows.push(item(screen, false, Pick::FullScreen));
                self.bar.more.map(|r| (r.right(), true))
            }
            _ => None,
        };
        let Some((edge, ends)) = edge else { return };
        let lay = notes::menu_lay(&self.fonts, &rows);
        let snap = |v: f32| (v * self.scale).round() / self.scale;
        // Under its button, and wholly in the window.
        let x = if ends { edge - lay.w } else { edge };
        let x = x.min(self.width - MENU_EDGE - lay.w).max(MENU_EDGE);
        let y = MENU_TOP.min(self.height - MENU_EDGE - lay.h).max(MENU_EDGE);
        self.menu = Some(Menu {
            anchor,
            rows,
            lay,
            x: snap(x),
            y: snap(y),
        });
        self.hovered = None;
        self.menu_fade.jump(1.0, now);
    }

    fn close_menu(&mut self, now: Instant) {
        if self.menu.take().is_some() {
            self.hovered = None;
            self.menu_fade.set(0.0, 0.1, Curve::Ease, now);
        }
    }

    /// Whether a password can be typed now.
    fn takes_password(&self) -> bool {
        self.kind == Some(Kind::Unlock) && self.facts.unlock != UnlockTry::Sending && !self.covered()
    }

    /// Hands the password over, once: the field is empty after.
    fn send(&mut self) -> Option<Action> {
        (self.takes_password() && !self.typed.is_empty()).then(|| Action::Unlock(std::mem::take(&mut self.typed).into()))
    }

    /// Forgets what was typed.
    fn forget_typed(&mut self) {
        crate::wire::wipe(&mut self.typed);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::files::{End, Report, Stage};
    use crate::wire::{FileFailure, FilePurpose};

    fn studio() -> Facts {
        Facts {
            name: "Studio".to_owned(),
            here: "Omarchy".to_owned(),
            keys: "Right Ctrl".to_owned(),
            ..Facts::default()
        }
    }

    /// A window of 1120 by 728 points at a scale of 1.25, with a picture in it.
    fn open(now: Instant) -> Chrome {
        let mut chrome = Chrome::new(1.25, now);
        chrome.resize(1400, 910);
        chrome.set_facts(
            Facts {
                has_picture: true,
                ..studio()
            },
            now,
        );
        chrome
    }

    fn click(chrome: &mut Chrome, r: R, now: Instant) -> Option<Action> {
        let (x, y) = (f64::from(r.cx()) * 1.25, f64::from(r.cy()) * 1.25);
        assert!(chrome.press(x, y, now).is_none());
        chrome.release(x, y, now)
    }

    #[test]
    fn a_visit_opens_watching_and_says_what_it_does() {
        let now = Instant::now();
        let mut chrome = Chrome::new(1.25, now);
        chrome.resize(1400, 910);
        chrome.set_facts(studio(), now);
        assert_eq!(chrome.status().0, "Connecting…");
        assert_eq!(chrome.bar.leave.1, CANCEL);
        assert!(chrome.bar.modes.is_none());
        assert_eq!(chrome.picture_room_size(), (1400 - 46, 910 - 78 - 23));

        let mut facts = Facts {
            has_picture: true,
            ..studio()
        };
        chrome.set_facts(facts.clone(), now);
        assert!(chrome.live() && !chrome.controls());
        assert_eq!(chrome.status(), ("Watching".to_owned(), LIVE));
        assert_eq!(chrome.bar.leave.1, DISCONNECT);
        // The hint of how control is taken comes with the first picture.
        assert!(chrome.hint.is_some_and(|hint| !hint.over(now)));

        facts.controlling = true;
        chrome.set_facts(facts.clone(), now);
        assert!(chrome.controls());
        assert_eq!(chrome.status().0, "Controlling");
        assert!(chrome.control_note.is_some());
        assert_eq!(chrome.ring.value(now), 1.0);

        facts.watch_only = true;
        chrome.set_facts(facts.clone(), now);
        assert!(!chrome.controls());
        assert_eq!(chrome.status().0, "Watching only");

        facts.watch_only = false;
        facts.locked = true;
        chrome.set_facts(facts, now);
        assert!(!chrome.live() && !chrome.controls());
        assert_eq!(chrome.status().0, "Locked");
        assert!(chrome.bar.modes.is_none());
        let late = now + PICTURE_LATE;
        assert!(chrome.captures(700.0, 500.0, late));
    }

    #[test]
    fn the_switch_asks_for_control_and_the_band_moves_the_window() {
        let now = Instant::now();
        let mut chrome = open(now);
        let modes = chrome.bar.modes.clone().unwrap();
        assert!(click(&mut chrome, modes.control, now) == Some(Action::Control));
        assert!(click(&mut chrome, modes.watch, now) == Some(Action::Watch));
        let leave = chrome.bar.leave.0;
        assert!(click(&mut chrome, leave, now) == Some(Action::Disconnect));
        let stats = chrome.bar.icons.clone().unwrap().stats;
        assert!(click(&mut chrome, stats, now) == Some(Action::ToggleStats));
        // Pressed on one thing and let go on another, nothing is asked.
        assert!(chrome.press(f64::from(leave.cx()) * 1.25, 32.0, now).is_none());
        assert!(chrome.release(300.0, 32.0, now).is_none());
        // The band's empty part moves the window; the picture is not the window's.
        assert!(chrome.press(400.0, 30.0, now) == Some(Action::DragWindow));
        assert!(chrome.captures(400.0, 30.0, now));
        assert!(!chrome.captures(700.0, 500.0, now));

        // A computer that only lets itself be watched keeps the switch, and it does nothing.
        chrome.set_facts(
            Facts {
                has_picture: true,
                watch_only: true,
                ..studio()
            },
            now,
        );
        let modes = chrome.bar.modes.clone().unwrap();
        assert!(click(&mut chrome, modes.control, now).is_none());
    }

    #[test]
    fn sound_stops_with_the_picture_and_when_the_other_computer_goes_quiet() {
        let now = Instant::now();
        let mut chrome = open(now);
        let heard = Facts { sound: Standing::On, has_picture: true, controlling: true, ..studio() };
        chrome.set_facts(heard.clone(), now);
        assert!(!chrome.mutes());
        let gone: [fn(&mut Facts); 5] = [
            |facts| facts.has_picture = false,
            |facts| facts.picture_failed = true,
            |facts| facts.cant_decode = true,
            |facts| facts.silent = true,
            |facts| facts.locked = true,
        ];
        for goes in gone {
            let mut facts = heard.clone();
            goes(&mut facts);
            chrome.set_facts(facts.clone(), now);
            assert!(chrome.mutes(), "{:?}", chrome.kind);
            facts.sound = Standing::Off;
            chrome.set_facts(facts, now);
            assert!(!chrome.mutes(), "it is stopped once");
        }
    }

    #[test]
    fn the_speaker_asks_to_hear_the_other_computer_and_pressed_again_to_stop() {
        let now = Instant::now();
        let mut chrome = open(now);
        let speaker = chrome.speaker(now);
        assert_eq!((speaker.right(), speaker.y), (1120.0 - 18.4 - 8.0, 62.4 + 8.0));
        assert!(chrome.captures(f64::from(speaker.cx()) * 1.25, f64::from(speaker.cy()) * 1.25, now));
        assert!(click(&mut chrome, speaker, now) == Some(Action::Sound(true)));
        let mut facts = Facts { sound: Standing::Starting, has_picture: true, controlling: true, ..studio() };
        chrome.set_facts(facts.clone(), now);
        assert!(chrome.next_wake(now + Duration::from_secs(9)).is_some(), "it pulses until sound comes");
        assert!(click(&mut chrome, speaker, now) == Some(Action::Sound(false)));
        for (sound, wanted) in [(Standing::On, false), (Standing::Denied, true), (Standing::Unavailable, true)] {
            facts.sound = sound;
            chrome.set_facts(facts.clone(), now);
            assert!(click(&mut chrome, speaker, now) == Some(Action::Sound(wanted)));
        }
        // With no picture, or one that stands still as the link does, there is no speaker; over one that has the screen
        // it is under the band.
        facts.locked = true;
        chrome.set_facts(facts.clone(), now);
        assert!(click(&mut chrome, speaker, now).is_none());
        (facts.locked, facts.silent) = (false, true);
        chrome.set_facts(facts.clone(), now);
        assert!(!matches!(click(&mut chrome, speaker, now), Some(Action::Sound(_))));
        (facts.silent, facts.full_screen) = (false, true);
        chrome.set_facts(facts, now);
        let later = now + Duration::from_secs(1);
        assert_eq!(chrome.speaker(later).y, 8.0);
        chrome.pointer_moved(400.0, 1.0, later);
        assert_eq!(chrome.speaker(later + Duration::from_secs(1)).y, BAND + 8.0);
    }

    #[test]
    fn a_narrow_window_keeps_the_rest_in_a_menu() {
        let now = Instant::now();
        let mut chrome = open(now);
        chrome.resize(750, 600);
        chrome.set_facts(
            Facts {
                has_picture: true,
                displays: vec![(7, "Studio Display".to_owned()), (9, "Sidecar".to_owned())],
                display: Some(9),
                ..studio()
            },
            now,
        );
        let more = chrome.bar.more.unwrap();
        let (x, y) = (f64::from(more.cx()) * 1.25, f64::from(more.cy()) * 1.25);
        assert!(chrome.press(x, y, now).is_none());
        assert!(chrome.wants_keys());
        let menu = chrome.menu.as_ref().unwrap();
        assert_eq!(menu.rows.len(), 9);
        assert!(matches!(&menu.rows[2], Row::Item { ticked: true, pick: Pick::Display(9), .. }));
        assert!(menu.x + menu.lay.w <= chrome.width - MENU_EDGE + 0.5);
        // Let go on the button, the menu stays; a click on a row picks it.
        assert!(chrome.release(x, y, now).is_none());
        let menu = chrome.menu.as_ref().unwrap();
        let (top, high) = menu.lay.spans[1];
        let row = R::new(menu.x, menu.y + top, menu.lay.w, high);
        assert!(click(&mut chrome, row, now) == Some(Action::ShowDisplay(7)));
        assert!(chrome.menu.is_none());

        // A press elsewhere closes it and does nothing more.
        assert!(chrome.press(x, y, now).is_none());
        assert!(chrome.menu.is_some());
        assert!(chrome.press(200.0, 400.0, now).is_none());
        assert!(chrome.menu.is_none());
        assert!(chrome.release(200.0, 400.0, now).is_none());
        assert!(!chrome.key_escape(now));
    }

    #[test]
    fn a_password_is_handed_over_once() {
        let now = Instant::now();
        let mut chrome = open(now);
        let mut facts = Facts {
            has_picture: true,
            locked: true,
            may_unlock: true,
            ..studio()
        };
        chrome.set_facts(facts.clone(), now);
        assert!(chrome.wants_keys());
        assert!(chrome.key_return(now).is_none());
        chrome.key_text("pa\u{8}s", now);
        let lies = chrome.typed.as_ptr();
        chrome.key_text(&"x".repeat(200), now);
        (0..200).for_each(|_| chrome.key_backspace(now));
        assert_eq!(chrome.typed.as_ptr(), lies, "it moved, and left what was typed behind");
        assert!(chrome.key_return(now) == Some(Action::Unlock("pas".to_owned().into())));
        assert!(chrome.typed.is_empty());
        assert!(chrome.key_return(now).is_none());

        // While it is on its way nothing more is typed, and a miss shakes the field.
        facts.unlock = UnlockTry::Sending;
        chrome.set_facts(facts.clone(), now);
        chrome.key_text("more", now);
        assert!(chrome.typed.is_empty());
        facts.unlock = UnlockTry::Missed;
        chrome.set_facts(facts.clone(), now);
        assert!(chrome.shake.is_some());
        assert!(chrome.next_wake(now).is_some());

        // Unlocked, what was typed and not sent is forgotten.
        chrome.key_text("left", now);
        facts.locked = false;
        chrome.set_facts(facts, now);
        assert!(chrome.typed.is_empty() && chrome.live());
    }

    #[test]
    fn the_band_comes_down_over_a_picture_that_has_the_screen() {
        let now = Instant::now();
        let mut chrome = open(now);
        chrome.set_facts(
            Facts {
                has_picture: true,
                full_screen: true,
                ..studio()
            },
            now,
        );
        let later = now + Duration::from_secs(1);
        assert_eq!(chrome.bar_shown.value(later), 0.0);
        assert!(!chrome.captures(400.0, 30.0, later));
        assert_eq!(chrome.room().w, 1400.0);
        assert!(chrome.pointer_moved(400.0, 1.0, later));
        let down = later + Duration::from_secs(1);
        assert_eq!(chrome.bar_shown.value(down), 1.0);
        assert!(chrome.captures(400.0, 30.0, down));
        assert!(chrome.press(400.0, 30.0, down).is_none());
        assert!(chrome.pointer_moved(400.0, 300.0, down));
        assert_eq!(chrome.bar_shown.value(down + Duration::from_secs(1)), 0.0);
        assert!(shaken(0.0).abs() < 0.01);
        assert!((shaken(SWING) - 10.0).abs() < 0.01);
        assert_eq!(shaken(1.0), 0.0);
    }

    fn row(name: &str, open: bool) -> SideRow {
        SideRow {
            id: name.to_lowercase(),
            name: name.to_owned(),
            line: "Sharing".to_owned(),
            dot: side::Dot::Live,
            dimmed: false,
            open,
        }
    }

    /// The same window, controlling, with two computers in its list: the open one, and another.
    fn listed(now: Instant) -> Chrome {
        let mut chrome = open(now);
        chrome.set_facts(
            Facts {
                has_picture: true,
                controlling: true,
                side: Side {
                    here: "Omarchy".to_owned(),
                    shared: true,
                    rows: vec![row("Studio", true), row("Office", false)],
                    nearby: vec![row("Den", false)],
                    ..Side::default()
                },
                ..studio()
            },
            now,
        );
        chrome
    }

    /// Where a part of the list is.
    fn part(chrome: &Chrome, of: impl Fn(&side::Part) -> Option<R>) -> R {
        chrome.side_laid.parts.iter().find_map(of).unwrap()
    }

    #[test]
    fn the_list_of_computers_comes_over_the_picture() {
        let now = Instant::now();
        let mut chrome = listed(now);
        assert!(!chrome.covered() && !chrome.captures(700.0, 500.0, now));
        let toggle = chrome.bar.toggle;
        assert!(click(&mut chrome, toggle, now) == Some(Action::LookForComputers));
        assert!(chrome.covered() && chrome.wants_keys());
        assert!(chrome.captures(700.0, 500.0, now));
        assert!(chrome.next_wake(now).is_some());
        let out = now + Duration::from_secs(1);
        assert!((chrome.slide.value(out) - 1.0).abs() < 0.01);

        // The switch and the gear ask for what they are; the list stays for them.
        let switch = part(&chrome, |part| match part {
            side::Part::Here { switch, .. } => Some(*switch),
            _ => None,
        });
        assert!(click(&mut chrome, switch, out) == Some(Action::Share(false)));
        let gear = chrome.side_laid.gear;
        assert!(click(&mut chrome, gear, out) == Some(Action::Settings));
        assert!(chrome.covered());
        // The open computer is here already: picked, the list only goes.
        let studio = part(&chrome, |part| match part {
            side::Part::Mac { r, at: 0 } => Some(*r),
            _ => None,
        });
        assert!(click(&mut chrome, studio, out).is_none());
        assert!(!chrome.covered());

        // A press beside the list puts it away and does nothing more; so does Escape, and the toggle.
        assert!(click(&mut chrome, toggle, out).is_some());
        assert!(chrome.press(875.0, 625.0, out).is_none());
        assert!(!chrome.covered());
        assert!(chrome.release(875.0, 625.0, out).is_none());
        assert!(click(&mut chrome, toggle, out).is_some());
        assert!(chrome.key_escape(out) && !chrome.covered());
        assert!(!chrome.key_escape(out));
        assert!(click(&mut chrome, toggle, out).is_some());
        assert!(click(&mut chrome, toggle, out).is_none());
        assert!(!chrome.covered());
        // Control pressed on the band takes the picture back with it.
        assert!(click(&mut chrome, toggle, out).is_some());
        let modes = chrome.bar.modes.clone().unwrap();
        assert!(click(&mut chrome, modes.control, out) == Some(Action::Control));
        assert!(!chrome.covered());
    }

    #[test]
    fn what_became_of_files_goes_by_itself_and_then_nothing_wakes_the_window() {
        let began = Instant::now();
        let mut chrome = open(began);
        chrome.set_facts(Facts { has_picture: true, focused: true, ..studio() }, began);
        let later = began + Duration::from_secs(20);
        let end = End::Failed(FileFailure::Cancelled);
        let (name, purpose, stage) = ("a".to_owned(), FilePurpose::Dropped, Stage::Ended(end));
        let report = Report { name, count: 1, purpose, bytes: 1, stage };
        chrome.sync(later);
        chrome.show_files(Files::Sent(report), later);
        let mut now = later;
        let mut looks = 0;
        // As the window does: it draws at each wake.
        while let Some(wake) = chrome.next_wake(now) {
            now = now.max(wake) + Duration::from_millis(1);
            chrome.sync(now);
            chrome.last_apply = now;
            looks += 1;
            assert!(looks < 200);
        }
        assert!(chrome.files.fade.value(now) < 0.001 && now - later > files::HOLD);
    }

    #[test]
    fn of_files_going_and_coming_at_once_those_that_began_last_show_and_then_the_others_again() {
        use crate::files::bring;
        let now = Instant::now();
        let mut chrome = open(now);
        chrome.set_facts(Facts { has_picture: true, focused: true, ..studio() }, now);
        let sent = |stage| {
            let (name, purpose) = ("a".to_owned(), FilePurpose::Dropped);
            Files::Sent(Report { name, count: 1, purpose, bytes: 9, stage })
        };
        let brought = |stage| {
            let (purpose, name) = (FilePurpose::PastedFiles, "b".to_owned());
            Files::Brought(bring::Report { offer: bring::Offer { id: 1, purpose, items: 1, bytes: 9, name }, stage })
        };
        let line = |chrome: &Chrome| {
            let shows = chrome.files.fade.target() > 0.5;
            let card = chrome.files.card("Studio", now + files::HOLD * 9);
            card.filter(|_| shows).map(|card| card.line().to_owned())
        };
        chrome.show_files(sent(Stage::Going(0)), now);
        chrome.show_files(brought(bring::Stage::Asking), now);
        chrome.show_files(sent(Stage::Going(50)), now);
        assert_eq!(line(&chrome).as_deref(), Some("Bring b here?"));
        chrome.show_files(brought(bring::Stage::PutAway), now);
        chrome.sync(now);
        assert_eq!(line(&chrome).as_deref(), Some("Sending a to Studio…"));

        // One that ends under the other is told of once that is over, and then nothing comes back.
        chrome.show_files(brought(bring::Stage::Coming(3)), now);
        chrome.show_files(sent(Stage::Ended(End::Cut)), now);
        chrome.show_files(brought(bring::Stage::Ended(bring::End::Copied)), now);
        assert_eq!(line(&chrome).as_deref(), Some("Copied from Studio. You can paste it here."));
        let after = now + files::HOLD;
        chrome.sync(after);
        assert_eq!(line(&chrome).as_deref(), Some("The connection dropped. a wasn't sent."));
        chrome.sync(after + files::HOLD);
        assert_eq!(line(&chrome), None);
    }

    #[test]
    fn files_are_taken_only_over_a_picture_that_can_be_controlled() {
        let now = Instant::now();
        let shown = || Facts { has_picture: true, ..studio() };
        let takes = |facts| {
            let mut chrome = open(now);
            chrome.set_facts(facts, now);
            chrome.takes_drops()
        };
        // Also while it is only watched: letting go takes control.
        assert!(takes(shown()) && takes(Facts { controlling: true, ..shown() }));
        for facts in [
            Facts { has_picture: false, ..shown() },
            Facts { locked: true, ..shown() },
            Facts { silent: true, ..shown() },
            Facts { watch_only: true, ..shown() },
            Facts { accessibility_off: true, ..shown() },
        ] {
            assert!(!takes(facts));
        }
        let mut chrome = open(now);
        chrome.side_out = true;
        assert!(!chrome.takes_drops());
    }

    #[test]
    fn another_computer_is_asked_for_before_this_one_is_left() {
        let now = Instant::now();
        let mut chrome = listed(now);
        let toggle = chrome.bar.toggle;
        let office = |chrome: &Chrome| {
            part(chrome, |part| match part {
                side::Part::Mac { r, at: 1 } => Some(*r),
                _ => None,
            })
        };
        // Picked, the other computer is asked about, and the open one is only watched meanwhile.
        assert!(click(&mut chrome, toggle, now).is_some());
        let at = office(&chrome);
        assert!(click(&mut chrome, at, now) == Some(Action::Watch));
        assert!(!chrome.side_out && chrome.covered());
        let ask = chrome.asked.clone().unwrap();
        assert_eq!(ask.title.concat(), "Leave Studio for Office?");
        // A press on the question itself keeps it; staying answers it, and so does Escape.
        assert!(chrome.press(f64::from(ask.r.cx()) * 1.25, f64::from(ask.r.y + 30.0) * 1.25, now).is_none());
        assert!(chrome.release(f64::from(ask.r.cx()) * 1.25, f64::from(ask.r.y + 30.0) * 1.25, now).is_none());
        assert!(chrome.covered());
        assert!(click(&mut chrome, ask.stay_at, now).is_none());
        assert!(!chrome.covered());

        assert!(click(&mut chrome, toggle, now).is_some());
        assert!(click(&mut chrome, at, now) == Some(Action::Watch));
        assert!(chrome.key_escape(now) && !chrome.covered());
        // Leaving is answered by its button or by Return, with what the other computer is picked by.
        assert!(click(&mut chrome, toggle, now).is_some());
        assert!(click(&mut chrome, at, now) == Some(Action::Watch));
        assert!(click(&mut chrome, ask.go_at, now) == Some(Action::Switch("office".to_owned())));
        assert!(!chrome.covered());
        assert!(click(&mut chrome, toggle, now).is_some());
        assert!(click(&mut chrome, at, now) == Some(Action::Watch));
        assert!(chrome.key_return(now) == Some(Action::Switch("office".to_owned())));

        // A computer that isn't paired is asked about as well, and so is pairing.
        assert!(click(&mut chrome, toggle, now).is_some());
        let den = part(&chrome, |part| match part {
            side::Part::Near { button, .. } => Some(*button),
            _ => None,
        });
        assert!(click(&mut chrome, den, now) == Some(Action::Watch));
        assert!(chrome.key_return(now) == Some(Action::Switch("den".to_owned())));
        assert!(click(&mut chrome, toggle, now).is_some());
        let pair = part(&chrome, |part| match part {
            side::Part::Pair { r } => Some(*r),
            _ => None,
        });
        assert!(click(&mut chrome, pair, now) == Some(Action::Watch));
        let ask = chrome.asked.clone().unwrap();
        assert_eq!(ask.title.concat().replace(' ', ""), "LeaveStudiotopairanothercomputer?");
        // The toggle brings the list back in the question's place.
        assert!(click(&mut chrome, toggle, now) == Some(Action::LookForComputers));
        assert!(chrome.side_out && chrome.picked.is_none());
        assert!(click(&mut chrome, pair, now) == Some(Action::Watch));
        assert!(click(&mut chrome, ask.go_at, now) == Some(Action::LeaveToPair));
    }
}
