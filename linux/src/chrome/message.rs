//! What stands in the card where there is no picture to show: Echo's mark with rings going out of it while the
//! other computer is reached, and the other computer with a badge where it is locked, asleep, or can't send its
//! screen. A locked computer that lets itself be unlocked from here takes its password in a field.

use super::motion::Curve;
use super::tone::Tone;
use super::{
    ACCENT, BADGE_GREY, BODY, CAPTION, CARD, DARK_INK, DESTRUCTIVE, Facts, HELP, HELP_STRONG, Hit, PRIMARY, R,
    SECONDARY, SMALL, STATE_TITLE, TERTIARY, UnlockTry, WAITING,
};
use crate::paint::{self, Fonts, Glyph, Ink, Painter, Type, Weight};

/// Why there is no picture.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Kind {
    /// None has come yet.
    Connecting,
    LidClosed,
    /// Locked, and it takes its password from here.
    Unlock,
    /// Locked, and only someone there can unlock it.
    Locked,
    ScreenRecordingOff,
    PictureFailed,
    /// It comes, and this computer can't show it.
    CantDecode,
}

/// The first of the reasons that holds.
pub(super) fn kind(facts: &Facts) -> Option<Kind> {
    let problem = facts.screen_recording_off || facts.picture_failed || facts.cant_decode;
    if facts.lid_closed && (facts.locked || problem || !facts.has_picture) {
        Some(Kind::LidClosed)
    } else if facts.locked && facts.may_unlock {
        Some(Kind::Unlock)
    } else if facts.locked {
        Some(Kind::Locked)
    } else if facts.screen_recording_off {
        Some(Kind::ScreenRecordingOff)
    } else if facts.picture_failed {
        Some(Kind::PictureFailed)
    } else if facts.cant_decode {
        Some(Kind::CantDecode)
    } else if !facts.has_picture {
        Some(Kind::Connecting)
    } else {
        None
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Device {
    Laptop,
    Desktop,
    /// A computer that is a box on the desk.
    Box,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Badge {
    Lock,
    Moon,
    Record,
    Mark,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Figure {
    Rings,
    Device(Device, Badge),
}

/// The field a password is typed in, and what stands round it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(super) struct Entry {
    pub placeholder: String,
    /// What went wrong with the last try.
    pub note: String,
    pub footnote: String,
    pub sending: bool,
}

/// What a message says. Words it hasn't are empty.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(super) struct Words {
    pub figure: Figure,
    pub title: String,
    pub body: String,
    pub entry: Option<Entry>,
    pub waiting: String,
    pub action: &'static str,
    pub help: String,
    /// Where in Echo's settings on the other computer the help points.
    pub path: String,
}

impl Words {
    /// Whether a wheel turns in it.
    pub(super) fn turns(&self) -> bool {
        !self.waiting.is_empty() || self.entry.as_ref().is_some_and(|entry| entry.sending)
    }

    pub(super) fn rings(&self) -> bool {
        self.figure == Figure::Rings
    }
}

/// The kind of computer a name tells of, as the list of computers draws it.
fn device_of(name: &str) -> Device {
    let name = name.to_lowercase();
    if name.contains("imac") || name.contains("desktop") {
        Device::Desktop
    } else if ["mini", "studio", "mac pro"].iter().any(|word| name.contains(word)) {
        Device::Box
    } else {
        Device::Laptop
    }
}

pub(super) const TRY_AGAIN: &str = "Try Again";

pub(super) fn says(kind: Kind, facts: &Facts, slow: bool) -> Words {
    let name = facts.name.as_str();
    let device = device_of(name);
    let mut words = Words {
        figure: Figure::Rings,
        title: String::new(),
        body: String::new(),
        entry: None,
        waiting: String::new(),
        action: "",
        help: String::new(),
        path: String::new(),
    };
    match kind {
        Kind::Connecting => {
            if slow {
                // It has let this computer in already.
                words.title = format!("Waiting for {name}'s picture");
                words.body = format!("{name} answered, but its picture hasn't come yet.");
            } else {
                words.title = format!("Connecting to {name}");
            }
        }
        Kind::LidClosed => {
            words.figure = Figure::Device(device, Badge::Moon);
            words.title = format!("{name}'s lid is closed");
            words.body = format!(
                "Open it to see {name} again. A computer with its lid closed goes to sleep unless a display and \
                 power are plugged in."
            );
            words.waiting = format!("Waiting for {name}…");
        }
        Kind::Unlock => {
            let sending = facts.unlock == UnlockTry::Sending;
            words.figure = Figure::Device(device, Badge::Lock);
            words.title = format!("{name} is locked");
            words.body = format!("Type {name}'s password to unlock it.");
            words.entry = Some(Entry {
                placeholder: if sending {
                    format!("Unlocking {name}…")
                } else {
                    "Password".to_owned()
                },
                note: match facts.unlock {
                    UnlockTry::Missed => "Still locked. Check the password and try again.",
                    UnlockTry::CantType => {
                        "Echo can't type that password. It's too long, or has a character Echo can't type."
                    }
                    UnlockTry::Idle | UnlockTry::Sending => "",
                }
                .to_owned(),
                footnote: format!("Echo types it on {name} once and never saves it."),
                sending,
            });
        }
        Kind::Locked => {
            let there = format!("Unlock it at {name}, and the picture comes back by itself.");
            words.figure = Figure::Device(device, Badge::Lock);
            words.title = format!("{name} is locked");
            if facts.accessibility_off {
                words.body =
                    format!("This computer can unlock {name} only once Accessibility is on for Echo there. {there}");
            } else if facts.watch_only {
                words.body = format!("{name} lets this computer only watch, so it can't unlock it. {there}");
            } else {
                words.body = format!("{name} doesn't allow this computer to unlock it. {there}");
                words.help = format!("To allow this computer, on {name}:");
                words.path = format!("Echo Settings › Devices › {} › Unlock", facts.here);
            }
            words.waiting = format!("Waiting for {name} to unlock…");
        }
        Kind::ScreenRecordingOff => {
            words.figure = Figure::Device(device, Badge::Record);
            words.title = format!("{name} can't share its screen yet");
            words.body = format!(
                "Someone on {name} needs to turn on Screen Recording for Echo. This window picks up by itself."
            );
            words.waiting = format!("Waiting for {name}…");
        }
        Kind::PictureFailed => {
            words.figure = Figure::Device(device, Badge::Mark);
            words.title = format!("The picture stopped on {name}");
            words.body = format!("Something went wrong on {name}'s side.");
            words.action = TRY_AGAIN;
            words.help = format!("If it keeps stopping, quit and reopen Echo on {name}.");
        }
        Kind::CantDecode => {
            words.figure = Figure::Device(device, Badge::Mark);
            words.title = format!("This computer can't show {name}'s picture");
            words.body = "What arrived couldn't be shown here.".to_owned();
            words.action = TRY_AGAIN;
            words.help = "If it keeps failing, restart this computer.".to_owned();
        }
    }
    words
}

/// The most room the words are given, the most a line under them is, and the room kept to the card's sides.
const WIDTH: f32 = 380.0;
const FOOT_WIDTH: f32 = 440.0;
const HELP_WIDTH: f32 = 320.0;
const EDGE: f32 = 16.0;
/// The figure's box, and how far over the card's middle its own middle is: it ends twenty points over the words.
const FIGURE: f32 = 84.0;
const FIGURE_OVER: f32 = 62.0;
/// How far over the card's middle the layer starts: the rings go out past the figure's box.
const REACH: f32 = 124.0;

const FIELD: (f32, f32) = (264.0, 34.0);
const FIELD_LEAD: f32 = 14.0;
const FIELD_TRAIL: f32 = 4.0;
const ARROW: f32 = 26.0;
const FIELD_FACE: Ink = Ink::white(0.06);
const FIELD_EDGE: Ink = Ink::white(0.08);
const ARROW_IDLE: Ink = Ink::white(0.08);
/// A typed character's dot, and from one to the next.
const DOT: f32 = 2.5;
const DOT_PITCH: f32 = 8.5;

const BUTTON: Type = Type::new(13.0, Weight::Medium);
const BUTTON_HEIGHT: f32 = 28.0;
const BUTTON_PADDING: f32 = 18.0;

const WHEEL: f32 = 7.0;
const WHEEL_GAP: f32 = 8.0;

/// A message laid out: where its layer is in the window, and where everything is on the layer.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Laid {
    pub x: f32,
    pub y: f32,
    pub w: f32,
    pub h: f32,
    figure: (f32, f32),
    title: Vec<(String, f32)>,
    body: Vec<(String, f32)>,
    field: Option<R>,
    note: Option<(String, f32)>,
    foot: Option<(String, f32)>,
    waiting: Option<(String, f32)>,
    button: Option<R>,
    help: Vec<(String, f32)>,
    path: Option<(String, f32)>,
}

/// The disc at a field's end that sends what is typed.
fn send_of(field: R) -> R {
    R::new(
        field.right() - FIELD_TRAIL - ARROW,
        field.y + (field.h - ARROW) / 2.0,
        ARROW,
        ARROW,
    )
}

impl Laid {
    /// What of the message is at a point of the window.
    pub(super) fn hit(&self, x: f32, y: f32) -> Option<Hit> {
        let (x, y) = (x - self.x, y - self.y);
        if let Some(field) = self.field {
            if send_of(field).contains(x, y) {
                return Some(Hit::Send);
            }
            if field.contains(x, y) {
                return Some(Hit::Field);
            }
        }
        self.button
            .is_some_and(|button| button.contains(x, y))
            .then_some(Hit::Retry)
    }
}

/// Lays a message out in a card: the figure ends over the card's middle and the words start under it.
pub(super) fn lay(fonts: &Fonts, words: &Words, card: R, scale: f32) -> Laid {
    let snap = |v: f32| (v * scale).round() / scale;
    let w = snap((card.w - EDGE * 2.0).clamp(120.0, FOOT_WIDTH));
    let room = w.min(WIDTH);
    let top = snap(card.cy() - REACH);
    let middle = card.cy() - top;
    let cx = w / 2.0;
    let mut laid = Laid {
        x: snap(card.cx() - w / 2.0),
        y: top,
        w,
        h: 0.0,
        figure: (cx, middle - FIGURE_OVER),
        title: Vec::new(),
        body: Vec::new(),
        field: None,
        note: None,
        foot: None,
        waiting: None,
        button: None,
        help: Vec::new(),
        path: None,
    };

    let mut y = middle;
    for line in fonts.balanced(STATE_TITLE, &words.title, room) {
        laid.title.push((line, y + 10.0));
        y += 20.0;
    }
    if !words.body.is_empty() {
        // Lines sixteen points high, two points apart.
        y += 6.0;
        for line in fonts.wrap(BODY, &words.body, room) {
            laid.body.push((line, y + 8.0));
            y += 18.0;
        }
        y -= 2.0;
    }
    if let Some(entry) = &words.entry {
        y += 16.0;
        let wide = snap(FIELD.0.min(room));
        laid.field = Some(R::new(snap(cx - wide / 2.0), snap(y), wide, FIELD.1));
        y += FIELD.1;
        if !entry.note.is_empty() {
            y += 8.0;
            let said = fonts.elide(SMALL, &entry.note, w - Glyph::Alert.size().0 - 5.0);
            laid.note = Some((said, y + 7.5));
            y += 15.0;
        }
        y += 8.0;
        let said = fonts.elide(CAPTION, &entry.footnote, w - 14.0);
        laid.foot = Some((said, y + 6.5));
        y += 13.0;
    }
    if !words.waiting.is_empty() {
        y += 18.0;
        let said = fonts.elide(SMALL, &words.waiting, room - WHEEL * 2.0 - WHEEL_GAP);
        laid.waiting = Some((said, y + 8.0));
        y += 16.0;
    }
    if !words.action.is_empty() {
        y += 20.0;
        let wide = snap(fonts.measure(BUTTON, words.action) + BUTTON_PADDING * 2.0);
        laid.button = Some(R::new(snap(cx - wide / 2.0), snap(y), wide, BUTTON_HEIGHT));
        y += BUTTON_HEIGHT;
    }
    if !words.help.is_empty() {
        y += 16.0;
        for line in fonts.wrap(HELP, &words.help, room.min(HELP_WIDTH)) {
            laid.help.push((line, y + 7.0));
            y += 14.0;
        }
        if !words.path.is_empty() {
            laid.path = Some((fonts.elide(HELP_STRONG, &words.path, room), y + 7.0));
            y += 14.0;
        }
    }
    laid.h = y + 4.0;
    laid
}

/// How a message looks this frame.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Look {
    pub tone: Tone,
    /// How long the rings have been going out, in thousandths of a second.
    pub rings: u32,
    /// How many characters are typed.
    pub typed: usize,
    pub caret: bool,
    /// How far aside the field is, shaken after a wrong password.
    pub shake: f32,
    /// Where the wheel's lead is.
    pub spin: usize,
    pub pressed: Option<Hit>,
}

