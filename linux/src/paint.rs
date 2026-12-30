//! Drawing for what Echo's window has round an open computer's picture: colours, type, shapes and glyphs, by a
//! painter that works in points and leaves premultiplied pixels for the renderer.
//!
//! Everything is laid out in points, as on a Mac; the painter multiplies by the window's scale, so a line a point
//! thick is a pixel and a quarter where the desktop is scaled by 1.25.

use ab_glyph::{Font, FontArc, FontVec, PxScale, ScaleFont, VariableFont};
use crate::output::output;
use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::fs;
use std::time::Duration;
use tiny_skia::{
    BlendMode, Color, FillRule, LineCap, LineJoin, Mask, Paint, Path, PathBuilder, Pixmap, Stroke, StrokeDash, Transform,
};

/// A colour and how much of it there is, not premultiplied.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Ink {
    pub r: f32,
    pub g: f32,
    pub b: f32,
    pub a: f32,
}

impl Ink {
    pub const CLEAR: Ink = Ink {
        r: 0.0,
        g: 0.0,
        b: 0.0,
        a: 0.0,
    };

    /// A colour by its hex number, whole.
    pub const fn rgb(hex: u32) -> Self {
        Self {
            r: ((hex >> 16) & 0xff) as f32 / 255.0,
            g: ((hex >> 8) & 0xff) as f32 / 255.0,
            b: (hex & 0xff) as f32 / 255.0,
            a: 1.0,
        }
    }

    pub const fn white(a: f32) -> Self {
        Self {
            r: 1.0,
            g: 1.0,
            b: 1.0,
            a,
        }
    }

    pub const fn black(a: f32) -> Self {
        Self {
            r: 0.0,
            g: 0.0,
            b: 0.0,
            a,
        }
    }

    /// The same colour, with this much of what there was of it.
    pub fn faded(self, by: f32) -> Self {
        Self {
            a: self.a * by.clamp(0.0, 1.0),
            ..self
        }
    }

    /// The colour between this and another: 0 is this, 1 the other. Mixed as light is, so a clear colour takes
    /// nothing from the hue of the one it gives way to.
    pub fn mix(self, other: Ink, t: f32) -> Self {
        let t = t.clamp(0.0, 1.0);
        let a = self.a + (other.a - self.a) * t;
        if a <= 0.0001 {
            return Ink::CLEAR;
        }
        let part = |from: f32, to: f32| (from * self.a + (to * other.a - from * self.a) * t) / a;
        Self {
            r: part(self.r, other.r),
            g: part(self.g, other.g),
            b: part(self.b, other.b),
            a,
        }
    }

    pub fn array(self) -> [f32; 4] {
        [self.r, self.g, self.b, self.a]
    }

    /// A colour written as `#rrggbb`.
    pub fn parse(text: &str) -> Option<Ink> {
        let hex = text.trim().trim_matches('"').strip_prefix('#')?;
        if hex.len() != 6 {
            return None;
        }
        u32::from_str_radix(hex, 16).ok().map(Ink::rgb)
    }

    /// What is read on this colour: white where white stands out enough, and else nearly black.
    pub fn ink_on(self) -> Ink {
        let linear = |part: f32| {
            if part <= 0.04045 {
                part / 12.92
            } else {
                ((part + 0.055) / 1.055).powf(2.4)
            }
        };
        let luminance = 0.2126 * linear(self.r) + 0.7152 * linear(self.g) + 0.0722 * linear(self.b);
        if 1.05 / (luminance + 0.05) >= 3.0 {
            Ink::white(1.0)
        } else {
            Ink::rgb(0x161618)
        }
    }

    fn color(self) -> Color {
        Color::from_rgba(
            self.r.clamp(0.0, 1.0),
            self.g.clamp(0.0, 1.0),
            self.b.clamp(0.0, 1.0),
            self.a.clamp(0.0, 1.0),
        )
        .unwrap_or(Color::TRANSPARENT)
    }
}

/// How heavy letters are: the three weights Echo's window writes in.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Weight {
    Regular,
    Medium,
    Semibold,
}

/// A way of writing: the size in points, the weight, room between letters, and whether digits keep one width.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Type {
    pub size: f32,
    pub weight: Weight,
    pub tracking: f32,
    pub tabular: bool,
}

impl Type {
    pub const fn new(size: f32, weight: Weight) -> Self {
        Self {
            size,
            weight,
            tracking: 0.0,
            tabular: false,
        }
    }

    pub const fn tracked(self, tracking: f32) -> Self {
        Self { tracking, ..self }
    }

    pub const fn tabular(self) -> Self {
        Self {
            tabular: true,
            ..self
        }
    }
}

/// The faces the window writes in: one family at three weights, and others for the letters it hasn't, as in a name in
/// Japanese.
pub struct Fonts {
    faces: [Option<FontArc>; 3],
    others: RefCell<HashMap<char, Option<FontArc>>>,
    /// Whether fontconfig answers: once it doesn't, no other letter waits for it.
    answers: Cell<bool>,
}

/// Where fontconfig finds the face for a pattern: its file, and which of the file's faces it is.
fn matched(pattern: &str) -> Option<(String, u32)> {
    // Not measured: it answers in milliseconds, but for the first time after fonts were installed.
    const LIMIT: Duration = Duration::from_secs(2);
    let said = output("fc-match", &["-f", "%{file}\n%{index}", pattern], 4096, LIMIT).ok()?;
    let said = String::from_utf8(said).ok()?;
    let (file, index) = said.split_once('\n')?;
    // The bits above the sixteenth say which of a variable face's named weights.
    Some((file.to_owned(), index.trim().parse::<u32>().ok()? & 0xffff))
}

