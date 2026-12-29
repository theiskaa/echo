//! The list of computers that comes over the picture from the window's side, and the question asked before
//! another of them takes the open one's place.

use super::notes::Sheet;
use super::tone::Tone;
use super::{
    ACCENT, BAND, CALLOUT, CAPTION, FILL, FILL_PRESSED, GROUND, HEADLINE, Hit, PRIMARY, R, SECONDARY, SEGMENT, SMALL,
    TERTIARY,
};
use crate::found::Found;
use crate::paint::{self, Fonts, Glyph, Ink, Painter, Type, Weight};

/// What a computer or a device is drawn as.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Machine {
    #[default]
    Laptop,
    Desktop,
    /// A computer that is a box on a desk.
    Box,
    Phone,
    Tablet,
}

impl Machine {
    /// What a computer's name tells of it.
    pub fn of(name: &str) -> Self {
        let name = name.to_lowercase();
        if name.contains("imac") || name.contains("desktop") {
            Machine::Desktop
        } else if ["mini", "studio", "mac pro"].iter().any(|word| name.contains(word)) {
            Machine::Box
        } else {
            Machine::Laptop
        }
    }

    /// What a device that uses this computer is: by the kind it gave, or else by its name.
    pub fn of_device(kind: Option<&str>, name: &str) -> Self {
        let lower = name.to_lowercase();
        match kind.map(str::to_lowercase).as_deref() {
            Some("iphone") => Machine::Phone,
            Some("ipad") => Machine::Tablet,
            Some(_) => Self::of(name),
            None if lower.contains("phone") => Machine::Phone,
            None if lower.contains("ipad") || lower.contains("tablet") => Machine::Tablet,
            None => Self::of(name),
        }
    }

    /// Its glyph, and how much larger than drawn it stands in a tile.
    fn glyph(self) -> (Glyph, f32) {
        match self {
            Machine::Laptop => (Glyph::Laptop, 18.5 / 18.0),
            Machine::Desktop => (Glyph::Desktop, 1.0),
            Machine::Box => (Glyph::Box, 1.0),
            Machine::Phone => (Glyph::Phone, 8.5 / 9.0),
            Machine::Tablet => (Glyph::Tablet, 1.0),
        }
    }
}

/// The dot before what a computer is doing.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Dot {
    #[default]
    None,
    Live,
    Waiting,
}

/// A computer in the list.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SideRow {
    /// What it is picked by: its key, or its address where it has none yet.
    pub id: String,
    pub name: String,
    pub line: String,
    pub dot: Dot,
    /// Out of reach.
    pub dimmed: bool,
    /// The one this window shows.
    pub open: bool,
}

impl SideRow {
    /// A computer as a look found it: `looking` while the look still goes, `open` for the one that is shown.
    pub fn of(found: &Found, looking: bool, open: bool) -> Self {
        let (line, dot, dimmed) = if found.other_key {
            ("Not the computer you paired", Dot::Waiting, false)
        } else if found.sharing == Some(true) {
            ("Sharing", Dot::Live, false)
        } else if found.sharing.is_none() && looking {
            ("Looking…", Dot::None, false)
        } else {
            ("Not answering", Dot::None, true)
        };
        Self {
            id: found.key.clone().unwrap_or_else(|| found.address.clone()),
            name: found.name.clone(),
            line: line.to_owned(),
            dot,
            dimmed: dimmed && !open,
            open,
        }
    }
}

/// The device that uses this computer.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Guest {
    pub name: String,
    pub machine: Machine,
    /// Whether it hears this computer.
    pub hears: bool,
}

/// What the list shows.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Side {
    /// This computer: its name, whether it folds, and whether it is shared.
    pub here: String,
    pub laptop: bool,
    pub shared: bool,
    /// What the switch was asked for, until sharing is that.
    pub turning: Option<bool>,
    pub guest: Option<Guest>,
    /// Whether computers are being looked for now.
    pub looking: bool,
    /// The computers paired with this one, and those found that are not.
    pub rows: Vec<SideRow>,
    pub nearby: Vec<SideRow>,
}

