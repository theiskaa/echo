//! Tells input that waited out a stalled link from input sent now, by `InputFreshness.swift`'s rules: what is a second
//! late would act on whatever is in front by then, so it isn't posted. Two of the Mac's rules differ: late
//! typing isn't posted even where the focus stayed, as the focus isn't followed here, and a late modifier's own key is
//! posted, where the Mac only holds it for the key after it.

use crate::wire::InputMessage;

// A queue on a bad Wi-Fi link adds a few hundred milliseconds; a stall adds seconds. In nanoseconds, as all here.
const LATE: u64 = 1_000_000_000;
// The modifiers' own keys, both sides', Caps Lock and Fn, which macOS numbers in a row.
const MODIFIER_KEYS: std::ops::RangeInclusive<u16> = 0x36..=0x3F;
// The two clocks drift apart by a few milliseconds a minute, so each minute the quickest becomes the quickest fresh
// delay of that minute.
const RENEW_EVERY: u64 = 60_000_000_000;

/// An unbroken run of late arrivals. A stall's backlog arrives at once, so one that goes on for longer than `LATE` is
/// no backlog: the viewer's clock jumped, as when it sleeps, and the run's quickest delay becomes the usual one.
struct Run {
    since: u64,
    last: u64,
    quickest: u64,
}

/// The two clocks differ, so an arrival's delay means something only against the quickest seen.
#[derive(Default)]
pub struct Freshness {
    // The quickest delay, and when it was seen.
    quickest: Option<(u64, u64)>,
    quickest_this_minute: Option<u64>,
    late: Option<Run>,
    // When a click, a shortcut or typing last came too late, since the last click in time: what was typed before then
    // was meant to come after it.
    lost: Option<u64>,
}

// By their signed difference, which stays right when one wraps around zero.
fn behind(time: u64, other: u64) -> i64 {
    time.wrapping_sub(other) as i64
}

impl Freshness {
    /// Whether to post a message that arrived now. What lets go of something always is, so nothing stays down. So is a
    /// modifier's own key, as a key after it that comes in time goes with it.
    pub fn admits(&mut self, message: &InputMessage, arrived: u64) -> bool {
        if let InputMessage::FrameAck { received, .. } = message {
            self.is_late(arrived.wrapping_sub(*received), arrived);
        }
        let Some(sent) = message.sent() else {
            return true;
        };
        let late = self.is_late(arrived.wrapping_sub(sent), arrived);
        if message.releases() {
            return true;
        }
        match message {
            InputMessage::Key { code, .. } if MODIFIER_KEYS.contains(code) => true,
            InputMessage::Click { .. } => {
                self.lost = late.then_some(arrived);
                !late
            }
            InputMessage::Key { .. }
            | InputMessage::TypedText { .. }
            | InputMessage::Paste { .. }
            | InputMessage::SystemAction { .. } => {
                if late {
                    self.lost = Some(arrived);
                    return false;
                }
                // When it would have come but for the stall.
                let due = sent.wrapping_add(self.quickest.map_or(0, |(delay, _)| delay));
                self.lost.is_none_or(|lost| behind(due, lost) >= 0)
            }
            _ => !late,
        }
    }

    fn is_late(&mut self, delay: u64, at: u64) -> bool {
        let Some((quickest, seen)) = self.quickest else {
            self.quickest = Some((delay, at));
            return false;
        };
        let behind_it = behind(delay, quickest);
        if behind_it > LATE as i64 {
            return self.is_still_late(delay, at);
        }
        self.late = None;
        if behind_it < 0 {
            self.quickest = Some((delay, at));
            self.quickest_this_minute = None;
        } else if at >= seen + RENEW_EVERY {
            self.quickest = Some((self.quickest_this_minute.unwrap_or(delay), at));
            self.quickest_this_minute = None;
        } else if self.quickest_this_minute.is_none_or(|quickest| behind(delay, quickest) <= 0) {
            self.quickest_this_minute = Some(delay);
        }
        false
    }