fn opened((file, index): (String, u32)) -> Option<FontArc> {
    FontVec::try_from_vec_and_index(fs::read(file).ok()?, index).ok().map(FontArc::new)
}

/// Whether a letter is of a script written from right to left: Hebrew, Arabic and those between them.
fn leftward(ch: char) -> bool {
    matches!(ch, '\u{590}'..='\u{8ff}' | '\u{fb1d}'..='\u{fdff}' | '\u{fe70}'..='\u{feff}')
}

/// Letters in the order they stand from left to right: words written from right to left are turned round.
fn in_line(text: &str) -> Vec<char> {
    let mut line: Vec<char> = text.chars().collect();
    let mut at = 0;
    while at < line.len() {
        if !leftward(line[at]) {
            at += 1;
            continue;
        }
        // To the last such letter before one written the other way: what stands between words goes with them.
        let run = line[at..].iter().take_while(|ch| leftward(**ch) || !ch.is_alphanumeric());
        let long = run.enumerate().filter(|(_, ch)| leftward(**ch)).map(|(place, _)| place + 1).last().unwrap_or(1);
        line[at..at + long].reverse();
        at += long;
    }
    line
}

/// The family the window's other part is written in: Inter under the desktop's name for it, with every weight in
/// one file.
const VARIABLE: [&str; 4] = [
    "/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf",
    "/usr/share/fonts/inter/InterVariable.ttf",
    "/usr/share/fonts/TTF/InterVariable.ttf",
    "/usr/share/fonts/truetype/inter/InterVariable.ttf",
];

/// Families with a file a weight, for a computer without that one.
const FIXED: [[&str; 3]; 3] = [
    [
        "/usr/share/fonts/TTF/Inter-Regular.ttf",
        "/usr/share/fonts/TTF/Inter-Medium.ttf",
        "/usr/share/fonts/TTF/Inter-SemiBold.ttf",
    ],
    [
        "/usr/share/fonts/TTF/OpenSans-Regular.ttf",
        "/usr/share/fonts/TTF/OpenSans-Regular.ttf",
        "/usr/share/fonts/TTF/OpenSans-SemiBold.ttf",
    ],
    [
        "/usr/share/fonts/liberation/LiberationSans-Regular.ttf",
        "/usr/share/fonts/liberation/LiberationSans-Regular.ttf",
        "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
    ],
];

const WEIGHTS: [f32; 3] = [450.0, 570.0, 650.0];

impl Fonts {
    pub fn load() -> Self {
        for path in VARIABLE {
            let Ok(bytes) = fs::read(path) else { continue };
            let faces = WEIGHTS.map(|weight| {
                let mut font = FontVec::try_from_vec(bytes.clone()).ok()?;
                font.set_variation(b"wght", weight);
                Some(FontArc::new(font))
            });
            if faces.iter().all(Option::is_some) {
                return Self::of(faces);
            }
        }
        for family in FIXED {
            let faces = family.map(|path| fs::read(path).ok().and_then(|bytes| FontArc::try_from_vec(bytes).ok()));
            if faces.iter().all(Option::is_some) {
                return Self::of(faces);
            }
        }
        // Whatever the desktop writes in, at the one weight it is found in.
        let found = matched("sans-serif").and_then(opened);
        Self::of([found.clone(), found.clone(), found])
    }

    fn of(faces: [Option<FontArc>; 3]) -> Self {
        Self { faces, others: RefCell::default(), answers: Cell::new(true) }
    }

    /// The face a letter is written in: the family's own, or for one it hasn't, another of the desktop's that has it.
    fn face_for(&self, weight: Weight, ch: char) -> Option<FontArc> {
        let own = self.face(weight)?;
        if ch.is_ascii() || ch.is_whitespace() || own.glyph_id(ch).0 != 0 {
            return Some(own.clone());
        }
        let known = self.others.borrow().get(&ch).cloned();
        let other = known.unwrap_or_else(|| {
            let has = |font: &FontArc| font.glyph_id(ch).0 != 0;
            let loaded = self.others.borrow().values().flatten().find(|font| has(font)).cloned();
            let found = loaded.or_else(|| {
                let named = self.answers.get().then(|| matched(&format!("sans-serif:charset={:x}", ch as u32)))?;
                self.answers.set(named.is_some());
                named.and_then(opened).filter(has)
            });
            self.others.borrow_mut().insert(ch, found.clone());
            found
        });
        other.or_else(|| Some(own.clone()))
    }

    fn face(&self, weight: Weight) -> Option<&FontArc> {
        self.faces[match weight {
            Weight::Regular => 0,
            Weight::Medium => 1,
            Weight::Semibold => 2,
        }]
        .as_ref()
    }

    /// The scale that gives letters of `size`: the rasterizer counts a face's whole height where a size counts
    /// its em.
    fn px(font: &FontArc, size: f32) -> PxScale {
        PxScale::from(size * font.height_unscaled() / font.units_per_em().unwrap_or(1000.0))
    }

    fn advance(&self, weight: Weight, size: f32, ch: char) -> f32 {
        self.face_for(weight, ch).map_or(0.0, |font| font.as_scaled(Self::px(&font, size)).h_advance(font.glyph_id(ch)))
    }

    /// How wide words are, in points.
    pub fn measure(&self, ty: Type, text: &str) -> f32 {
        let Some(font) = self.face(ty.weight) else {
            return 0.0;
        };
        let scaled = font.as_scaled(Self::px(font, ty.size));
        let cell = digit_cell(&scaled, ty);
        text.chars()
            .map(|ch| {
                let advance = self.advance(ty.weight, ty.size, ch);
                let step = if ty.tabular && ch.is_ascii_digit() {
                    cell
                } else {
                    advance
                };
                step + ty.tracking
            })
            .sum()
    }

