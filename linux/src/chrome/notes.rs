//! What comes over the picture for a while: the hint of how control is taken, the note that it has been, a
//! passing note, the numbers of a visit, and a menu.

use super::{CALLOUT, FILL, INK_ON_STAGE, KEYCAP, MENU, OVERLAY, OVERLAY_TEXT, PRIMARY, SECONDARY, SMALL, STATS};
use crate::paint::{self, Fonts, Glyph, Ink, Painter};

/// A layer painted for one thing: what it shows, and clear room round it.
pub(super) struct Sheet {
    pub painter: Painter,
    /// What it shows, in points.
    pub w: f32,
    pub h: f32,
    /// The clear room round that, in points: whole pixels of it.
    pub margin: f32,
}

impl Sheet {
    pub(super) fn new(w: f32, h: f32, margin: f32, scale: f32) -> Option<Self> {
        let margin = (margin * scale).ceil() / scale;
        let (w, h) = ((w * scale).round() / scale, (h * scale).round() / scale);
        Painter::new(w + margin * 2.0, h + margin * 2.0, scale).map(|painter| Self {
            painter,
            w,
            h,
            margin,
        })
    }
}

/// How high a chip over the picture is, and the room to either side of what it says.
const CHIP: f32 = 32.0;
const SMALL_CHIP: f32 = 28.0;
const CHIP_PADDING: f32 = 14.0;
const CHIP_GAP: f32 = 8.0;
/// The room a chip leaves to the picture's sides.
const CHIP_EDGE: f32 = 12.0;

const CAP: f32 = 18.0;
const CAP_PADDING: f32 = 6.0;
const CAP_RADIUS: f32 = 5.0;
const CAP_FILL: Ink = Ink::white(0.10);

/// The glass the hint stands on, and its edge.
const HINT_FACE: Ink = Ink {
    r: 0.16,
    g: 0.16,
    b: 0.16,
    a: 0.9,
};
const HINT_EDGE: Ink = Ink::white(0.14);

const TAP: &str = "Tap";
const TAKES: &str = "to take control";
const GIVES: &str = "to get them back";

fn cap_width(fonts: &Fonts, keys: &str) -> f32 {
    fonts.measure(KEYCAP, keys) + CAP_PADDING * 2.0
}

/// The keys of a shortcut, as on a key.
fn cap(p: &mut Painter, fonts: &Fonts, keys: &str, x: f32, cy: f32, ink: Ink) -> f32 {
    let w = cap_width(fonts, keys);
    let (left, top) = (p.snap(x), p.snap(cy - CAP / 2.0));
    p.fill(paint::rounded(left, top, p.snap(w), p.snap(CAP), CAP_RADIUS), CAP_FILL);
    p.text(fonts, KEYCAP, keys, x + CAP_PADDING, cy, ink);
    w
}