    fn is_still_late(&mut self, delay: u64, at: u64) -> bool {
        // A run is unbroken only while its arrivals keep coming: two lates further apart, as two stalls on a still
        // screen, are two runs, not one clock jump.
        let Some(run) = self.late.as_mut().filter(|run| at < run.last + LATE) else {
            self.late = Some(Run { since: at, last: at, quickest: delay });
            return true;
        };
        if behind(delay, run.quickest) < 0 {
            run.quickest = delay;
        }
        run.last = at;
        if at < run.since + LATE {
            return true;
        }
        let usual = run.quickest;
        self.late = None;
        self.quickest = Some((usual, at));
        self.quickest_this_minute = None;
        behind(delay, usual) > LATE as i64
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const MS: u64 = 1_000_000;

    // The viewer's clock is a day ahead of this computer's.
    fn at_the_viewer(ms: u64) -> u64 {
        86_400_000 * MS + ms * MS
    }

    fn key(down: bool, sent: u64) -> InputMessage {
        InputMessage::Key { code: 0, down, modifiers: 0, sent: at_the_viewer(sent) }
    }

    fn click(sent: u64) -> InputMessage {
        InputMessage::Click { button: 0, down: true, count: 1, x: 0, y: 0, sent: at_the_viewer(sent), place: 1 }
    }

    // One that has seen an arrival take 5 ms, the usual.
    fn settled() -> Freshness {
        let mut freshness = Freshness::default();
        assert!(freshness.admits(&key(true, 0), 5 * MS));
        freshness
    }

    #[test]
    fn a_key_that_waited_out_a_stall_isnt_posted_but_its_letting_go_is() {
        let mut freshness = settled();
        assert!(freshness.admits(&key(true, 1000), 1500 * MS), "half a second is a slow link");
        assert!(!freshness.admits(&key(true, 2000), 5000 * MS));
        assert!(freshness.admits(&key(false, 2100), 5000 * MS));
    }

    #[test]
    fn a_modifier_that_waited_out_a_stall_is_held_for_the_key_after_it() {
        let mut freshness = settled();
        let shift = InputMessage::Key { code: 0x38, down: true, modifiers: 1, sent: at_the_viewer(2000) };
        assert!(freshness.admits(&shift, 3250 * MS));
        assert!(freshness.admits(&key(true, 2300), 3250 * MS));
    }

    #[test]
    fn a_path_slower_for_good_is_followed_after_a_minute() {
        let mut freshness = settled();
        for at in [1000, 60_000] {
            freshness.admits(&InputMessage::FrameAck { id: 1, received: at_the_viewer(at) }, (at + 600) * MS);
        }
        assert!(freshness.admits(&key(true, 62_000), 63_500 * MS));
    }

    #[test]
    fn two_stalls_apart_arent_a_clock_that_jumped() {
        let mut freshness = settled();
        assert!(!freshness.admits(&key(true, 2000), 5000 * MS));
        assert!(!freshness.admits(&key(true, 7000), 10_000 * MS));
    }

    #[test]
    fn what_was_typed_before_something_lost_came_is_lost_with_it() {
        let mut freshness = settled();
        assert!(!freshness.admits(&key(true, 2000), 5000 * MS));
        assert!(!freshness.admits(&key(true, 4500), 5000 * MS), "in time, and meant to come after the one lost");
        assert!(freshness.admits(&key(true, 5100), 5110 * MS));
    }

    #[test]
    fn a_click_in_time_says_again_where_typing_goes() {
        let mut freshness = settled();
        assert!(!freshness.admits(&key(true, 2000), 5000 * MS));
        assert!(freshness.admits(&click(4400), 5000 * MS));
        assert!(freshness.admits(&key(true, 4500), 5000 * MS));
    }

    #[test]
    fn a_viewers_clock_that_jumped_is_followed() {
        let mut freshness = settled();
        // Each now looks an hour late.
        let hour = 3_600_000;
        for at in (0..=1000).step_by(100) {
            freshness.admits(&key(true, at), (hour + at) * MS);
        }
        assert!(freshness.admits(&key(true, 1200), (hour + 1200) * MS));
    }

    #[test]
    fn a_frame_taken_sets_the_usual_delay_before_any_input() {
        let mut freshness = Freshness::default();
        assert!(freshness.admits(&InputMessage::FrameAck { id: 1, received: at_the_viewer(0) }, 5 * MS));
        assert!(!freshness.admits(&key(true, 1000), 3000 * MS));
    }
}