pub(super) const WIDTH: f32 = 236.0;
/// The room beside the list for its shadow.
pub(super) const SHADOW: f32 = 28.0;
/// From the list's edge to a row, and from a row's edge to what is in it.
const INSET: f32 = 10.0;
const ROW: f32 = 44.0;
const GAP: f32 = 2.0;
const TILE: f32 = 28.0;
/// From a tile to the words after it.
const TILE_GAP: f32 = 10.0;
/// The room under the list for the gear.
const FOOT: f32 = 40.0;
const SWITCH: (f32, f32) = (44.0, 20.0);
const KNOB: (f32, f32) = (26.0, 16.0);
/// How far round the switch a click still reaches it.
const SWITCH_REACH: f32 = 6.0;
const BUTTON: f32 = 24.0;
const BUTTON_PADDING: f32 = 12.0;
/// From a row's words to the control after them.
const LABEL_GAP: f32 = 8.0;
const DOT: f32 = 6.0;
const DOT_GAP: f32 = 5.0;

const NAME: Type = Type::new(13.0, Weight::Medium);
const HEADING: Type = Type::new(11.0, Weight::Semibold);

const SELECTION: Ink = Ink::white(0.12);
const SELECTION_STROKE: Ink = Ink::white(0.06);
const ROW_HOVER: Ink = Ink::white(0.035);
const PRESSED: Ink = Ink::white(0.16);
const GLYPH_HOVER: Ink = Ink::white(0.08);
const BUTTON_STROKE: Ink = Ink::white(0.08);
const SWITCH_OFF: Ink = Ink::rgb(0x464647);
const GEAR: Ink = Ink::rgb(0xaeaeb2);

const HERE: &str = "This Computer";
const YOURS: &str = "Your Computers";
const NEARBY: &str = "Nearby, not paired";
const LOOKING: &str = "Looking for computers…";
const PAIR_ROW: &str = "Pair…";
const PAIR: &str = "Pair";
const STOP: &str = "Stop";

