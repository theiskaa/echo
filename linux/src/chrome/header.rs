//! The band over the card: the toggle of the list of computers, the open computer's name and what it is doing,
//! and the controls of its picture. Where the window is narrow the controls fold into a menu, then lose their
//! words.

use super::tone::Tone;
use super::{
    BAND, CALLOUT, CARD_STROKE, CENTRE, CONTROL, CONTROL_GAP, FILL_PRESSED, GLASS, GROUND, HEADLINE, Hit,
    INK_ON_STAGE, PRIMARY, R, SECONDARY, SECONDARY_ON_STAGE, SEGMENT, SMALL,
};
use crate::paint::{self, Fonts, Glyph, Ink, Painter};

pub(super) const WATCH: &str = "Watch";
pub(super) const CONTROL_WORD: &str = "Control";
pub(super) const FIT: &str = "Fit";
pub(super) const ACTUAL: &str = "100%";

/// Where the toggle is, and its side.
const TOGGLE: (f32, f32, f32) = (14.0, 12.0, 28.0);
/// Where the name starts: past the toggle and the gap after it.
const TITLE_X: f32 = 52.0;
const HEADER_GAP: f32 = 10.0;
/// From the last control to the window's edge: the card's inset and two points more.
const TRAILING: f32 = 10.0;
const DOT: f32 = 6.0;
const DOT_GAP: f32 = 5.0;
/// To either side of what a capsule says.
const CAPSULE_PADDING: f32 = 14.0;
const SEGMENT_PADDING: f32 = 12.0;
const SEGMENT_GAP: f32 = 6.0;
/// Round the segments of a capsule.
const SEGMENT_INSET: f32 = 2.0;
const ICON: f32 = 28.0;
/// The most room a display's name is given.
const DISPLAY_NAME: f32 = 190.0;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Fold {
    /// Every control by itself.
    Full,
    /// Watch and Control, and the rest in a menu.
    Words,
    /// The same, by their symbols alone.
    Symbols,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Modes {
    pub r: R,
    pub watch: R,
    pub control: R,
    pub titled: bool,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Scales {
    pub r: R,
    pub fit: R,
    pub actual: R,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Icons {
    pub r: R,
    pub stats: R,
    pub full: R,
}

/// The band laid out for a width: what is on it and where.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Bar {
    pub toggle: R,
    pub name: String,
    /// The middle of the dot.
    pub dot: f32,
    pub words: Option<(f32, String)>,
    pub display: Option<(R, String)>,
    pub modes: Option<Modes>,
    pub scales: Option<Scales>,
    pub icons: Option<Icons>,
    pub more: Option<R>,
    pub leave: (R, &'static str),
}

/// What the band is to say.
pub(super) struct Asked<'a> {
    pub width: f32,
    pub scale: f32,
    pub name: &'a str,
    pub words: &'a str,
    /// The display shown, where the other computer has more than one.
    pub display: Option<&'a str>,
    /// With no picture there is nothing to control: only the way out.
    pub bare: bool,
    pub leave: &'static str,
}

pub(super) fn lay(fonts: &Fonts, asked: &Asked) -> Bar {
    let snap = |v: f32| (v * asked.scale).round() / asked.scale;
    let top = snap(CENTRE - CONTROL / 2.0);
    let inset = snap(SEGMENT_INSET);
    let segment = |glyph: f32, words: Option<&str>| {
        let said = words.map_or(0.0, |words| {
            fonts.measure(CALLOUT, words) + if glyph > 0.0 { SEGMENT_GAP } else { 0.0 }
        });
        snap(SEGMENT_PADDING * 2.0 + glyph + said)
    };

    let leave_w = snap(CAPSULE_PADDING * 2.0 + fonts.measure(CALLOUT, asked.leave));
    let leave = R::new(snap(asked.width - TRAILING - leave_w), top, leave_w, CONTROL);

    let watch_w = |titled: bool| segment(Glyph::Eye.size().0, titled.then_some(WATCH));
    let control_w = |titled: bool| segment(Glyph::Pointer.size().0, titled.then_some(CONTROL_WORD));
    let modes_w = |titled: bool| watch_w(titled) + control_w(titled) + inset * 2.0;
    let (fit_w, actual_w) = (segment(0.0, Some(FIT)), segment(0.0, Some(ACTUAL)));
    let scales_w = fit_w + actual_w + inset * 2.0;
    let icon = snap(ICON);
    let icons_w = icon * 2.0 + inset * 2.0;
    let more_w = snap(CONTROL);
    let shown = asked.display.map(|name| fonts.elide(CALLOUT, name, DISPLAY_NAME));
    let display_w = shown.as_ref().map(|name| {
        snap(SEGMENT_PADDING * 2.0 + Glyph::Display.size().0 + SEGMENT_GAP + fonts.measure(CALLOUT, name))
    });
    let controls_w = |fold: Fold| match fold {
        Fold::Full => {
            display_w.map_or(0.0, |w| w + CONTROL_GAP) + modes_w(true) + scales_w + icons_w + CONTROL_GAP * 2.0
        }
        Fold::Words => modes_w(true) + CONTROL_GAP + more_w,
        Fold::Symbols => modes_w(false) + CONTROL_GAP + more_w,
    };

    // The title keeps all it says while the controls fit beside it in some shape.
    let name_w = fonts.measure(HEADLINE, asked.name);
    let title_w = name_w + HEADER_GAP + DOT + DOT_GAP + fonts.measure(SMALL, asked.words);
    let room = |controls: f32| leave.x - CONTROL_GAP - controls - HEADER_GAP * 2.0 - TITLE_X;
    let fold = (!asked.bare).then(|| {
        [Fold::Full, Fold::Words, Fold::Symbols]
            .into_iter()
            .find(|fold| title_w <= room(controls_w(*fold)))
            .unwrap_or(Fold::Symbols)
    });
    let title_room = match fold {
        Some(fold) => room(controls_w(fold)),
        None => leave.x - HEADER_GAP * 2.0 - TITLE_X,
    };
    // Short of room it loses what the computer is doing, keeping the dot, and then the end of the name.
    let (name, says) = if title_w <= title_room {
        (asked.name.to_owned(), true)
    } else if name_w + HEADER_GAP + DOT <= title_room {
        (asked.name.to_owned(), false)
    } else {
        let room = (title_room - HEADER_GAP - DOT).max(0.0);
        (fonts.elide(HEADLINE, asked.name, room), false)
    };
    let dot = TITLE_X + fonts.measure(HEADLINE, &name) + HEADER_GAP + DOT / 2.0;
    let words = says.then(|| (dot + DOT / 2.0 + DOT_GAP, asked.words.to_owned()));

    let mut bar = Bar {
        toggle: R::new(TOGGLE.0, TOGGLE.1, TOGGLE.2, TOGGLE.2),
        name,
        dot,
        words,
        display: None,
        modes: None,
        scales: None,
        icons: None,
        more: None,
        leave: (leave, asked.leave),
    };
    let Some(fold) = fold else { return bar };

    // From the way out leftwards.
    let mut edge = leave.x - CONTROL_GAP;
    let mut take = |w: f32| {
        let r = R::new(snap(edge - w), top, w, CONTROL);
        edge = r.x - CONTROL_GAP;
        r
    };
    let inner = CONTROL - inset * 2.0;
    let modes = |r: R, titled: bool| {
        let watch = R::new(r.x + inset, r.y + inset, watch_w(titled), inner);
        let control = R::new(watch.right(), r.y + inset, control_w(titled), inner);
        Modes {
            r,
            watch,
            control,
            titled,
        }
    };
    match fold {
        Fold::Full => {
            let r = take(icons_w);
            let stats = R::new(r.x + inset, r.y + inset, icon, inner);
            bar.icons = Some(Icons {
                r,
                stats,
                full: R::new(stats.right(), r.y + inset, icon, inner),
            });
            let r = take(scales_w);
            let fit = R::new(r.x + inset, r.y + inset, fit_w, inner);
            bar.scales = Some(Scales {
                r,
                fit,
                actual: R::new(fit.right(), r.y + inset, actual_w, inner),
            });
            let r = take(modes_w(true));
            bar.modes = Some(modes(r, true));
            if let (Some(w), Some(name)) = (display_w, shown) {
                bar.display = Some((take(w), name));
            }
        }
        Fold::Words | Fold::Symbols => {
            let titled = fold == Fold::Words;
            bar.more = Some(take(more_w));
            let r = take(modes_w(titled));
            bar.modes = Some(modes(r, titled));
        }
    }
    bar
}

impl Bar {
    /// What of the band is at a point.
    pub(super) fn hit(&self, x: f32, y: f32) -> Option<Hit> {
        if self.toggle.contains(x, y) {
            return Some(Hit::Sidebar);
        }
        if self.leave.0.contains(x, y) {
            return Some(Hit::Leave);
        }
        if let Some((r, _)) = &self.display
            && r.contains(x, y)
        {
            return Some(Hit::Display);
        }
        if let Some(modes) = &self.modes
            && modes.r.contains(x, y)
        {
            // The whole capsule is one or the other: the nearer half of its edge too.
            return Some(if x < modes.control.x { Hit::Watch } else { Hit::Control });
        }
        if let Some(scales) = &self.scales
            && scales.r.contains(x, y)
        {
            return Some(if x < scales.actual.x { Hit::Fit } else { Hit::Actual });
        }
        if let Some(icons) = &self.icons
            && icons.r.contains(x, y)
        {
            return Some(if x < icons.full.x { Hit::Stats } else { Hit::FullScreen });
        }
        if let Some(more) = &self.more
            && more.contains(x, y)
        {
            return Some(Hit::More);
        }
        None
    }
}

/// How the band looks this frame.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Look {
    pub tone: Tone,
    pub dot: Ink,
    /// From watching, 0, to controlling, 1.
    pub mode: f32,
    /// From fitted, 0, to pixel for pixel, 1.
    pub fit: f32,
    pub stats_lit: f32,
    pub pressed: Option<Hit>,
    /// The menu that is open, by its button.
    pub open: Option<Hit>,
    pub can_control: bool,
    /// How large Control's arrow is: it swells for a moment where a click asked for it.
    pub zoom: f32,
    pub full_screen: bool,
    /// Over a picture that has the whole screen the band has a ground of its own.
    pub opaque: bool,
}

fn between(a: R, b: R, t: f32) -> R {
    R::new(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.w + (b.w - a.w) * t,
        a.h + (b.h - a.h) * t,
    )
}

/// The glass a control stands on.
fn face(p: &mut Painter, r: R, by: f32) {
    p.glass(r.x, r.y, r.w, r.h, r.h / 2.0, GLASS.faded(by), GLASS.faded(by));
}

/// The lit part of a capsule, under the segment that is chosen, and its small shadow.
fn lit(p: &mut Painter, r: R, ink: Ink, shadow: f32) {
    if shadow > 0.001 {
        p.shadow(r.x, r.y + 1.0, r.w, r.h, r.h / 2.0, 0.75, Ink::black(shadow));
    }
    p.fill(paint::capsule(r.x, r.y, r.w, r.h), ink);
}

/// How wide the band's start is, where the toggle stands by itself.
pub(super) const TOGGLE_ROOM: f32 = TITLE_X;

/// The toggle of the list of computers: a ring, washed under the pointer and more while pressed. It is painted
/// apart from the rest of the band, where it stands on it, because it stays over the list while that is out.
pub(super) fn toggle(p: &mut Painter, bar: &Bar, hover: f32, pressed: bool) {
    let line = p.hairline();
    let (cx, cy, r) = (bar.toggle.cx(), bar.toggle.cy(), bar.toggle.w / 2.0);
    let wash = if pressed { Ink::white(0.16) } else { Ink::white(0.10).faded(hover) };
    p.fill(paint::circle(cx, cy, r), wash);
    p.stroke(paint::circle(cx, cy, r - line / 2.0), Ink::white(0.16), line);
    p.glyph(Glyph::Sidebar, cx, cy, Ink::white(0.82), 1.0);
}

pub(super) fn paint(p: &mut Painter, fonts: &Fonts, bar: &Bar, look: &Look, width: f32) {
    let line = p.hairline();
    if look.opaque {
        p.rect(0.0, 0.0, width, BAND, GROUND);
        p.rect(0.0, BAND - line, width, line, CARD_STROKE);
    }

    // The computer and what it is doing.
    p.text(fonts, HEADLINE, &bar.name, TITLE_X, CENTRE, INK_ON_STAGE);
    p.fill(paint::circle(bar.dot, CENTRE, DOT / 2.0), look.dot);
    if let Some((x, words)) = &bar.words {
        p.text(fonts, SMALL, words, *x, CENTRE, SECONDARY_ON_STAGE);
    }

    if let Some((r, name)) = &bar.display {
        face(p, *r, 1.0);
        if look.pressed == Some(Hit::Display) || look.open == Some(Hit::Display) {
            p.fill(paint::capsule(r.x, r.y, r.w, r.h), FILL_PRESSED);
        }
        let glyph = Glyph::Display.size().0;
        let x = r.x + SEGMENT_PADDING;
        p.glyph(Glyph::Display, x + glyph / 2.0, CENTRE, PRIMARY, 1.0);
        p.text(fonts, CALLOUT, name, x + glyph + SEGMENT_GAP, CENTRE, PRIMARY);
    }

    if let Some(modes) = &bar.modes {
        // A computer that only lets itself be watched keeps the switch, dimmed.
        let by = if look.can_control { 1.0 } else { 0.4 };
        let t = look.mode.clamp(0.0, 1.0);
        face(p, modes.r, by);
        lit(
            p,
            between(modes.watch, modes.control, look.mode),
            SEGMENT.mix(look.tone.fill, t).faded(by),
            0.14 * (1.0 - t) * by,
        );
        let ink = PRIMARY.mix(SECONDARY, t).faded(by);
        let glyph = Glyph::Eye.size().0;
        let x = modes.watch.x + SEGMENT_PADDING;
        p.glyph(Glyph::Eye, x + glyph / 2.0, CENTRE, ink, 1.0);
        if modes.titled {
            p.text(fonts, CALLOUT, WATCH, x + glyph + SEGMENT_GAP, CENTRE, ink);
        }
        let ink = SECONDARY.mix(look.tone.ink, t).faded(by);
        let glyph = Glyph::Pointer.size().0;
        let x = modes.control.x + SEGMENT_PADDING;
        p.glyph(Glyph::Pointer, x + glyph / 2.0, CENTRE, ink, look.zoom);
        if modes.titled {
            p.text(fonts, CALLOUT, CONTROL_WORD, x + glyph + SEGMENT_GAP, CENTRE, ink);
        }
    }

    if let Some(scales) = &bar.scales {
        let t = look.fit.clamp(0.0, 1.0);
        face(p, scales.r, 1.0);
        lit(p, between(scales.fit, scales.actual, look.fit), SEGMENT, 0.14);
        p.text_centred(fonts, CALLOUT, FIT, scales.fit.cx(), CENTRE, PRIMARY.mix(SECONDARY, t));
        p.text_centred(fonts, CALLOUT, ACTUAL, scales.actual.cx(), CENTRE, SECONDARY.mix(PRIMARY, t));
    }

    if let Some(icons) = &bar.icons {
        face(p, icons.r, 1.0);
        let side = icons.stats.w.min(icons.stats.h);
        p.fill(
            paint::circle(icons.stats.cx(), icons.stats.cy(), side / 2.0),
            SEGMENT.faded(look.stats_lit),
        );
        p.glyph(Glyph::Stats, icons.stats.cx(), CENTRE, PRIMARY, 1.0);
        let glyph = if look.full_screen { Glyph::Shrink } else { Glyph::Expand };
        p.glyph(glyph, icons.full.cx(), CENTRE, PRIMARY, 1.0);
    }

    if let Some(more) = &bar.more {
        face(p, *more, 1.0);
        if look.pressed == Some(Hit::More) || look.open == Some(Hit::More) {
            p.fill(paint::capsule(more.x, more.y, more.w, more.h), FILL_PRESSED);
        }
        p.glyph(Glyph::More, more.cx(), CENTRE, PRIMARY, 1.0);
    }

    let (leave, words) = &bar.leave;
    face(p, *leave, 1.0);
    if look.pressed == Some(Hit::Leave) {
        p.fill(paint::capsule(leave.x, leave.y, leave.w, leave.h), FILL_PRESSED);
    }
    p.text_centred(fonts, CALLOUT, words, leave.cx(), CENTRE, PRIMARY);
}

#[cfg(test)]
mod tests {
    use super::*;

    fn asked(width: f32) -> Asked<'static> {
        Asked {
            width,
            scale: 1.25,
            name: "Studio",
            words: "Watching",
            display: Some("Studio Display"),
            bare: false,
            leave: "Disconnect",
        }
    }

    #[test]
    fn the_controls_fold_as_the_window_narrows() {
        let fonts = Fonts::load();
        if fonts.measure(CALLOUT, "a") == 0.0 {
            return;
        }
        let wide = lay(&fonts, &asked(1120.0));
        assert!(wide.display.is_some() && wide.scales.is_some() && wide.icons.is_some() && wide.more.is_none());
        assert!(wide.modes.as_ref().is_some_and(|modes| modes.titled));
        assert!(wide.words.is_some());
        // The way out ends ten points from the window's edge, and the controls stand in a row before it.
        assert!((wide.leave.0.right() - 1110.0).abs() < 1.0);
        let (display, _) = wide.display.as_ref().unwrap();
        let modes = wide.modes.as_ref().unwrap();
        assert!(display.right() < modes.r.x && modes.r.right() < wide.scales.as_ref().unwrap().r.x);

        let narrow = lay(&fonts, &asked(600.0));
        assert!(narrow.more.is_some() && narrow.scales.is_none() && narrow.display.is_none());
        assert!(narrow.modes.as_ref().is_some_and(|modes| modes.titled));

        let least = lay(&fonts, &asked(480.0));
        assert!(least.more.is_some());
        let modes = least.modes.as_ref().unwrap();
        assert!(modes.r.x > TITLE_X, "the switch stays on the band");
        assert_eq!(least.hit(modes.watch.cx(), CENTRE), Some(Hit::Watch));
        assert_eq!(least.hit(modes.control.cx(), CENTRE), Some(Hit::Control));
        assert_eq!(least.hit(28.0, 26.0), Some(Hit::Sidebar));
    }

    #[test]
    fn with_no_picture_there_is_only_the_way_out() {
        let fonts = Fonts::load();
        let bar = lay(
            &fonts,
            &Asked {
                bare: true,
                leave: "Cancel",
                ..asked(1120.0)
            },
        );
        assert!(bar.modes.is_none() && bar.more.is_none() && bar.display.is_none());
        assert_eq!(bar.hit(bar.leave.0.cx(), CENTRE), Some(Hit::Leave));
    }
}