const RING_PULSE: f32 = 1.6;
const RING_STAGGER: f32 = 0.53;

/// Echo's mark with rings going out of it.
fn rings(p: &mut Painter, cx: f32, cy: f32, elapsed: f32) {
    for ring in 0..3 {
        let since = elapsed - RING_STAGGER * ring as f32;
        if since < 0.0 {
            continue;
        }
        let phase = Curve::Rings.at((since % RING_PULSE) / RING_PULSE);
        let grown = 0.6 + 0.75 * phase;
        p.stroke(
            paint::circle(cx, cy, FIGURE / 2.0 * grown),
            ACCENT.faded(0.55 * (1.0 - phase)),
            2.0 * grown,
        );
    }
    // The mark is drawn in a square of a hundred: a disc, and behind it a ring that keeps clear of the disc.
    const UNIT: f32 = 0.52;
    let at = |x: f32| cx + (x - 50.0) * UNIT;
    p.stroke(paint::circle(at(61.0), cy, 18.75 * UNIT), ACCENT, 6.5 * UNIT);
    p.erase(paint::circle(at(39.0), cy, 27.0 * UNIT));
    p.fill(paint::circle(at(39.0), cy, 22.0 * UNIT), ACCENT);
}

/// The other computer, in outline.
fn device(p: &mut Painter, cx: f32, cy: f32, device: Device) {
    let soft = SECONDARY.faded(0.26);
    match device {
        Device::Laptop => {
            let k = 64.0 / 150.0;
            let (x, y) = (cx - 150.0 * k / 2.0, cy - 82.0 * k / 2.0);
            let screen = "M 18 76 V 13 Q 18 2 29 2 H 121 Q 132 2 132 13 V 76";
            p.fill_at(&format!("{screen} Z"), x, y, k, soft);
            p.stroke_at(screen, x, y, k, 2.0, SECONDARY);
            p.fill(
                paint::rounded(x, y + 74.0 * k, 150.0 * k, 8.0 * k, 4.0 * k),
                SECONDARY,
            );
        }
        Device::Desktop => {
            let k = 52.0 / 75.0;
            let (x, y) = (cx - 75.0 * k / 2.0, cy - 63.0 * k / 2.0);
            p.fill_at("M 1.5 1.5 H 73.5 V 40 H 1.5 Z", x, y, k, soft);
            p.fill_at(
                "M 1.5 40 H 73.5 V 46.5 Q 73.5 50.5 69.5 50.5 H 5.5 Q 1.5 50.5 1.5 46.5 Z \
                 M 28.5 50 H 46.5 L 47.5 60 H 27.5 Z",
                x,
                y,
                k,
                SECONDARY,
            );
            p.stroke_at(
                "M 5.5 1.5 H 69.5 Q 73.5 1.5 73.5 5.5 V 46.5 Q 73.5 50.5 69.5 50.5 H 5.5 Q 1.5 50.5 1.5 46.5 \
                 V 5.5 Q 1.5 1.5 5.5 1.5 Z",
                x,
                y,
                k,
                2.0,
                SECONDARY,
            );
            p.fill(
                paint::rounded(x + 25.25 * k, y + 59.5 * k, 24.5 * k, 3.5 * k, 1.75 * k),
                SECONDARY,
            );
        }
        Device::Box => {
            let k = 64.0 / 62.0;
            let (x, y) = (cx - 62.0 * k / 2.0, cy - 31.0 * k / 2.0);
            p.stroke_at(
                "M 7 1 H 55 Q 61 1 61 7 V 24 Q 61 30 55 30 H 7 Q 1 30 1 24 V 7 Q 1 1 7 1 Z \
                 M 9 17.5 V 23.5 M 14 17.5 V 23.5 M 20 20.5 H 31",
                x,
                y,
                k,
                2.0,
                SECONDARY,
            );
            p.fill(paint::circle(x + 51.5 * k, y + 20.5 * k, 2.2 * k), SECONDARY);
        }
    }
}