/// One thing in the list, and where it is.
#[derive(Clone, Debug, PartialEq)]
pub(super) enum Part {
    /// What the rows under it are, and the middle of its line.
    Heading { cy: f32, words: &'static str },
    Here { r: R, switch: R },
    Guest { r: R, stop: R },
    Looking { r: R },
    Mac { r: R, at: usize },
    Pair { r: R },
    Near { r: R, at: usize, button: R },
}

/// The list laid out for a window so high.
#[derive(Clone, Debug, Default, PartialEq)]
pub(super) struct Laid {
    pub parts: Vec<Part>,
    pub gear: R,
    /// How many of the parts stay as the list is scrolled: the first ones.
    fixed: usize,
    /// Between which heights the others show, and how far they scroll.
    rows: (f32, f32),
    pub most: f32,
}

impl Laid {
    pub(super) fn hit(&self, x: f32, y: f32) -> Option<Hit> {
        if self.gear.contains(x, y) {
            return Some(Hit::Gear);
        }
        let shown = if (self.rows.0..self.rows.1).contains(&y) { self.parts.len() } else { self.fixed };
        self.parts.iter().take(shown).find_map(|part| match part {
            Part::Here { switch, .. } => R::new(
                switch.x - SWITCH_REACH,
                switch.y - SWITCH_REACH,
                switch.w + SWITCH_REACH * 2.0,
                switch.h + SWITCH_REACH * 2.0,
            )
            .contains(x, y)
            .then_some(Hit::Share),
            Part::Guest { stop, .. } => stop.contains(x, y).then_some(Hit::StopGuest),
            Part::Mac { r, at } => r.contains(x, y).then_some(Hit::Mac(*at)),
            Part::Pair { r } => r.contains(x, y).then_some(Hit::PairRow),
            Part::Near { r, at, .. } => r.contains(x, y).then_some(Hit::Near(*at)),
            Part::Heading { .. } | Part::Looking { .. } => None,
        })
    }
}

/// A heading that starts at `y`: the first stands closer to what is above it. Returns it and where it ends.
fn heading(y: f32, first: bool, words: &'static str) -> (Part, f32) {
    let lead = if first { 4.0 } else { 14.0 };
    (
        Part::Heading {
            cy: y + lead + 7.0,
            words,
        },
        y + lead + 14.0 + 6.0,
    )
}

/// Lays the list out in a window so high, with its rows scrolled so far down.
pub(super) fn lay(fonts: &Fonts, side: &Side, height: f32, scroll: f32) -> Laid {
    let row = |y: f32| R::new(INSET, y, WIDTH - INSET * 2.0, ROW);
    let button = |words: &str, r: R| {
        let w = fonts.measure(CALLOUT, words).ceil() + BUTTON_PADDING * 2.0;
        R::new(r.right() - INSET - w, r.cy() - BUTTON / 2.0, w, BUTTON)
    };
    let mut parts = Vec::new();

    let (part, mut y) = heading(BAND, true, HERE);
    parts.push(part);
    y += GAP;
    let r = row(y);
    parts.push(Part::Here {
        r,
        switch: R::new(r.right() - INSET - SWITCH.0, r.cy() - SWITCH.1 / 2.0, SWITCH.0, SWITCH.1),
    });
    y += ROW + GAP;
    if side.guest.is_some() {
        let r = row(y);
        parts.push(Part::Guest { r, stop: button(STOP, r) });
        y += ROW + GAP;
    }
    let (part, end) = heading(y, false, YOURS);
    parts.push(part);

    // The rows: they show between here and the gear, and scroll where there are more.
    let shown = (end, (height - FOOT).max(end));
    let fixed = parts.len();
    y = end + GAP;
    if side.looking && side.rows.is_empty() {
        parts.push(Part::Looking { r: row(y) });
        y += ROW + GAP;
    }
    for at in 0..side.rows.len() {
        parts.push(Part::Mac { r: row(y), at });
        y += ROW + GAP;
    }
    parts.push(Part::Pair { r: row(y) });
    y += ROW + GAP;
    if !side.nearby.is_empty() {
        let (part, end) = heading(y, false, NEARBY);
        parts.push(part);
        y = end + GAP;
        for at in 0..side.nearby.len() {
            let r = row(y);
            parts.push(Part::Near { r, at, button: button(PAIR, r) });
            y += ROW + GAP;
        }
    }
    let most = (y - shown.1).max(0.0);
    let up = scroll.clamp(0.0, most);
    for part in &mut parts[fixed..] {
        match part {
            Part::Heading { cy, .. } => *cy -= up,
            Part::Near { r, button, .. } => (r.y, button.y) = (r.y - up, button.y - up),
            Part::Looking { r } | Part::Mac { r, .. } | Part::Pair { r } => r.y -= up,
            Part::Here { .. } | Part::Guest { .. } => {}
        }
    }
    Laid { parts, gear: R::new(14.0, height - FOOT, TILE, TILE), fixed, rows: shown, most }
}

/// How the list looks now.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Look<'a> {
    pub tone: Tone,
    /// What the open computer is doing, as the band says it, and the colour of its dot.
    pub words: &'a str,
    pub dot: Ink,
    pub hover: Option<Hit>,
    pub pressed: Option<Hit>,
}

/// A computer or a device in a row.
struct Label<'a> {
    machine: Machine,
    name: &'a str,
    line: &'a str,
    dot: Option<Ink>,
    dimmed: bool,
    /// Drawn in the colour of control: the device that uses this computer.
    lit: Option<Tone>,
}

/// A tile at a row's start, then a name over what state it is in. The words end at `right`.
fn label(p: &mut Painter, fonts: &Fonts, r: R, right: f32, label: &Label) {
    let (cx, cy) = (r.x + INSET + TILE / 2.0, r.cy());
    let (glyph, zoom) = label.machine.glyph();
    let (ground, ink) = match label.lit {
        Some(tone) => (tone.fill, tone.ink),
        None if label.dimmed => (FILL, TERTIARY),
        None => (FILL, PRIMARY),
    };
    p.fill(paint::circle(cx, cy, TILE / 2.0), ground);
    p.glyph(glyph, cx, cy, ink, zoom);

    let x = r.x + INSET + TILE + TILE_GAP;
    let room = (right - x).max(0.0);
    let name = fonts.elide(NAME, label.name, room);
    let ink = if label.dimmed { SECONDARY } else { PRIMARY };
    if label.line.is_empty() {
        p.text(fonts, NAME, &name, x, cy, ink);
        return;
    }
    p.text(fonts, NAME, &name, x, cy - 7.5, ink);
    let cy = cy + 8.5;
    let lead = match label.dot {
        Some(dot) => {
            p.fill(paint::circle(x + DOT / 2.0, cy, DOT / 2.0), dot);
            DOT + DOT_GAP
        }
        None => 0.0,
    };
    let line = fonts.elide(CAPTION, label.line, (room - lead).max(0.0));
    p.text(fonts, CAPTION, &line, x + lead, cy, SECONDARY);
}

