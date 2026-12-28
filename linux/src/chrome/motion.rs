//! How the window's parts move: the curves a Mac's Echo moves by, a value that goes from one place to another in
//! a set time, and a spring.

use std::time::{Duration, Instant};

/// The way a value gets from where it was to where it goes.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Curve {
    /// Fast at first, then long in settling.
    Strong,
    /// Gently off and gently in.
    Ease,
    /// A ring going out from Echo's mark.
    Rings,
}

impl Curve {
    /// How far along a move is when this much of its time has gone.
    pub fn at(self, t: f32) -> f32 {
        let t = t.clamp(0.0, 1.0);
        match self {
            Curve::Strong => bezier(0.23, 1.0, 0.32, 1.0, t),
            Curve::Ease => bezier(0.25, 0.1, 0.25, 1.0, t),
            Curve::Rings => bezier(0.2, 0.7, 0.3, 1.0, t),
        }
    }
}

/// A curve from (0, 0) to (1, 1) by two handles, read at `x`.
fn bezier(x1: f32, y1: f32, x2: f32, y2: f32, x: f32) -> f32 {
    let part = |a: f32, b: f32, u: f32| {
        let v = 1.0 - u;
        3.0 * v * v * u * a + 3.0 * v * u * u * b + u * u * u
    };
    let (mut low, mut high) = (0.0_f32, 1.0_f32);
    for _ in 0..22 {
        let middle = (low + high) / 2.0;
        if part(x1, x2, middle) < x {
            low = middle;
        } else {
            high = middle;
        }
    }
    part(y1, y2, (low + high) / 2.0)
}

fn since(start: Instant, now: Instant) -> f32 {
    now.saturating_duration_since(start).as_secs_f32()
}

/// A value on its way from one place to another, in a set time.
#[derive(Clone, Copy, Debug)]
pub struct Fade {
    from: f32,
    to: f32,
    start: Instant,
    dur: f32,
    curve: Curve,
}

impl Fade {
    /// A value at rest.
    pub fn at(value: f32, now: Instant) -> Self {
        Self {
            from: value,
            to: value,
            start: now,
            dur: 0.0,
            curve: Curve::Ease,
        }
    }

    /// Sends the value somewhere, from wherever it is now. Sent where it already goes, it keeps its way.
    pub fn set(&mut self, to: f32, dur: f32, curve: Curve, now: Instant) {
        if (self.to - to).abs() < f32::EPSILON {
            return;
        }
        *self = Self {
            from: self.value(now),
            to,
            start: now,
            dur,
            curve,
        };
    }

    /// Puts the value somewhere at once.
    pub fn jump(&mut self, to: f32, now: Instant) {
        *self = Self::at(to, now);
    }

    pub fn value(&self, now: Instant) -> f32 {
        if self.dur <= 0.0 {
            return self.to;
        }
        let t = since(self.start, now) / self.dur;
        if t >= 1.0 {
            self.to
        } else {
            self.from + (self.to - self.from) * self.curve.at(t)
        }
    }

    /// Whether it is still on its way.
    pub fn active(&self, now: Instant) -> bool {
        self.dur > 0.0 && (self.to - self.from).abs() > f32::EPSILON && since(self.start, now) < self.dur
    }

    /// Where it goes.
    pub fn target(&self) -> f32 {
        self.to
    }
}

/// A value pulled to its place by a spring: it takes about `dur` to get there, and goes `bounce` of the way past.
#[derive(Clone, Copy, Debug)]
pub struct Spring {
    from: f32,
    to: f32,
    velocity: f32,
    start: Instant,
    dur: f32,
    bounce: f32,
}

impl Spring {
    pub fn at(value: f32, dur: f32, bounce: f32, now: Instant) -> Self {
        Self {
            from: value,
            to: value,
            velocity: 0.0,
            start: now,
            dur,
            bounce,
        }
    }

    /// Pulls the value somewhere else, keeping the speed it has.
    pub fn set(&mut self, to: f32, now: Instant) {
        if (self.to - to).abs() < f32::EPSILON {
            return;
        }
        let here = self.value(now);
        let before = now
            .checked_sub(Duration::from_millis(1))
            .map_or(here, |then| self.value(then));
        self.from = here;
        self.velocity = (here - before) / 0.001;
        self.to = to;
        self.start = now;
    }

    pub fn value(&self, now: Instant) -> f32 {
        let t = since(self.start, now);
        if t >= self.dur * 2.0 {
            return self.to;
        }
        let omega = std::f32::consts::TAU / self.dur.max(0.001);
        let damping = (1.0 - self.bounce).clamp(0.05, 1.0);
        let a = self.from - self.to;
        if damping >= 0.999 {
            return self.to + (a + (self.velocity + omega * a) * t) * (-omega * t).exp();
        }
        let swing = omega * (1.0 - damping * damping).sqrt();
        let b = (self.velocity + damping * omega * a) / swing;
        self.to + (-damping * omega * t).exp() * (a * (swing * t).cos() + b * (swing * t).sin())
    }

    pub fn active(&self, now: Instant) -> bool {
        ((self.to - self.from).abs() > f32::EPSILON || self.velocity.abs() > f32::EPSILON)
            && since(self.start, now) < self.dur * 2.0
    }
}

/// Something that comes in, stays a while and goes, unless it is sent away sooner.
#[derive(Clone, Copy, Debug)]
pub struct Passing {
    start: Instant,
    cut: Option<Instant>,
    /// How long it takes to come in, how long it stays, and how long it takes to go.
    shape: (f32, f32, f32),
    curve: Curve,
}