    /// The words, cut short with an ellipsis where they are wider than `room`.
    pub fn elide(&self, ty: Type, text: &str, room: f32) -> String {
        if self.measure(ty, text) <= room {
            return text.to_owned();
        }
        let mut kept: Vec<char> = text.chars().collect();
        while !kept.is_empty() {
            kept.pop();
            let cut = format!("{}…", kept.iter().collect::<String>().trim_end());
            if self.measure(ty, &cut) <= room {
                return cut;
            }
        }
        "…".to_owned()
    }

    /// The words on as many lines as they take in `room`, each line about as wide as the others.
    pub fn balanced(&self, ty: Type, text: &str, room: f32) -> Vec<String> {
        let lines = self.wrap(ty, text, room);
        if lines.len() < 2 {
            return lines;
        }
        // The narrowest room that still takes no more lines.
        let widest = text.split_whitespace().map(|word| self.measure(ty, word)).fold(0.0, f32::max);
        let (mut low, mut high) = (widest.min(room), room);
        for _ in 0..12 {
            let middle = (low + high) / 2.0;
            if self.wrap(ty, text, middle).len() <= lines.len() {
                high = middle;
            } else {
                low = middle;
            }
        }
        self.wrap(ty, text, high)
    }

    /// The words on as many lines as they take in `room`, each line as full as it gets. A word wider than a line is cut
    /// short.
    pub fn wrap(&self, ty: Type, text: &str, room: f32) -> Vec<String> {
        let mut lines = Vec::new();
        let mut line = String::new();
        for word in text.split_whitespace() {
            let word = self.elide(ty, word, room);
            let longer = if line.is_empty() {
                word.clone()
            } else {
                format!("{line} {word}")
            };
            if line.is_empty() || self.measure(ty, &longer) <= room {
                line = longer;
            } else {
                lines.push(std::mem::replace(&mut line, word));
            }
        }
        if !line.is_empty() {
            lines.push(line);
        }
        lines
    }
}

/// The width every digit is given where digits keep one width: the widest one's.
fn digit_cell<F: Font>(scaled: &ab_glyph::PxScaleFont<&F>, ty: Type) -> f32 {
    if !ty.tabular {
        return 0.0;
    }
    ('0'..='9')
        .map(|digit| scaled.h_advance(scaled.glyph_id(digit)))
        .fold(0.0, f32::max)
}

/// A rectangle with round corners.
pub fn rounded(x: f32, y: f32, w: f32, h: f32, radius: f32) -> Option<Path> {
    if w <= 0.0 || h <= 0.0 {
        return None;
    }
    let r = radius.min(w / 2.0).min(h / 2.0).max(0.0);
    // How far from a corner a curve's handle stands, for a quarter of a circle.
    let k = r * 0.447_715_25;
    let mut path = PathBuilder::new();
    path.move_to(x + r, y);
    path.line_to(x + w - r, y);
    path.cubic_to(x + w - k, y, x + w, y + k, x + w, y + r);
    path.line_to(x + w, y + h - r);
    path.cubic_to(x + w, y + h - k, x + w - k, y + h, x + w - r, y + h);
    path.line_to(x + r, y + h);
    path.cubic_to(x + k, y + h, x, y + h - k, x, y + h - r);
    path.line_to(x, y + r);
    path.cubic_to(x, y + k, x + k, y, x + r, y);
    path.close();
    path.finish()
}

/// A rectangle whose short sides are half circles.
pub fn capsule(x: f32, y: f32, w: f32, h: f32) -> Option<Path> {
    rounded(x, y, w, h, w.min(h) / 2.0)
}

pub fn circle(cx: f32, cy: f32, r: f32) -> Option<Path> {
    PathBuilder::from_circle(cx, cy, r)
}

/// A path as a drawing writes it: `M L H V Q C Z`, each with whole coordinates, parted by spaces.
pub fn svg(d: &str) -> Option<Path> {
    let mut path = PathBuilder::new();
    let mut tokens = d.split_whitespace().peekable();
    let (mut x, mut y) = (0.0_f32, 0.0_f32);
    let mut command = ' ';
    while let Some(token) = tokens.peek() {
        let first = token.chars().next()?;
        if token.len() == 1 && first.is_ascii_alphabetic() {
            command = first;
            tokens.next();
            if command == 'Z' {
                path.close();
            }
            continue;
        }
        let mut number = || tokens.next()?.parse::<f32>().ok();
        match command {
            'M' => {
                (x, y) = (number()?, number()?);
                path.move_to(x, y);
                command = 'L';
            }
            'L' => {
                (x, y) = (number()?, number()?);
                path.line_to(x, y);
            }
            'H' => {
                x = number()?;
                path.line_to(x, y);
            }
            'V' => {
                y = number()?;
                path.line_to(x, y);
            }
            'Q' => {
                let (x1, y1) = (number()?, number()?);
                (x, y) = (number()?, number()?);
                path.quad_to(x1, y1, x, y);
            }
            'C' => {
                let (x1, y1, x2, y2) = (number()?, number()?, number()?, number()?);
                (x, y) = (number()?, number()?);
                path.cubic_to(x1, y1, x2, y2, x, y);
            }
            _ => return None,
        }
    }
    path.finish()
}