/// What a row stands on: its ground while it is the open one, and a wash under the pointer.
fn ground(p: &mut Painter, r: R, chosen: bool, hover: bool, pressed: bool) {
    if chosen {
        let line = p.hairline();
        p.fill(paint::capsule(r.x, r.y, r.w, r.h), SELECTION);
        p.stroke(
            paint::capsule(r.x + line / 2.0, r.y + line / 2.0, r.w - line, r.h - line),
            SELECTION_STROKE,
            line,
        );
    } else if pressed {
        p.fill(paint::capsule(r.x, r.y, r.w, r.h), PRESSED);
    } else if hover {
        p.fill(paint::capsule(r.x, r.y, r.w, r.h), ROW_HOVER);
    }
}

/// A small button in a row.
fn button(p: &mut Painter, fonts: &Fonts, r: R, words: &str, pressed: bool) {
    let line = p.hairline();
    p.fill(paint::capsule(r.x, r.y, r.w, r.h), SEGMENT);
    p.stroke(
        paint::capsule(r.x + line / 2.0, r.y + line / 2.0, r.w - line, r.h - line),
        BUTTON_STROKE,
        line,
    );
    if pressed {
        p.fill(paint::capsule(r.x, r.y, r.w, r.h), FILL_PRESSED);
    }
    p.text_centred(fonts, CALLOUT, words, r.cx(), r.cy(), PRIMARY);
}

/// Echo's mark, so high: a disc, and behind it a ring that keeps clear of the disc. It is drawn in a square of
/// a hundred, of which it takes 46 in height.
fn mark(p: &mut Painter, cx: f32, cy: f32, high: f32, ink: Ink) {
    let unit = high / 46.0;
    let at = |x: f32| cx + (x - 50.0) * unit;
    p.stroke(paint::circle(at(61.0), cy, 18.75 * unit), ink, 6.5 * unit);
    // The list's ground is one colour, so the room round the disc is cleared by painting it.
    p.fill(paint::circle(at(39.0), cy, 27.0 * unit), GROUND);
    p.fill(paint::circle(at(39.0), cy, 22.0 * unit), ink);
}