/// How control is taken: shown as a picture arrives, and gone by itself.
pub(super) fn hint(fonts: &Fonts, scale: f32, keys: &str) -> Option<Sheet> {
    let w = CHIP_PADDING * 2.0
        + CHIP_GAP * 2.0
        + fonts.measure(SMALL, TAP)
        + cap_width(fonts, keys)
        + fonts.measure(SMALL, TAKES);
    let mut sheet = Sheet::new(w, CHIP, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    p.glass(m, m, w, h, h / 2.0, HINT_FACE, HINT_EDGE);
    let cy = m + h / 2.0;
    let mut x = m + CHIP_PADDING;
    x += p.text(fonts, SMALL, TAP, x, cy, INK_ON_STAGE) + CHIP_GAP;
    x += cap(p, fonts, keys, x, cy, INK_ON_STAGE) + CHIP_GAP;
    p.text(fonts, SMALL, TAKES, x, cy, INK_ON_STAGE);
    Some(sheet)
}

/// That the keys and clicks now go to the other computer, and what gives them back.
pub(super) fn control_note(fonts: &Fonts, scale: f32, name: &str, keys: &str, room: f32) -> Option<Sheet> {
    let lead = format!("Your keys and clicks go to {name}.");
    let rest = CHIP_PADDING * 2.0
        + CHIP_GAP * 3.0
        + fonts.measure(CALLOUT, TAP)
        + cap_width(fonts, keys)
        + fonts.measure(CALLOUT, GIVES);
    // Short of room, the name gives way.
    let lead = fonts.elide(CALLOUT, &lead, (room - CHIP_EDGE * 2.0 - rest).max(40.0));
    let w = rest + fonts.measure(CALLOUT, &lead);
    let mut sheet = Sheet::new(w, CHIP, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    p.fill(paint::capsule(m, m, w, h), OVERLAY);
    let cy = m + h / 2.0;
    let mut x = m + CHIP_PADDING;
    x += p.text(fonts, CALLOUT, &lead, x, cy, OVERLAY_TEXT) + CHIP_GAP;
    x += p.text(fonts, CALLOUT, TAP, x, cy, OVERLAY_TEXT) + CHIP_GAP;
    x += cap(p, fonts, keys, x, cy, OVERLAY_TEXT) + CHIP_GAP;
    p.text(fonts, CALLOUT, GIVES, x, cy, OVERLAY_TEXT);
    Some(sheet)
}

/// A note that stays a moment, or as long as what it says holds.
pub(super) fn momentary(fonts: &Fonts, scale: f32, text: &str, room: f32) -> Option<Sheet> {
    let text = fonts.elide(SMALL, text, (room - CHIP_EDGE * 2.0 - CHIP_PADDING * 2.0).max(40.0));
    let w = CHIP_PADDING * 2.0 + fonts.measure(SMALL, &text);
    let mut sheet = Sheet::new(w, SMALL_CHIP, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    p.fill(paint::capsule(m, m, w, h), OVERLAY);
    p.text(fonts, SMALL, &text, m + CHIP_PADDING, m + h / 2.0, OVERLAY_TEXT);
    Some(sheet)
}

/// The speaker's button: a glyph on a round chip.
pub(super) fn speaker(scale: f32, side: f32, glyph: Glyph, strength: f32) -> Option<Sheet> {
    let mut sheet = Sheet::new(side, side, 1.0, scale)?;
    let (m, w) = (sheet.margin, sheet.w);
    let p = &mut sheet.painter;
    p.fill(paint::capsule(m, m, w, w), OVERLAY);
    p.glyph(glyph, m + w / 2.0, m + w / 2.0, OVERLAY_TEXT.faded(strength), 1.0);
    Some(sheet)
}

pub(super) const STATS_WIDTH: f32 = 196.0;
pub(super) const STATS_ROW: f32 = 18.0;
pub(super) const STATS_PADDING: f32 = 10.0;
const STATS_SIDE: f32 = 12.0;
const STATS_GAP: f32 = 16.0;
const STATS_RADIUS: f32 = 10.0;

/// The numbers of a visit, in one column or two.
pub(super) fn stats(fonts: &Fonts, scale: f32, lines: &[(String, String)], columns: usize) -> Option<Sheet> {
    let columns = columns.clamp(1, 2);
    let rows = lines.len().div_ceil(columns).max(1);
    let w = STATS_WIDTH * columns as f32;
    let h = rows as f32 * STATS_ROW + STATS_PADDING * 2.0;
    let mut sheet = Sheet::new(w, h, 0.0, scale)?;
    let (w, h) = (sheet.w, sheet.h);
    let p = &mut sheet.painter;
    p.fill(paint::rounded(0.0, 0.0, w, h, STATS_RADIUS), OVERLAY);
    let column = (w - STATS_SIDE * 2.0 - STATS_GAP * (columns - 1) as f32) / columns as f32;
    for (at, (label, value)) in lines.iter().enumerate() {
        let x = STATS_SIDE + (at / rows) as f32 * (column + STATS_GAP);
        let cy = STATS_PADDING + (at % rows) as f32 * STATS_ROW + STATS_ROW / 2.0;
        p.text(fonts, STATS, label, x, cy, OVERLAY_TEXT.faded(0.6));
        p.text_ending(fonts, STATS, value, x + column, cy, OVERLAY_TEXT);
    }
    Some(sheet)
}

/// What a row of a menu does.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub(super) enum Pick {
    Display(u32),
    Fit,
    Actual,
    Stats,
    FullScreen,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub(super) enum Row {
    /// What the rows under it are about.
    Title(String),
    Item { words: String, ticked: bool, pick: Pick },
    Divider,
}

/// A menu's size, and where each of its rows starts and how high it is.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct MenuLay {
    pub w: f32,
    pub h: f32,
    pub spans: Vec<(f32, f32)>,
}

const MENU_PADDING: f32 = 5.0;
const MENU_ITEM: f32 = 24.0;
const MENU_TITLE: f32 = 20.0;
const MENU_DIVIDER: f32 = 9.0;
/// Where a row's words start, past the room for a tick, and the room after them.
const MENU_LEAD: f32 = 30.0;
const MENU_TRAIL: f32 = 17.0;
const MENU_TICK: f32 = 17.0;
const MENU_LEAST: f32 = 120.0;
const MENU_RADIUS: f32 = 10.0;
const MENU_HOVER_RADIUS: f32 = 6.0;
const MENU_FACE: Ink = Ink::rgb(0x272728);
const MENU_EDGE: Ink = Ink::white(0.14);
const MENU_LINE: Ink = Ink::white(0.10);
/// The room round a menu for its shadow.
const MENU_MARGIN: f32 = 32.0;

pub(super) fn menu_lay(fonts: &Fonts, rows: &[Row]) -> MenuLay {
    let mut widest = 0.0_f32;
    let mut spans = Vec::with_capacity(rows.len());
    let mut y = MENU_PADDING;
    for row in rows {
        let high = match row {
            Row::Title(words) => {
                widest = widest.max(fonts.measure(SMALL, words));
                MENU_TITLE
            }
            Row::Item { words, .. } => {
                widest = widest.max(fonts.measure(MENU, words));
                MENU_ITEM
            }
            Row::Divider => MENU_DIVIDER,
        };
        spans.push((y, high));
        y += high;
    }
    MenuLay {
        w: (MENU_LEAD + widest + MENU_TRAIL).ceil().max(MENU_LEAST),
        h: y + MENU_PADDING,
        spans,
    }
}

pub(super) fn menu(fonts: &Fonts, scale: f32, rows: &[Row], lay: &MenuLay, hovered: Option<usize>) -> Option<Sheet> {
    let mut sheet = Sheet::new(lay.w, lay.h, MENU_MARGIN, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    let line = p.hairline();
    p.shadow(m, m + 6.0, w, h, MENU_RADIUS, 24.0, Ink::black(0.5));
    p.fill(paint::rounded(m, m, w, h, MENU_RADIUS), MENU_FACE);
    p.stroke(
        paint::rounded(m + line / 2.0, m + line / 2.0, w - line, h - line, MENU_RADIUS - line / 2.0),
        MENU_EDGE,
        line,
    );
    for (at, (row, (top, high))) in rows.iter().zip(&lay.spans).enumerate() {
        let (top, cy) = (m + top, m + top + high / 2.0);
        match row {
            Row::Title(words) => {
                p.text(fonts, SMALL, words, m + MENU_LEAD, cy, SECONDARY);
            }
            Row::Item { words, ticked, .. } => {
                if hovered == Some(at) {
                    p.fill(
                        paint::rounded(
                            m + MENU_PADDING,
                            top,
                            w - MENU_PADDING * 2.0,
                            *high,
                            MENU_HOVER_RADIUS,
                        ),
                        FILL,
                    );
                }
                if *ticked {
                    p.glyph(Glyph::Check, m + MENU_TICK, cy, PRIMARY, 1.0);
                }
                p.text(fonts, MENU, words, m + MENU_LEAD, cy, PRIMARY);
            }
            Row::Divider => p.rect(m + 10.0, p.snap(cy), w - 20.0, line, MENU_LINE),
        }
    }
    Some(sheet)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_menu_is_as_high_as_its_rows() {
        let fonts = Fonts::load();
        let rows = [
            Row::Title("Display".to_owned()),
            Row::Item {
                words: "Studio Display".to_owned(),
                ticked: true,
                pick: Pick::Display(1),
            },
            Row::Divider,
            Row::Item {
                words: "Show Stats".to_owned(),
                ticked: false,
                pick: Pick::Stats,
            },
        ];
        let lay = menu_lay(&fonts, &rows);
        assert_eq!(lay.h, 5.0 + 20.0 + 24.0 + 9.0 + 24.0 + 5.0);
        assert_eq!(lay.spans[1], (25.0, 24.0));
        assert!(lay.w >= MENU_LEAST);
        assert!(menu(&fonts, 1.25, &rows, &lay, Some(1)).is_some());
    }

    #[test]
    fn a_chip_is_as_wide_as_what_it_says() {
        let fonts = Fonts::load();
        if fonts.measure(SMALL, "a") == 0.0 {
            return;
        }
        let hint = hint(&fonts, 1.25, "Right Ctrl").unwrap();
        assert_eq!(hint.h, 32.0);
        assert!(hint.w > 150.0 && hint.w < 230.0, "the hint is {} wide", hint.w);
        let wide = control_note(&fonts, 1.25, "Studio", "Right Ctrl", 1000.0).unwrap();
        let tight = control_note(&fonts, 1.25, "Studio", "Right Ctrl", 300.0).unwrap();
        assert!(tight.w < wide.w && tight.w <= 300.0 - 24.0 + 1.0);
        let two = stats(&fonts, 1.25, &[("Frames".to_owned(), "60 a second".to_owned())], 2).unwrap();
        assert_eq!(two.w, 392.0);
    }
}