/// What is the matter with it, on a disc at the figure's lower corner, the figure keeping clear of it.
fn badge(p: &mut Painter, cx: f32, cy: f32, badge: Badge) {
    let (x, y) = (cx + 25.0, cy + 15.0);
    let (face, ink) = match badge {
        Badge::Mark => (BADGE_GREY, Ink::white(1.0)),
        Badge::Lock | Badge::Moon | Badge::Record => (WAITING, DARK_INK),
    };
    p.erase(paint::circle(x, y, 16.0));
    p.fill(paint::circle(x, y, 13.0), face);
    match badge {
        Badge::Lock => p.glyph(Glyph::Lock, x, y - 0.4, ink, 1.1),
        Badge::Moon => {
            // A disc with a bite out of it.
            p.fill(paint::circle(x - 0.6, y + 0.5, 6.0), ink);
            p.fill(paint::circle(x + 2.6, y - 2.3, 5.1), face);
        }
        Badge::Record => {
            p.stroke(paint::circle(x, y, 6.0), ink, 1.6);
            p.fill(paint::circle(x, y, 3.1), ink);
        }
        Badge::Mark => {
            let k = 15.0 / 12.0;
            p.stroke_at("M 6 2.2 V 6.8", x - 6.0 * k, y - 6.0 * k, k, 2.4, ink);
            p.fill(paint::circle(x, y + 3.6 * k, 0.95 * k), ink);
        }
    }
}