/// The list, on a layer as wide as it and its shadow, and as high as the window.
pub(super) fn paint(
    fonts: &Fonts,
    scale: f32,
    side: &Side,
    laid: &Laid,
    look: &Look,
    height: f32,
) -> Option<Painter> {
    let mut painter = Painter::new(WIDTH + SHADOW, height, scale)?;
    let p = &mut painter;
    p.shadow(0.0, 14.0, WIDTH, height, 0.0, SHADOW, Ink::black(0.5));
    p.rect(0.0, 0.0, WIDTH, height, GROUND);

    // The rows that scroll first, then the ground over what of them is past the list's ends, and the rest on it.
    let (still, moving) = laid.parts.split_at(laid.fixed);
    for (at, part) in moving.iter().chain(still).enumerate() {
        if at == moving.len() {
            p.rect(0.0, 0.0, WIDTH, laid.rows.0, GROUND);
            p.rect(0.0, laid.rows.1, WIDTH, height - laid.rows.1, GROUND);
        }
        match part {
            Part::Heading { cy, words } => {
                p.text(fonts, HEADING, words, INSET * 2.0, *cy, SECONDARY);
            }
            Part::Here { r, switch } => {
                label(
                    p,
                    fonts,
                    *r,
                    switch.x - LABEL_GAP,
                    &Label {
                        machine: if side.laptop { Machine::Laptop } else { Machine::Desktop },
                        name: &side.here,
                        line: if side.shared { "Sharing is on" } else { "Not shared" },
                        dot: None,
                        dimmed: false,
                        lit: None,
                    },
                );
                let on = side.turning.unwrap_or(side.shared);
                p.fill(
                    paint::capsule(switch.x, switch.y, switch.w, switch.h),
                    if on { ACCENT } else { SWITCH_OFF },
                );
                let edge = (switch.h - KNOB.1) / 2.0;
                let x = if on { switch.right() - KNOB.0 - edge } else { switch.x + edge };
                p.fill(
                    paint::rounded(x, switch.y + edge, KNOB.0, KNOB.1, KNOB.1 / 2.0),
                    Ink::white(1.0),
                );
            }
            Part::Guest { r, stop } => {
                if let Some(guest) = &side.guest {
                    label(
                        p,
                        fonts,
                        *r,
                        stop.x - LABEL_GAP,
                        &Label {
                            machine: guest.machine,
                            name: &guest.name,
                            line: if guest.hears { "Controlling, with sound" } else { "Controlling" },
                            dot: None,
                            dimmed: false,
                            lit: Some(look.tone),
                        },
                    );
                }
                button(p, fonts, *stop, STOP, look.pressed == Some(Hit::StopGuest));
            }
            Part::Looking { r } => {
                mark(p, r.x + INSET + TILE / 2.0, r.cy(), 13.0, SECONDARY);
                p.text(fonts, SMALL, LOOKING, r.x + INSET + TILE + TILE_GAP, r.cy(), SECONDARY);
            }
            Part::Mac { r, at } => {
                let Some(mac) = side.rows.get(*at) else { continue };
                let hit = Some(Hit::Mac(*at));
                ground(p, *r, mac.open, look.hover == hit, look.pressed == hit);
                let (line, dot) = if mac.open {
                    (look.words, Some(look.dot))
                } else {
                    (mac.line.as_str(), dot_ink(mac.dot))
                };
                label(
                    p,
                    fonts,
                    *r,
                    r.right() - INSET,
                    &Label {
                        machine: Machine::of(&mac.name),
                        name: &mac.name,
                        line,
                        dot,
                        dimmed: mac.dimmed,
                        lit: None,
                    },
                );
            }
            Part::Pair { r } => {
                let hit = Some(Hit::PairRow);
                ground(p, *r, false, look.hover == hit, look.pressed == hit);
                let (cx, cy) = (r.x + INSET + TILE / 2.0, r.cy());
                p.dashed(paint::circle(cx, cy, TILE / 2.0 - 0.6), SECONDARY, 1.2, 3.0, 2.0);
                p.glyph(Glyph::Link, cx, cy, SECONDARY, 13.5 / 15.0);
                p.text(fonts, NAME, PAIR_ROW, r.x + INSET + TILE + TILE_GAP, cy, SECONDARY);
            }
            Part::Near { r, at, button: pair } => {
                let Some(mac) = side.nearby.get(*at) else { continue };
                let hit = Some(Hit::Near(*at));
                ground(p, *r, false, look.hover == hit, false);
                label(
                    p,
                    fonts,
                    *r,
                    pair.x - LABEL_GAP,
                    &Label {
                        machine: Machine::of(&mac.name),
                        name: &mac.name,
                        line: &mac.line,
                        dot: dot_ink(mac.dot),
                        dimmed: false,
                        lit: None,
                    },
                );
                button(p, fonts, *pair, PAIR, look.pressed == hit);
            }
        }
    }

    let gear = laid.gear;
    let wash = if look.pressed == Some(Hit::Gear) {
        Some(PRESSED)
    } else if look.hover == Some(Hit::Gear) {
        Some(GLYPH_HOVER)
    } else {
        None
    };
    if let Some(wash) = wash {
        p.fill(paint::circle(gear.cx(), gear.cy(), gear.w / 2.0), wash);
    }
    p.glyph(Glyph::Gear, gear.cx(), gear.cy(), GEAR, 16.0 / 15.0);
    Some(painter)
}

fn dot_ink(dot: Dot) -> Option<Ink> {
    match dot {
        Dot::None => None,
        Dot::Live => Some(super::LIVE),
        Dot::Waiting => Some(super::WAITING),
    }
}

/// What was picked from the list while another computer is open.
#[derive(Clone, Debug, PartialEq)]
pub(super) enum Picked {
    Mac { id: String, name: String },
    /// The row that pairs.
    Pair,
}