/// The small drawings the window has.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Glyph {
    /// A window with its side marked: shows and hides the list of computers.
    Sidebar,
    /// Watching.
    Eye,
    /// Controlling.
    Pointer,
    /// A display.
    Display,
    /// The numbers of a visit.
    Stats,
    /// Taking the whole screen.
    Expand,
    /// Leaving the whole screen.
    Shrink,
    /// More, in a menu.
    More,
    /// The one of several that is chosen.
    Check,
    Lock,
    /// Sends what is typed.
    Arrow,
    /// Something went wrong.
    Alert,
    /// A computer on a desk.
    Desktop,
    /// A computer that folds.
    Laptop,
    /// A computer that is a box on a desk.
    Box,
    Phone,
    Tablet,
    /// Settings.
    Gear,
    /// Pairing.
    Link,
    /// A speaker: by itself, playing, silent, and with something wrong.
    Speaker,
    SpeakerWaves,
    SpeakerSlash,
    SpeakerAlert,
}

/// The speaker itself, 7 points wide and 11 high from its own corner.
const SPEAKER: &str = "M 0.8 3.4 H 3 L 6.1 0.8 Q 7 0.1 7 1.2 V 9.6 Q 7 10.7 6.1 10 L 3 7.4 H 0.8 Q 0 7.4 0 6.6 V 4.2 \
     Q 0 3.4 0.8 3.4 Z";

impl Glyph {
    /// The room it takes, in points.
    pub fn size(self) -> (f32, f32) {
        match self {
            Glyph::Sidebar => (15.0, 11.5),
            Glyph::Eye => (16.2, 10.3),
            Glyph::Pointer => (7.6, 12.2),
            Glyph::Display => (14.0, 12.0),
            Glyph::Stats => (13.75, 14.4),
            Glyph::Expand | Glyph::Shrink => (13.0, 13.0),
            Glyph::More => (14.0, 4.0),
            Glyph::Check => (12.0, 12.0),
            Glyph::Lock => (12.0, 13.0),
            Glyph::Arrow => (12.0, 10.0),
            Glyph::Alert => (12.0, 12.0),
            Glyph::Desktop => (16.0, 14.0),
            Glyph::Laptop => (18.0, 12.0),
            Glyph::Box => (16.5, 8.25),
            Glyph::Phone => (9.0, 15.0),
            Glyph::Tablet => (11.5, 14.85),
            Glyph::Gear => (15.0, 15.0),
            Glyph::Link => (15.0, 15.0),
            Glyph::Speaker => (7.0, 10.8),
            Glyph::SpeakerWaves | Glyph::SpeakerAlert => (14.0, 10.8),
            Glyph::SpeakerSlash => (13.0, 12.4),
        }
    }
}

/// Paints one glyph: its paths are in the glyph's own units, `k` of them to a point.
struct Pen<'a> {
    pix: &'a mut Pixmap,
    transform: Transform,
    k: f32,
    ink: Ink,
}

impl Pen<'_> {
    fn paint(&self) -> Paint<'static> {
        let mut paint = Paint::default();
        paint.set_color(self.ink.color());
        paint.anti_alias = true;
        paint
    }

    /// A line `weight` points thick along a path.
    fn stroke(&mut self, d: &str, weight: f32) {
        let Some(path) = svg(d) else { return };
        let stroke = Stroke {
            width: weight / self.k,
            line_cap: LineCap::Round,
            line_join: LineJoin::Round,
            ..Stroke::default()
        };
        self.pix.stroke_path(&path, &self.paint(), &stroke, self.transform, None);
    }

    fn fill(&mut self, d: &str) {
        if let Some(path) = svg(d) {
            self.pix
                .fill_path(&path, &self.paint(), FillRule::Winding, self.transform, None);
        }
    }

    /// The same pen, so many of the drawing's units further on.
    fn moved(&mut self, x: f32, y: f32) -> Pen<'_> {
        Pen { pix: self.pix, transform: self.transform.pre_translate(x, y), k: self.k, ink: self.ink }
    }

    /// Fills a path but for a band so many points wide along a line, which is left clear.
    fn fill_but(&mut self, path: Option<Path>, line: &str, weight: f32) {
        let (Some(path), Some(line)) = (path, svg(line)) else { return };
        let band = Stroke { width: weight / self.k, line_cap: LineCap::Round, ..Stroke::default() };
        let (Some(mut mask), Some(band)) = (Mask::new(self.pix.width(), self.pix.height()), line.stroke(&band, 4.0))
        else {
            return;
        };
        mask.fill_path(&band, FillRule::Winding, true, self.transform);
        mask.invert();
        self.pix.fill_path(&path, &self.paint(), FillRule::Winding, self.transform, Some(&mask));
    }

    fn dot(&mut self, cx: f32, cy: f32, r: f32) {
        if let Some(path) = circle(cx, cy, r) {
            self.pix
                .fill_path(&path, &self.paint(), FillRule::Winding, self.transform, None);
        }
    }

    /// A disc with a round hole in its middle.
    fn ring(&mut self, cx: f32, cy: f32, r: f32, hole: f32) {
        let mut path = PathBuilder::new();
        path.push_circle(cx, cy, r);
        path.push_circle(cx, cy, hole);
        if let Some(path) = path.finish() {
            self.pix
                .fill_path(&path, &self.paint(), FillRule::EvenOdd, self.transform, None);
        }
    }

    fn outline(&mut self, x: f32, y: f32, w: f32, h: f32, radius: f32, weight: f32) {
        let Some(path) = rounded(x, y, w, h, radius) else {
            return;
        };
        let stroke = Stroke {
            width: weight / self.k,
            line_join: LineJoin::Round,
            ..Stroke::default()
        };
        self.pix.stroke_path(&path, &self.paint(), &stroke, self.transform, None);
    }
}

/// What a layer is painted on: so many points wide and high, at the window's scale.
pub struct Painter {
    pix: Pixmap,
    scale: f32,
}