fn entry(p: &mut Painter, fonts: &Fonts, field: R, entry: &Entry, look: &Look) {
    let field = R::new(field.x + look.shake, field.y, field.w, field.h);
    let line = p.hairline();
    p.fill(paint::capsule(field.x, field.y, field.w, field.h), FIELD_FACE);
    let (edge, ink) = if entry.note.is_empty() {
        (line, FIELD_EDGE)
    } else {
        (1.5, DESTRUCTIVE)
    };
    p.stroke(
        paint::capsule(
            field.x + edge / 2.0,
            field.y + edge / 2.0,
            field.w - edge,
            field.h - edge,
        ),
        ink,
        edge,
    );

    let cy = field.cy();
    let send = send_of(field);
    let start = field.x + FIELD_LEAD;
    let room = send.x - 8.0 - start;
    let mut caret = start;
    if look.typed == 0 || entry.sending {
        let said = fonts.elide(BODY, &entry.placeholder, room);
        p.text(fonts, BODY, &said, start, cy, TERTIARY);
    } else {
        // The last that fit, where there are more than the field takes.
        let shown = look.typed.min((room / DOT_PITCH).floor().max(1.0) as usize);
        for dot in 0..shown {
            p.fill(
                paint::circle(start + DOT + dot as f32 * DOT_PITCH, cy, DOT),
                PRIMARY,
            );
        }
        caret = start + shown as f32 * DOT_PITCH;
    }
    if look.caret && !entry.sending {
        p.rect(caret, cy - 8.0, 1.5, 16.0, ACCENT);
    }

    let lit = look.typed > 0 && !entry.sending;
    let (mx, my) = (send.cx(), send.cy());
    p.fill(
        paint::circle(mx, my, ARROW / 2.0),
        if lit { look.tone.fill } else { ARROW_IDLE },
    );
    if entry.sending {
        p.spinner(mx, my, 6.0, look.spin, SECONDARY);
    } else {
        p.glyph(Glyph::Arrow, mx, my, if lit { look.tone.ink } else { TERTIARY }, 1.0);
    }
    if lit && look.pressed == Some(Hit::Send) {
        p.fill(paint::circle(mx, my, ARROW / 2.0), Ink::black(0.12));
    }
}