const ASK_WIDTH: f32 = 320.0;
const ASK_PADDING: f32 = 20.0;
const ASK_GAP: f32 = 12.0;
const ASK_RADIUS: f32 = 22.0;
const ASK_BUTTON: f32 = 28.0;
const ASK_BUTTON_GAP: f32 = 8.0;
/// From the card's top to the question, and from the card's edge at the nearest.
const ASK_TOP: f32 = 70.0;
const ASK_EDGE: f32 = 8.0;
/// How high a line of the question is, and of what stands under it.
const ASK_TITLE_LINE: f32 = 19.0;
const ASK_DETAIL_LINE: (f32, f32) = (15.0, 16.0);
/// The room round the question for its shadow.
const ASK_MARGIN: f32 = 32.0;
const ASK_FACE: Ink = Ink::rgb(0x272728);
const ASK_STROKE: Ink = Ink::white(0.14);

const ASK_TITLE: Type = Type::new(15.0, Weight::Semibold);
const STAY_WORDS: Type = Type::new(13.0, Weight::Medium);

const STAY: &str = "Stay";

/// The question laid out: what it says, and where it and its answers stand in the window.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Ask {
    pub title: Vec<String>,
    pub detail: Vec<String>,
    /// The answer that leaves.
    pub go: &'static str,
    pub r: R,
    pub stay_at: R,
    pub go_at: R,
}

impl Ask {
    pub(super) fn hit(&self, x: f32, y: f32) -> Option<Hit> {
        if self.stay_at.contains(x, y) {
            Some(Hit::Stay)
        } else if self.go_at.contains(x, y) {
            Some(Hit::Go)
        } else {
            None
        }
    }
}

/// Lays the question out over a card: whether to leave the open computer for what was picked.
pub(super) fn ask(fonts: &Fonts, scale: f32, card: R, open: &str, picked: &Picked) -> Ask {
    let snap = |v: f32| (v * scale).round() / scale;
    let (title, go) = match picked {
        Picked::Mac { name, .. } => (format!("Leave {open} for {name}?"), "Switch"),
        Picked::Pair => (format!("Leave {open} to pair another computer?"), "Leave"),
    };
    let detail = format!("One computer at a time: {open} is told you left.");
    let w = snap(ASK_WIDTH.min(card.w - ASK_EDGE * 2.0).max(ASK_PADDING * 4.0));
    let inner = w - ASK_PADDING * 2.0;
    let mut title = fonts.balanced(ASK_TITLE, &title, inner);
    if title.is_empty() {
        title.push(String::new());
    }
    let mut detail = fonts.wrap(SMALL, &detail, inner);
    if detail.is_empty() {
        detail.push(String::new());
    }
    let words = title.len() as f32 * ASK_TITLE_LINE
        + ASK_GAP
        + ASK_DETAIL_LINE.0
        + (detail.len() - 1) as f32 * ASK_DETAIL_LINE.1;
    let h = snap(ASK_PADDING * 2.0 + words + ASK_GAP + ASK_BUTTON);
    let x = snap(card.cx() - w / 2.0);
    let y = snap(card.y + (card.h - h - ASK_EDGE).max(ASK_EDGE).min(ASK_TOP));
    let button = (inner - ASK_BUTTON_GAP) / 2.0;
    let top = y + h - ASK_PADDING - ASK_BUTTON;
    Ask {
        title,
        detail,
        go,
        r: R::new(x, y, w, h),
        stay_at: R::new(x + ASK_PADDING, top, button, ASK_BUTTON),
        go_at: R::new(x + ASK_PADDING + button + ASK_BUTTON_GAP, top, button, ASK_BUTTON),
    }
}