impl Painter {
    pub fn new(width: f32, height: f32, scale: f32) -> Option<Self> {
        let w = (width * scale).ceil().clamp(1.0, 16384.0) as u32;
        let h = (height * scale).ceil().clamp(1.0, 16384.0) as u32;
        Pixmap::new(w, h).map(|pix| Self { pix, scale })
    }

    /// Its size in pixels.
    pub fn size(&self) -> (u32, u32) {
        (self.pix.width(), self.pix.height())
    }

    /// Its pixels: premultiplied RGBA.
    pub fn data(&self) -> &[u8] {
        self.pix.data()
    }

    /// The point nearest to `v` that falls on a whole pixel, so an edge there is sharp.
    pub fn snap(&self, v: f32) -> f32 {
        (v * self.scale).round() / self.scale
    }

    /// How thick a line of one pixel is, in points.
    pub fn hairline(&self) -> f32 {
        1.0 / self.scale
    }

    fn transform(&self) -> Transform {
        Transform::from_scale(self.scale, self.scale)
    }

    fn paint(ink: Ink) -> Paint<'static> {
        let mut paint = Paint::default();
        paint.set_color(ink.color());
        paint.anti_alias = true;
        paint
    }

    pub fn fill(&mut self, path: Option<Path>, ink: Ink) {
        if let Some(path) = path
            && ink.a > 0.0
        {
            self.pix
                .fill_path(&path, &Self::paint(ink), FillRule::Winding, self.transform(), None);
        }
    }

    /// A line `width` points thick along a path, half of it to either side.
    pub fn stroke(&mut self, path: Option<Path>, ink: Ink, width: f32) {
        if let Some(path) = path
            && ink.a > 0.0
        {
            let stroke = Stroke {
                width,
                line_cap: LineCap::Round,
                line_join: LineJoin::Round,
                ..Stroke::default()
            };
            self.pix
                .stroke_path(&path, &Self::paint(ink), &stroke, self.transform(), None);
        }
    }

    /// A line of dashes along a path: each `dash` points long, with `gap` between one and the next.
    pub fn dashed(&mut self, path: Option<Path>, ink: Ink, width: f32, dash: f32, gap: f32) {
        if let Some(path) = path
            && ink.a > 0.0
        {
            let stroke = Stroke {
                width,
                dash: StrokeDash::new(vec![dash, gap], 0.0),
                ..Stroke::default()
            };
            self.pix
                .stroke_path(&path, &Self::paint(ink), &stroke, self.transform(), None);
        }
    }

    /// Takes away what is painted under a path, leaving the layer clear there.
    pub fn erase(&mut self, path: Option<Path>) {
        if let Some(path) = path {
            let mut paint = Self::paint(Ink::black(1.0));
            paint.blend_mode = BlendMode::DestinationOut;
            self.pix
                .fill_path(&path, &paint, FillRule::Winding, self.transform(), None);
        }
    }

    /// A line `weight` points thick along a path written in units of its own, `k` points to a unit, from the
    /// corner the drawing starts at.
    pub fn stroke_at(&mut self, d: &str, x: f32, y: f32, k: f32, weight: f32, ink: Ink) {
        let s = self.scale;
        let mut pen = Pen {
            pix: &mut self.pix,
            transform: Transform::from_row(k * s, 0.0, 0.0, k * s, x * s, y * s),
            k,
            ink,
        };
        pen.stroke(d, weight);
    }

    /// A path written in units of its own, filled.
    pub fn fill_at(&mut self, d: &str, x: f32, y: f32, k: f32, ink: Ink) {
        let s = self.scale;
        let mut pen = Pen {
            pix: &mut self.pix,
            transform: Transform::from_row(k * s, 0.0, 0.0, k * s, x * s, y * s),
            k,
            ink,
        };
        pen.fill(d);
    }

    /// A rectangle filled to whole pixels.
    pub fn rect(&mut self, x: f32, y: f32, w: f32, h: f32, ink: Ink) {
        let (x0, y0) = (self.snap(x), self.snap(y));
        let (x1, y1) = (self.snap(x + w), self.snap(y + h));
        self.fill(rounded(x0, y0, x1 - x0, y1 - y0, 0.0), ink);
    }

    /// The glass a control stands on: a face, and a line a point thick on its edge.
    pub fn glass(&mut self, x: f32, y: f32, w: f32, h: f32, radius: f32, face: Ink, edge: Ink) {
        self.fill(rounded(x, y, w, h, radius), face);
        self.stroke(rounded(x, y, w, h, radius), edge, 1.0);
    }

    /// A soft shadow of a rectangle with round corners, fading over `blur` points to either side of its edge.
    pub fn shadow(&mut self, x: f32, y: f32, w: f32, h: f32, radius: f32, blur: f32, ink: Ink) {
        let s = self.scale;
        let (x, y, w, h, radius, blur) = (x * s, y * s, w * s, h * s, radius * s, (blur * s).max(1.0));
        let (pw, ph) = (self.pix.width() as i32, self.pix.height() as i32);
        let x0 = ((x - blur).floor() as i32).clamp(0, pw);
        let x1 = ((x + w + blur).ceil() as i32).clamp(0, pw);
        let y0 = ((y - blur).floor() as i32).clamp(0, ph);
        let y1 = ((y + h + blur).ceil() as i32).clamp(0, ph);
        let (half_w, half_h) = (w / 2.0, h / 2.0);
        let (cx, cy) = (x + half_w, y + half_h);
        let r = radius.min(half_w).min(half_h);
        let data = self.pix.data_mut();
        for py in y0..y1 {
            for px in x0..x1 {
                let qx = (px as f32 + 0.5 - cx).abs() - half_w + r;
                let qy = (py as f32 + 0.5 - cy).abs() - half_h + r;
                let outside = (qx.max(0.0).powi(2) + qy.max(0.0).powi(2)).sqrt();
                let d = outside + qx.max(qy).min(0.0) - r;
                let u = (0.5 - d / (2.0 * blur)).clamp(0.0, 1.0);
                let a = ink.a * u * u * (3.0 - 2.0 * u);
                if a > 0.001 {
                    blend(data, pw, px, py, ink, a);
                }
            }
        }
    }

    /// Words from `x`, standing in the middle of a line whose middle is at `cy`. Returns how wide they came.
    pub fn text(&mut self, fonts: &Fonts, ty: Type, text: &str, x: f32, cy: f32, ink: Ink) -> f32 {
        let Some(font) = fonts.face(ty.weight) else {
            return 0.0;
        };
        let s = self.scale;
        let px = Fonts::px(font, ty.size * s);
        let scaled = font.as_scaled(px);
        let cell = digit_cell(&scaled, ty);
        // Letters stand on a whole pixel, as the desktop's own do.
        let baseline = (cy * s + (scaled.ascent() + scaled.descent()) / 2.0).round();
        let start = (x * s).round();
        let mut pen = start;
        let width = self.pix.width() as i32;
        let height = self.pix.height() as i32;
        let data = self.pix.data_mut();
        for ch in in_line(text) {
            let Some(face) = fonts.face_for(ty.weight, ch) else { continue };
            let px = Fonts::px(&face, ty.size * s);
            let id = face.glyph_id(ch);
            let advance = face.as_scaled(px).h_advance(id);
            let (lead, step) = if ty.tabular && ch.is_ascii_digit() {
                ((cell - advance) / 2.0, cell)
            } else {
                (0.0, advance)
            };
            let glyph = id.with_scale_and_position(px, ab_glyph::point(pen + lead, baseline));
            if let Some(outline) = face.outline_glyph(glyph) {
                let bounds = outline.px_bounds();
                let (left, top) = (bounds.min.x as i32, bounds.min.y as i32);
                outline.draw(|gx, gy, coverage| {
                    let (px, py) = (left + gx as i32, top + gy as i32);
                    let a = ink.a * coverage.clamp(0.0, 1.0);
                    if a > 0.002 && px >= 0 && py >= 0 && px < width && py < height {
                        blend(data, width, px, py, ink, a);
                    }
                });
            }
            pen += step + ty.tracking * s;
        }
        (pen - start) / s
    }

    /// Words with their middle at `cx`.
    pub fn text_centred(&mut self, fonts: &Fonts, ty: Type, text: &str, cx: f32, cy: f32, ink: Ink) {
        let width = fonts.measure(ty, text);
        self.text(fonts, ty, text, cx - width / 2.0, cy, ink);
    }

    /// Words ending at `right`.
    pub fn text_ending(&mut self, fonts: &Fonts, ty: Type, text: &str, right: f32, cy: f32, ink: Ink) {
        let width = fonts.measure(ty, text);
        self.text(fonts, ty, text, right - width, cy, ink);
    }

    /// A glyph with its middle at a point, `zoom` times its size.
    pub fn glyph(&mut self, glyph: Glyph, cx: f32, cy: f32, ink: Ink, zoom: f32) {
        let (w, h) = glyph.size();
        // How many of the drawing's units make a point.
        let k = match glyph {
            Glyph::Sidebar => 15.0 / 17.0,
            Glyph::Box => 16.5 / 62.0,
            Glyph::Tablet => 11.5 / 24.0,
            _ => 1.0,
        } * zoom;
        let (x, y) = (cx - w * zoom / 2.0, cy - h * zoom / 2.0);
        let s = self.scale;
        let mut pen = Pen {
            pix: &mut self.pix,
            transform: Transform::from_row(k * s, 0.0, 0.0, k * s, x * s, y * s),
            k: k / zoom,
            ink,
        };
        match glyph {
            Glyph::Sidebar => pen.stroke(
                "M 3.75 0.75 H 13.25 Q 16.25 0.75 16.25 3.75 V 9.25 Q 16.25 12.25 13.25 12.25 H 3.75 \
                 Q 0.75 12.25 0.75 9.25 V 3.75 Q 0.75 0.75 3.75 0.75 Z M 6.1 0.75 V 12.25 M 2.5 3.7 H 4.2 \
                 M 2.5 5.5 H 4.2 M 2.5 7.3 H 4.2",
                1.3,
            ),
            Glyph::Eye => {
                pen.stroke(
                    "M 0.7 5.15 C 2.6 2.1 5.2 0.65 8.1 0.65 C 11 0.65 13.6 2.1 15.5 5.15 \
                     C 13.6 8.2 11 9.65 8.1 9.65 C 5.2 9.65 2.6 8.2 0.7 5.15 Z",
                    1.2,
                );
                pen.ring(8.1, 5.15, 2.9, 1.1);
            }
            Glyph::Pointer => {
                pen.fill("M 0 0 V 10.31 L 2.486 7.955 L 4.384 12.204 L 6.102 11.436 L 4.249 7.277 H 7.594 Z")
            }
            Glyph::Display => {
                pen.outline(0.6, 0.6, 12.8, 8.3, 1.8, 1.2);
                pen.fill("M 5.6 8.9 H 8.4 V 10.7 H 5.6 Z");
                pen.stroke("M 4.2 11.3 H 9.8", 1.2);
            }
            Glyph::Stats => pen.stroke(
                "M 0.55 7.5 H 3.4 L 5.3 0.6 L 7.4 13.8 L 9.5 3.75 L 10.6 7.5 H 13.2",
                1.15,
            ),
            Glyph::Expand => {
                pen.stroke("M 0.6 5.9 V 0.6 H 5.9 M 12.4 7.1 V 12.4 H 7.1", 1.2);
                pen.stroke("M 0.6 0.6 L 5.55 5.55 M 12.4 12.4 L 7.45 7.45", 1.2);
            }
            Glyph::Shrink => {
                pen.stroke("M 0.9 5.5 H 5.5 V 0.9 M 12.1 7.5 H 7.5 V 12.1", 1.2);
                pen.stroke("M 0.6 0.6 L 5.5 5.5 M 12.4 12.4 L 7.5 7.5", 1.2);
            }
            Glyph::More => {
                pen.dot(2.0, 2.0, 1.4);
                pen.dot(7.0, 2.0, 1.4);
                pen.dot(12.0, 2.0, 1.4);
            }
            Glyph::Check => pen.stroke("M 2.2 6.6 L 4.9 9.6 L 9.8 2.6", 1.5),
            Glyph::Lock => {
                pen.stroke(
                    "M 3.6 5.6 V 4 C 3.6 2.674 4.674 1.6 6 1.6 C 7.326 1.6 8.4 2.674 8.4 4 V 5.6",
                    1.4,
                );
                pen.fill(
                    "M 3.2 5.6 H 8.8 Q 10.2 5.6 10.2 7 V 10.4 Q 10.2 11.8 8.8 11.8 H 3.2 Q 1.8 11.8 1.8 10.4 \
                     V 7 Q 1.8 5.6 3.2 5.6 Z",
                );
            }
            Glyph::Arrow => pen.stroke("M 1 5 H 11 M 6.8 0.9 L 11 5 L 6.8 9.1", 1.8),
            Glyph::Alert => {
                pen.ring(6.0, 6.0, 6.0, 0.0);
            }
            Glyph::Desktop => {
                pen.outline(0.65, 0.65, 14.7, 9.6, 1.9, 1.3);
                pen.fill("M 6.3 10.2 H 9.7 V 12.4 H 6.3 Z");
                pen.stroke("M 4.6 13.2 H 11.4", 1.3);
            }
            Glyph::Laptop => {
                pen.outline(2.65, 0.65, 12.7, 8.6, 1.6, 1.3);
                pen.stroke("M 0.8 11.2 H 17.2", 1.5);
            }
            Glyph::Box => {
                pen.stroke(
                    "M 7 1 H 55 Q 61 1 61 7 V 24 Q 61 30 55 30 H 7 Q 1 30 1 24 V 7 Q 1 1 7 1 Z M 9 17.5 V 23.5 \
                     M 14 17.5 V 23.5 M 20 20.5 H 31",
                    1.15,
                );
                pen.dot(51.5, 20.5, 2.2);
            }
            Glyph::Phone => {
                pen.outline(0.65, 0.65, 7.7, 13.7, 2.1, 1.3);
                pen.stroke("M 3.6 2.6 H 5.4", 1.1);
            }
            Glyph::Tablet => {
                // Its glass, faintly, under its edge.
                let whole = pen.ink;
                pen.ink = whole.faded(0.3);
                pen.fill("M 5 1 H 19 Q 23 1 23 5 V 26 Q 23 30 19 30 H 5 Q 1 30 1 26 V 5 Q 1 1 5 1 Z");
                pen.ink = whole;
                pen.stroke(
                    "M 5 1 H 19 Q 23 1 23 5 V 26 Q 23 30 19 30 H 5 Q 1 30 1 26 V 5 Q 1 1 5 1 Z M 9.5 26.6 H 14.5",
                    1.15,
                );
            }
            Glyph::Gear => {
                // The edge of a wheel with eight teeth, one of them up, round a ring.
                let (middle, tip, root) = (7.5, 6.85, 5.25);
                let (tip_half, root_half) = (9.0_f32.to_radians(), 14.0_f32.to_radians());
                let mut edge = String::new();
                for tooth in 0..8 {
                    let at = std::f32::consts::TAU * tooth as f32 / 8.0 - std::f32::consts::FRAC_PI_2;
                    let corners = [(at - root_half, root), (at - tip_half, tip), (at + tip_half, tip), (at + root_half, root)];
                    for (corner, (angle, radius)) in corners.into_iter().enumerate() {
                        let (sin, cos) = angle.sin_cos();
                        let to = if tooth == 0 && corner == 0 { 'M' } else { 'L' };
                        edge.push_str(&format!("{to} {:.3} {:.3} ", middle + radius * cos, middle + radius * sin));
                    }
                }
                edge.push('Z');
                pen.stroke(&edge, 1.2);
                pen.ring(middle, middle, 2.95, 1.75);
            }
            Glyph::Link => {
                pen.stroke(
                    "M 6.4 8.6 C 7.6 9.8 9.4 9.8 10.6 8.6 L 12.9 6.3 C 14.1 5.1 14.1 3.3 12.9 2.1 \
                     C 11.7 0.9 9.9 0.9 8.7 2.1 L 8 2.8",
                    1.3,
                );
                pen.stroke(
                    "M 8.6 6.4 C 7.4 5.2 5.6 5.2 4.4 6.4 L 2.1 8.7 C 0.9 9.9 0.9 11.7 2.1 12.9 \
                     C 3.3 14.1 5.1 14.1 6.3 12.9 L 7 12.2",
                    1.3,
                );
            }
            Glyph::Speaker => pen.fill(SPEAKER),
            Glyph::SpeakerWaves => {
                pen.fill(SPEAKER);
                pen.stroke("M 9.4 3.1 C 10.7 4.36 10.7 6.44 9.4 7.7 M 11.5 1.1 C 13.92 3.46 13.92 7.34 11.5 9.7", 1.3);
            }
            Glyph::SpeakerSlash => {
                pen.moved(2.6, 0.8).fill_but(svg(SPEAKER), "M -1.2 -1 L 10.4 10", 1.5);
                pen.stroke("M 0.7 0.7 L 12.3 11.7", 1.3);
            }
            Glyph::SpeakerAlert => {
                pen.fill_but(svg(SPEAKER), "M 10.4 7.4 V 7.41", 9.2);
                pen.fill_but(circle(10.4, 7.4, 3.5), "M 10.4 5.5 V 7.6 M 10.4 9.3 V 9.31", 1.1);
            }
        }
    }

    /// A mark in a glyph of another colour: the stroke of an exclamation mark.
    pub fn mark(&mut self, cx: f32, cy: f32, ink: Ink) {
        self.stroke(svg(&format!("M {cx} {} V {}", cy - 2.9, cy + 0.6)), ink, 1.4);
        self.fill(circle(cx, cy + 2.9, 0.85), ink);
    }

    /// Spokes round a middle, the one that leads the brightest: turning, something is under way.
    pub fn spinner(&mut self, cx: f32, cy: f32, radius: f32, step: usize, ink: Ink) {
        const SPOKES: usize = 8;
        for spoke in 0..SPOKES {
            let angle = std::f32::consts::TAU * spoke as f32 / SPOKES as f32 - std::f32::consts::FRAC_PI_2;
            let (sin, cos) = angle.sin_cos();
            // How long ago the lead was at this spoke.
            let behind = (step % SPOKES + SPOKES - spoke) % SPOKES;
            let strength = 1.0 - 0.78 * behind as f32 / (SPOKES - 1) as f32;
            let path = svg(&format!(
                "M {:.3} {:.3} L {:.3} {:.3}",
                cx + cos * radius * 0.5,
                cy + sin * radius * 0.5,
                cx + cos * radius,
                cy + sin * radius
            ));
            self.stroke(path, ink.faded(strength), radius * 0.26);
        }
    }
}