/// A row in the middle: something small, a gap, and words.
fn led(p: &mut Painter, fonts: &Fonts, ty: Type, said: &str, lead: f32, gap: f32, cx: f32) -> (f32, f32) {
    let whole = lead + gap + fonts.measure(ty, said);
    let x = cx - whole / 2.0;
    (x + lead / 2.0, p.snap(x + lead + gap))
}

pub(super) fn paint(fonts: &Fonts, scale: f32, words: &Words, laid: &Laid, look: &Look) -> Option<Painter> {
    let mut painter = Painter::new(laid.w, laid.h, scale)?;
    let p = &mut painter;
    let cx = laid.w / 2.0;

    let (fx, fy) = laid.figure;
    match words.figure {
        Figure::Rings => rings(p, fx, fy, look.rings as f32 / 1000.0),
        Figure::Device(kind, mark) => {
            device(p, fx, fy, kind);
            badge(p, fx, fy, mark);
        }
    }

    for (line, cy) in &laid.title {
        p.text_centred(fonts, STATE_TITLE, line, cx, *cy, PRIMARY);
    }
    for (line, cy) in &laid.body {
        p.text_centred(fonts, BODY, line, cx, *cy, SECONDARY);
    }

    if let (Some(field), Some(typed)) = (laid.field, &words.entry) {
        entry(p, fonts, field, typed, look);
    }
    if let Some((said, cy)) = &laid.note {
        let glyph = Glyph::Alert.size().0;
        let (mark, x) = led(p, fonts, SMALL, said, glyph, 5.0, cx);
        p.glyph(Glyph::Alert, mark, *cy, DESTRUCTIVE, 1.0);
        p.mark(mark, *cy, CARD);
        p.text(fonts, SMALL, said, x, *cy, DESTRUCTIVE);
    }
    if let Some((said, cy)) = &laid.foot {
        let zoom = 0.8;
        let (mark, x) = led(p, fonts, CAPTION, said, Glyph::Lock.size().0 * zoom, 4.0, cx);
        p.glyph(Glyph::Lock, mark, *cy - 0.5, SECONDARY, zoom);
        p.text(fonts, CAPTION, said, x, *cy, SECONDARY);
    }
    if let Some((said, cy)) = &laid.waiting {
        let (wheel, x) = led(p, fonts, SMALL, said, WHEEL * 2.0, WHEEL_GAP, cx);
        p.spinner(wheel, *cy, WHEEL, look.spin, SECONDARY);
        p.text(fonts, SMALL, said, x, *cy, SECONDARY);
    }
    if let Some(button) = laid.button {
        p.fill(paint::capsule(button.x, button.y, button.w, button.h), ACCENT);
        if look.pressed == Some(Hit::Retry) {
            p.fill(
                paint::capsule(button.x, button.y, button.w, button.h),
                Ink::black(0.08),
            );
        }
        p.text_centred(fonts, BUTTON, words.action, button.cx(), button.cy(), Ink::white(1.0));
    }
    for (line, cy) in &laid.help {
        p.text_centred(fonts, HELP, line, cx, *cy, SECONDARY);
    }
    if let Some((said, cy)) = &laid.path {
        p.text_centred(fonts, HELP_STRONG, said, cx, *cy, SECONDARY);
    }
    Some(painter)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn facts() -> Facts {
        Facts {
            name: "Studio".to_owned(),
            here: "Omarchy".to_owned(),
            ..Facts::default()
        }
    }

    #[test]
    fn the_first_reason_that_holds_is_the_one_told() {
        let mut facts = facts();
        assert_eq!(kind(&facts), Some(Kind::Connecting));
        facts.has_picture = true;
        assert_eq!(kind(&facts), None);
        facts.picture_failed = true;
        assert_eq!(kind(&facts), Some(Kind::PictureFailed));
        facts.locked = true;
        assert_eq!(kind(&facts), Some(Kind::Locked));
        facts.may_unlock = true;
        assert_eq!(kind(&facts), Some(Kind::Unlock));
        facts.lid_closed = true;
        assert_eq!(kind(&facts), Some(Kind::LidClosed));
        // A lid closed over a picture that still comes is no reason: a display may be plugged in.
        let open = Facts {
            lid_closed: true,
            has_picture: true,
            ..self::facts()
        };
        assert_eq!(kind(&open), None);
    }

    #[test]
    fn a_locked_computer_says_who_may_unlock_it() {
        let mut facts = facts();
        facts.locked = true;
        let words = says(Kind::Locked, &facts, false);
        assert_eq!(words.figure, Figure::Device(Device::Box, Badge::Lock));
        assert_eq!(words.title, "Studio is locked");
        assert!(words.body.starts_with("Studio doesn't allow this computer to unlock it."));
        assert_eq!(words.path, "Echo Settings › Devices › Omarchy › Unlock");
        facts.watch_only = true;
        let words = says(Kind::Locked, &facts, false);
        assert!(words.body.starts_with("Studio lets this computer only watch"));
        assert!(words.help.is_empty() && words.path.is_empty());
        assert_eq!(device_of("Ada's MacBook Pro"), Device::Laptop);
        assert_eq!(device_of("iMac"), Device::Desktop);
    }

    #[test]
    fn the_words_start_at_the_cards_middle() {
        let fonts = Fonts::load();
        if fonts.measure(BODY, "a") == 0.0 {
            return;
        }
        let mut facts = facts();
        facts.locked = true;
        let card = R::new(8.0, 52.0, 1104.0, 668.0);
        let words = says(Kind::Locked, &facts, false);
        let laid = lay(&fonts, &words, card, 1.0);
        let middle = card.cy() - laid.y;
        assert_eq!(laid.w, 440.0);
        assert_eq!(laid.figure, (220.0, middle - 62.0));
        assert_eq!(laid.title.len(), 1);
        assert_eq!(laid.title[0].1, middle + 10.0);
        assert_eq!(laid.body[0].1, middle + 34.0);
        let last = laid.body.last().unwrap().1;
        assert_eq!(laid.waiting.as_ref().unwrap().1, last + 34.0);
        assert_eq!(laid.help[0].1, last + 34.0 + 31.0);
        assert_eq!(laid.path.as_ref().unwrap().1, last + 34.0 + 45.0);
        assert!(paint(&fonts, 1.25, &words, &laid, &look()).is_some());

        facts.may_unlock = true;
        let words = says(Kind::Unlock, &facts, false);
        let laid = lay(&fonts, &words, card, 1.0);
        let field = laid.field.unwrap();
        assert_eq!((field.w, field.h), (264.0, 34.0));
        assert_eq!(laid.hit(laid.x + field.x + 20.0, laid.y + field.cy()), Some(Hit::Field));
        assert_eq!(laid.hit(laid.x + field.right() - 17.0, laid.y + field.cy()), Some(Hit::Send));
        assert_eq!(laid.hit(laid.x + field.x - 5.0, laid.y + field.cy()), None);
        assert!(paint(&fonts, 1.25, &words, &laid, &look()).is_some());
    }

    fn look() -> Look {
        Look {
            tone: Tone {
                fill: ACCENT,
                ink: Ink::white(1.0),
            },
            rings: 700,
            typed: 3,
            caret: true,
            shake: 0.0,
            spin: 2,
            pressed: None,
        }
    }
}