/// The question, on a sheet of its own.
pub(super) fn ask_sheet(fonts: &Fonts, scale: f32, ask: &Ask, pressed: Option<Hit>) -> Option<Sheet> {
    let mut sheet = Sheet::new(ask.r.w, ask.r.h, ASK_MARGIN, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    let line = p.hairline();
    p.shadow(m, m + 6.0, w, h, ASK_RADIUS, 24.0, Ink::black(0.5));
    p.fill(paint::rounded(m, m, w, h, ASK_RADIUS), ASK_FACE);
    p.stroke(
        paint::rounded(m + line / 2.0, m + line / 2.0, w - line, h - line, ASK_RADIUS - line / 2.0),
        ASK_STROKE,
        line,
    );
    let cx = m + w / 2.0;
    let mut y = m + ASK_PADDING;
    for words in &ask.title {
        p.text_centred(fonts, ASK_TITLE, words, cx, y + ASK_TITLE_LINE / 2.0, PRIMARY);
        y += ASK_TITLE_LINE;
    }
    y += ASK_GAP;
    for words in &ask.detail {
        p.text_centred(fonts, SMALL, words, cx, y + ASK_DETAIL_LINE.0 / 2.0, SECONDARY);
        y += ASK_DETAIL_LINE.1;
    }
    // The answers stand in the window's points: on the sheet they are that far from its corner.
    let on_sheet = |r: R| R::new(r.x - ask.r.x + m, r.y - ask.r.y + m, r.w, r.h);
    let stay = on_sheet(ask.stay_at);
    let fill = if pressed == Some(Hit::Stay) { FILL_PRESSED } else { FILL };
    p.fill(paint::capsule(stay.x, stay.y, stay.w, stay.h), fill);
    p.text_centred(fonts, STAY_WORDS, STAY, stay.cx(), stay.cy(), PRIMARY);
    let go = on_sheet(ask.go_at);
    let held = if pressed == Some(Hit::Go) { 0.28 } else { 0.18 };
    p.fill(paint::capsule(go.x, go.y, go.w, go.h), ACCENT.faded(held));
    p.text_centred(fonts, HEADLINE, ask.go, go.cx(), go.cy(), ACCENT);
    Some(sheet)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn found(name: &str, key: Option<&str>, sharing: Option<bool>) -> Found {
        Found {
            name: name.to_owned(),
            address: format!("{}.local", name.to_lowercase()),
            dial: None,
            route: None,
            key: key.map(str::to_owned),
            paired: key.is_some(),
            sharing,
            other_key: false,
            opened: None,
        }
    }

    #[test]
    fn a_row_says_what_a_look_found() {
        let studio = SideRow::of(&found("Studio", Some("ab12"), Some(true)), false, false);
        assert_eq!((studio.id.as_str(), studio.line.as_str(), studio.dot), ("ab12", "Sharing", Dot::Live));
        assert!(!studio.dimmed);
        // Not heard from yet, it is still looked for; with the look over, it is out of reach.
        let office = found("Office", Some("cd34"), None);
        assert_eq!(SideRow::of(&office, true, false).line, "Looking…");
        let gone = SideRow::of(&office, false, false);
        assert_eq!((gone.line.as_str(), gone.dimmed), ("Not answering", true));
        assert!(!SideRow::of(&office, false, true).dimmed);
        let mut other = found("Office", Some("cd34"), Some(true));
        other.other_key = true;
        assert_eq!(SideRow::of(&other, false, false).dot, Dot::Waiting);
        // One that isn't paired is picked by where it is.
        assert_eq!(SideRow::of(&found("Den", None, Some(true)), false, false).id, "den.local");

        assert_eq!(Machine::of("Maya's iMac"), Machine::Desktop);
        assert_eq!(Machine::of("Mac mini"), Machine::Box);
        assert_eq!(Machine::of("Omarchy"), Machine::Laptop);
        assert_eq!(Machine::of_device(Some("iPhone"), "Maya"), Machine::Phone);
        assert_eq!(Machine::of_device(None, "Maya's iPad"), Machine::Tablet);
        assert_eq!(Machine::of_device(Some("mac"), "Studio"), Machine::Box);
    }

    #[test]
    fn the_list_is_laid_out_as_the_mac_lays_it() {
        let fonts = Fonts::load();
        let row = |name: &str, open: bool| SideRow {
            id: name.to_lowercase(),
            name: name.to_owned(),
            line: "Sharing".to_owned(),
            dot: Dot::Live,
            dimmed: false,
            open,
        };
        let mut side = Side {
            here: "Omarchy".to_owned(),
            shared: true,
            rows: vec![row("Studio", true), row("Office", false)],
            ..Side::default()
        };
        let laid = lay(&fonts, &side, 728.0, 0.0);
        assert_eq!(laid.parts[0], Part::Heading { cy: 63.0, words: HERE });
        assert!(matches!(&laid.parts[1], Part::Here { r, switch }
            if *r == R::new(10.0, 78.0, 216.0, 44.0) && *switch == R::new(172.0, 90.0, 44.0, 20.0)));
        assert_eq!(laid.parts[2], Part::Heading { cy: 145.0, words: YOURS });
        assert_eq!(laid.parts[3], Part::Mac { r: R::new(10.0, 160.0, 216.0, 44.0), at: 0 });
        assert_eq!(laid.parts[5], Part::Pair { r: R::new(10.0, 252.0, 216.0, 44.0) });
        assert_eq!(laid.gear, R::new(14.0, 688.0, 28.0, 28.0));
        assert_eq!(laid.hit(100.0, 230.0), Some(Hit::Mac(1)));
        assert_eq!(laid.hit(168.0, 86.0), Some(Hit::Share));
        assert_eq!(laid.hit(100.0, 100.0), None);
        assert_eq!(laid.hit(28.0, 702.0), Some(Hit::Gear));

        // A device that uses this computer has a row of its own, and the rest stands lower by it.
        side.guest = Some(Guest {
            name: "iPhone".to_owned(),
            machine: Machine::Phone,
            hears: false,
        });
        side.nearby = vec![row("Den", false)];
        let laid = lay(&fonts, &side, 728.0, 0.0);
        assert!(matches!(&laid.parts[2], Part::Guest { r, .. } if r.y == 124.0));
        assert_eq!(laid.parts[4], Part::Mac { r: R::new(10.0, 206.0, 216.0, 44.0), at: 0 });
        assert!(matches!(laid.parts.last(), Some(Part::Near { at: 0, .. })));
        // In a low window the rows past the gear are scrolled to, and are nothing under it.
        let low = lay(&fonts, &side, 300.0, 0.0);
        assert_eq!(low.hit(100.0, 280.0), None);
        let low = lay(&fonts, &side, 300.0, f32::MAX);
        assert!(matches!(low.parts.last(), Some(Part::Near { r, .. }) if r.bottom() <= 260.0));
        assert_eq!(low.hit(100.0, 230.0), Some(Hit::Near(0)));
        assert_eq!(low.hit(100.0, 150.0), None);
        assert!(paint(
            &fonts,
            1.25,
            &side,
            &laid,
            &Look {
                tone: Tone {
                    fill: ACCENT,
                    ink: Ink::white(1.0),
                },
                words: "Watching",
                dot: super::super::LIVE,
                hover: Some(Hit::Mac(1)),
                pressed: None,
            },
            728.0,
        )
        .is_some());
    }

    #[test]
    fn the_question_stands_in_the_card() {
        let fonts = Fonts::load();
        if fonts.measure(SMALL, "a") == 0.0 {
            return;
        }
        let card = R::new(8.0, 52.0, 1104.0, 668.0);
        let picked = Picked::Mac {
            id: "cd34".to_owned(),
            name: "Office".to_owned(),
        };
        // On a display with whole pixels to the point, where it stands is where it was measured to stand on a Mac.
        let ask = ask(&fonts, 2.0, card, "Studio", &picked);
        assert_eq!(ask.title, ["Leave Studio for Office?"]);
        assert_eq!(ask.go, "Switch");
        // Written in a wider family than a Mac's, what stands under the question takes a line more.
        let more = (ask.detail.len() - 1) as f32 * ASK_DETAIL_LINE.1;
        assert_eq!(ask.r, R::new(400.0, 122.0, 320.0, 126.0 + more));
        assert_eq!(ask.stay_at, R::new(420.0, 200.0 + more, 136.0, 28.0));
        assert_eq!(ask.go_at, R::new(564.0, 200.0 + more, 136.0, 28.0));
        assert_eq!(ask.hit(430.0, 210.0 + more), Some(Hit::Stay));
        assert_eq!(ask.hit(600.0, 210.0 + more), Some(Hit::Go));
        assert_eq!(ask.hit(430.0, 150.0), None);
        assert!(ask_sheet(&fonts, 2.0, &ask, Some(Hit::Go)).is_some());

        // In a small card it keeps to the card, and a long name takes more lines.
        let small = R::new(8.0, 52.0, 300.0, 200.0);
        let long = super::ask(&fonts, 1.25, small, "Ada's MacBook Pro", &Picked::Pair);
        assert_eq!(long.go, "Leave");
        assert!(long.title.len() > 1);
        assert!(long.r.x >= small.x + ASK_EDGE - 0.5 && long.r.right() <= small.right() - ASK_EDGE + 0.5);
        assert!(long.r.y >= small.y + ASK_EDGE);
    }
}