/// Lays a colour over one pixel.
fn blend(data: &mut [u8], width: i32, px: i32, py: i32, ink: Ink, a: f32) {
    let at = ((py * width + px) * 4) as usize;
    let Some(pixel) = data.get_mut(at..at + 4) else {
        return;
    };
    let under = 1.0 - a;
    let over = [ink.r * a, ink.g * a, ink.b * a, a];
    for (part, over) in pixel.iter_mut().zip(over) {
        *part = (over * 255.0 + f32::from(*part) * under).round().min(255.0) as u8;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_path_is_read_as_it_is_written() {
        let path = svg("M 1 2 H 5 V 6 L 1 6 Z").unwrap();
        let bounds = path.bounds();
        assert_eq!((bounds.left(), bounds.top(), bounds.right(), bounds.bottom()), (1.0, 2.0, 5.0, 6.0));
        assert!(svg("M 1 2 X 3").is_none());
    }

    #[test]
    fn a_colour_between_two_is_mixed_as_light() {
        let half = Ink::white(0.0).mix(Ink::rgb(0xff0000), 0.5);
        assert!((half.a - 0.5).abs() < 0.001);
        assert!((half.r - 1.0).abs() < 0.001 && half.g.abs() < 0.001);
    }

    #[test]
    fn what_is_read_on_a_colour_stands_out() {
        assert_eq!(Ink::rgb(0x0091ff).ink_on(), Ink::white(1.0));
        assert_eq!(Ink::rgb(0x77baf3).ink_on(), Ink::rgb(0x161618));
        assert_eq!(Ink::rgb(0xffd600).ink_on(), Ink::rgb(0x161618));
    }

    #[test]
    fn a_name_written_from_right_to_left_starts_at_its_right() {
        let line = |text: &str| in_line(text).into_iter().collect::<String>();
        assert_eq!(line("Mac של דנה 2"), "Mac הנד לש 2");
        assert_eq!(line("Studio"), "Studio");
    }

    #[test]
    fn a_letter_the_family_hasnt_is_written_in_another() {
        let fonts = Fonts::load();
        let named = matched("sans-serif:charset=65e5").and_then(opened);
        let Some(other) = named.filter(|font| font.glyph_id('日').0 != 0) else {
            eprintln!("not checked: no font here has the letter");
            return;
        };
        let face = fonts.face_for(Weight::Regular, '日').unwrap();
        assert_eq!(face.glyph_id('日'), other.glyph_id('日'));
    }

    #[test]
    fn words_keep_to_their_room() {
        let fonts = Fonts::load();
        let ty = Type::new(13.0, Weight::Regular);
        if fonts.measure(ty, "a") == 0.0 {
            return;
        }
        let cut = fonts.elide(ty, "A computer with a long name", 60.0);
        assert!(cut.ends_with('…') && fonts.measure(ty, &cut) <= 60.0);
        let long = "Connecting to a-computer-with-a-name-longer-than-a-line";
        for lines in [fonts.wrap(ty, long, 120.0), fonts.balanced(ty, long, 120.0)] {
            assert!(lines.len() > 1 && lines.iter().all(|line| fonts.measure(ty, line) <= 120.0));
        }
        let lines = fonts.balanced(ty, "Unlock it at Studio, and the picture comes back by itself.", 200.0);
        assert!(lines.len() >= 2);
        assert!(lines.iter().all(|line| fonts.measure(ty, line) <= 200.0));
    }
}