/// How long something sent away sooner takes to go.
const CUT: f32 = 0.15;

impl Passing {
    pub fn new(shape: (f32, f32, f32), curve: Curve, now: Instant) -> Self {
        Self {
            start: now,
            cut: None,
            shape,
            curve,
        }
    }

    /// Shows it once more: from the start where it had gone, and else staying as long again.
    pub fn again(&mut self, now: Instant) {
        if self.cut.is_some() || self.over(now) {
            *self = Self::new(self.shape, self.curve, now);
        } else if since(self.start, now) > self.shape.0 {
            self.start = now.checked_sub(Duration::from_secs_f32(self.shape.0)).unwrap_or(now);
        }
    }

    /// Sends it away now.
    pub fn cut(&mut self, now: Instant) {
        if self.cut.is_none() && !self.over(now) {
            self.cut = Some(now);
        }
    }

    /// How far it has come in: 0 not at all, 1 wholly.
    pub fn arrival(&self, now: Instant) -> f32 {
        let t = since(self.start, now);
        if self.shape.0 <= 0.0 {
            1.0
        } else {
            self.curve.at(t / self.shape.0)
        }
    }

    /// How much of it shows.
    pub fn opacity(&self, now: Instant) -> f32 {
        let (arrive, hold, leave) = self.shape;
        let t = since(self.start, now);
        let whole = if t < arrive {
            self.curve.at(t / arrive)
        } else if t < arrive + hold {
            1.0
        } else if t < arrive + hold + leave {
            1.0 - self.curve.at((t - arrive - hold) / leave)
        } else {
            0.0
        };
        match self.cut {
            Some(cut) => whole * (1.0 - Curve::Ease.at(since(cut, now) / CUT)),
            None => whole,
        }
    }

    /// Whether it has gone.
    pub fn over(&self, now: Instant) -> bool {
        let (arrive, hold, leave) = self.shape;
        since(self.start, now) >= arrive + hold + leave || self.cut.is_some_and(|cut| since(cut, now) >= CUT)
    }

    /// When it next changes: now, while it moves, and else the moment it starts to go.
    pub fn wake(&self, now: Instant) -> Wake {
        if self.over(now) {
            return Wake::Never;
        }
        let (arrive, hold, _) = self.shape;
        let t = since(self.start, now);
        if self.cut.is_none() && t >= arrive && t < arrive + hold {
            return Wake::At(self.start + Duration::from_secs_f32(arrive + hold));
        }
        Wake::Frame
    }
}

/// When the window next has something new to draw.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Wake {
    Never,
    At(Instant),
    /// With the next frame.
    Frame,
}

impl Wake {
    /// The sooner of two.
    pub fn sooner(self, other: Wake) -> Wake {
        match (self, other) {
            (Wake::Frame, _) | (_, Wake::Frame) => Wake::Frame,
            (Wake::Never, wake) | (wake, Wake::Never) => wake,
            (Wake::At(a), Wake::At(b)) => Wake::At(a.min(b)),
        }
    }

    pub fn moving(active: bool) -> Wake {
        if active { Wake::Frame } else { Wake::Never }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_curve_starts_and_ends_where_it_should() {
        for curve in [Curve::Strong, Curve::Ease, Curve::Rings] {
            assert!(curve.at(0.0).abs() < 0.001);
            assert!((curve.at(1.0) - 1.0).abs() < 0.001);
            assert!(curve.at(0.5) > curve.at(0.25));
        }
        // The strong curve is most of the way in a third of its time.
        assert!(Curve::Strong.at(0.33) > 0.8);
    }

    #[test]
    fn a_fade_goes_from_where_it_is() {
        let start = Instant::now();
        let mut fade = Fade::at(0.0, start);
        fade.set(1.0, 1.0, Curve::Ease, start);
        let half = start + Duration::from_millis(500);
        let there = fade.value(half);
        assert!(there > 0.2 && there < 0.95);
        fade.set(0.0, 1.0, Curve::Ease, half);
        assert!((fade.value(half) - there).abs() < 0.001);
        assert!(fade.active(half));
        assert!(!fade.active(half + Duration::from_secs(2)));
        assert_eq!(fade.value(half + Duration::from_secs(2)), 0.0);
    }

    #[test]
    fn a_spring_goes_past_and_settles() {
        let start = Instant::now();
        let mut spring = Spring::at(0.0, 0.35, 0.12, start);
        spring.set(1.0, start);
        let mut most = 0.0_f32;
        for step in 0..700 {
            most = most.max(spring.value(start + Duration::from_millis(step)));
        }
        assert!(most > 1.0 && most < 1.05, "went to {most}");
        assert_eq!(spring.value(start + Duration::from_secs(1)), 1.0);
        assert!(!spring.active(start + Duration::from_secs(1)));
    }

    #[test]
    fn what_passes_comes_stays_and_goes() {
        let start = Instant::now();
        let mut note = Passing::new((0.15, 2.4, 0.3), Curve::Strong, start);
        assert_eq!(note.wake(start), Wake::Frame);
        let held = start + Duration::from_secs(1);
        assert_eq!(note.opacity(held), 1.0);
        assert!(matches!(note.wake(held), Wake::At(_)));
        note.cut(held);
        assert!(note.over(held + Duration::from_millis(200)));
        assert_eq!(note.opacity(held + Duration::from_millis(200)), 0.0);
    }
}
