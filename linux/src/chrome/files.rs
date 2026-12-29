//! The card in the picture's corner while files go to the other computer, and for a moment after: what goes and how far
//! it is, or what became of it, in the words of `ViewerWords+Files.swift`.

use super::notes::Sheet;
use super::{CALLOUT, DARK_INK, FILL_PRESSED, LIVE, OVERLAY, OVERLAY_TEXT, R, SEGMENT, SMALL, STATS, WAITING};
use crate::files::{End, Report, Stage};
use crate::paint::{self, Fonts, Glyph, Ink};
use crate::wire::{FileFailure, FileOutcome, FileRefusal};

const PADDING: f32 = 12.0;
const GAP: f32 = 8.0;
/// The most the card spreads, past which its words wrap: `CornerCardLayout.width`. While files go it is as wide.
const WIDTH: f32 = 300.0;
const LINE: f32 = 16.0;
const RADIUS: f32 = 12.0;
const BUTTON: f32 = 24.0;
const BUTTON_PADDING: f32 = 10.0;
const BAR: f32 = 4.0;
/// The room for the widest share.
const WHOLE: &str = "100%";
const TRACK: Ink = Ink::white(0.18);

const CANCEL: &str = "Cancel";

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
enum Mark {
    /// How much of it went, of 100.
    Going(u8),
    Done,
    Problem,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub(super) struct Card {
    line: String,
    mark: Mark,
}

impl Card {
    /// What the card says of a transfer to the computer of this name.
    pub(super) fn of(report: &Report, name: &str) -> Self {
        let (file, count) = (report.name.as_str(), report.count);
        // One by its name, and more by how many they are.
        let items = if count == 1 { file.to_owned() } else { format!("{count} items") };
        let were = if count == 1 { "wasn't" } else { "weren't" };
        let end = match &report.stage {
            Stage::Going(share) => {
                return Self { line: format!("Sending {items} to {name}…"), mark: Mark::Going(*share) };
            }
            Stage::Ended(End::Landed(outcome, landed)) => {
                let landed = if landed.is_empty() { file } else { landed };
                let (landed, are, was) =
                    if count == 1 { (landed, "is", "was") } else { (items.as_str(), "are", "were") };
                let line = match outcome {
                    FileOutcome::OnClipboard => format!("Pasted on {name}."),
                    FileOutcome::Dropped => format!("{landed} {was} dropped on {name}."),
                    FileOutcome::Saved | FileOutcome::Opened => format!("{landed} {are} in that folder on {name}."),
                    FileOutcome::Shown => {
                        format!("{landed} {are} shown in Finder on {name}. What isn't moved from there goes in a week.")
                    },
                };
                return Self { line, mark: Mark::Done };
            }
            Stage::Ended(end) => end,
        };
        let couldnt_paste = match (report.is_picture, count) {
            (true, _) => format!("{name} couldn't paste the picture."),
            (false, 1) => format!("{name} couldn't paste {file}."),
            (false, _) => format!("{name} couldn't paste the files."),
        };
        let line = match end {
            End::Refused(FileRefusal::NoRoom) if report.is_picture => {
                format!("That picture is too big to paste on {name}.")
            }
            End::Refused(FileRefusal::NoRoom) => {
                format!("{name} has no room for {}. Nothing was sent.", crate::byte_size(report.bytes))
            }
            End::Refused(FileRefusal::NotAllowed) => format!("{name} lets you watch, not control."),
            End::Refused(FileRefusal::Locked) => format!("{name} is locked. Unlock it there, then paste again."),
            End::Refused(FileRefusal::CantUseFolder | FileRefusal::Gone) => {
                format!("{name} can't take files right now. Nothing was sent.")
            }
            End::Refused(FileRefusal::TooManyItems) => "That's more than 100,000 items. Nothing was sent.".to_owned(),
            End::Failed(FileFailure::Cancelled) => "Cancelled.".to_owned(),
            End::Failed(FileFailure::CouldntRead) => format!("This computer couldn't read {file}."),
            End::Failed(FileFailure::CouldntWrite | FileFailure::NoRoom) => couldnt_paste,
            End::Failed(FileFailure::BadEntry) => {
                format!("{items} couldn't be sent to {name}. Nothing was left there.")
            }
            End::Cut => format!("The connection dropped. {items} {were} sent."),
            End::NotOpened => format!("{name} didn't answer in time. {items} {were} sent."),
            End::Unanswered => {
                let they = if count == 1 { "It" } else { "They" };
                format!("{name} didn't say what became of {items}. {they} may be there.")
            }
            End::Landed(..) => unreachable!("said above"),
        };
        Self { line, mark: Mark::Problem }
    }
}

/// The card, painted, and its Cancel button within it while there is one.
pub(super) fn card(fonts: &Fonts, scale: f32, card: &Card, room: f32, pressed: bool) -> Option<(Sheet, Option<R>)> {
    let most = WIDTH.min(room);
    if let Mark::Going(share) = card.mark {
        return going(fonts, scale, &card.line, share, most, pressed);
    }
    let (glyph, ink) = if card.mark == Mark::Done { (Glyph::Check, LIVE) } else { (Glyph::Alert, WAITING) };
    let lead = PADDING + glyph.size().0 + GAP;
    let lines = fonts.wrap(SMALL, &card.line, (most - lead - PADDING).max(40.0));
    let widest = lines.iter().map(|line| fonts.measure(SMALL, line)).fold(0.0, f32::max);
    let mut sheet =
        Sheet::new(lead + widest.ceil() + PADDING, lines.len() as f32 * LINE + PADDING * 2.0, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let p = &mut sheet.painter;
    p.fill(paint::rounded(m, m, w, h, RADIUS), OVERLAY);
    let first = m + PADDING + LINE / 2.0;
    let mark = m + PADDING + glyph.size().0 / 2.0;
    p.glyph(glyph, mark, first, ink, 1.0);
    if card.mark == Mark::Problem {
        p.mark(mark, first, DARK_INK);
    }
    for (at, line) in lines.iter().enumerate() {
        p.text(fonts, SMALL, line, m + lead, first + at as f32 * LINE, OVERLAY_TEXT);
    }
    Some((sheet, None))
}

// The words over a bar, with the share after it, and Cancel beside them.
fn going(fonts: &Fonts, scale: f32, line: &str, share: u8, w: f32, pressed: bool) -> Option<(Sheet, Option<R>)> {
    let mut sheet = Sheet::new(w, PADDING * 2.0 + LINE + GAP + BAR, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    let button = fonts.measure(CALLOUT, CANCEL) + BUTTON_PADDING * 2.0;
    // Once all of it went, it can't be stopped any more.
    let cancel = (share < 100).then(|| R::new(w - PADDING - button, (h - BUTTON) / 2.0, button, BUTTON));
    let words = cancel.map_or(w - PADDING, |cancel| cancel.x - GAP) - PADDING;
    let track = (words - GAP - fonts.measure(STATS, WHOLE)).max(0.0);
    let p = &mut sheet.painter;
    p.fill(paint::rounded(m, m, w, h, RADIUS), OVERLAY);
    let line = fonts.elide(SMALL, line, words.max(40.0));
    p.text(fonts, SMALL, &line, m + PADDING, m + PADDING + LINE / 2.0, OVERLAY_TEXT);
    let cy = m + h - PADDING - BAR / 2.0;
    p.fill(paint::capsule(m + PADDING, cy - BAR / 2.0, track, BAR), TRACK);
    // Round at both ends from the start.
    let gone = (track * f32::from(share) / 100.0).max(BAR).min(track);
    p.fill(paint::capsule(m + PADDING, cy - BAR / 2.0, gone, BAR), OVERLAY_TEXT);
    p.text_ending(fonts, STATS, &format!("{share}%"), m + PADDING + words, cy, OVERLAY_TEXT.faded(0.6));
    if let Some(cancel) = cancel {
        let face = if pressed { FILL_PRESSED } else { SEGMENT };
        p.fill(paint::capsule(m + cancel.x, m + cancel.y, cancel.w, cancel.h), face);
        p.text_centred(fonts, CALLOUT, CANCEL, m + cancel.cx(), m + cancel.cy(), OVERLAY_TEXT);
    }
    Some((sheet, cancel))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn says(name: &str, count: usize, stage: Stage) -> Card {
        let report = Report { name: name.to_owned(), count, is_picture: false, bytes: 2_500_000, stage };
        Card::of(&report, "Studio")
    }

    #[test]
    fn the_card_says_what_goes_and_what_became_of_it() {
        assert_eq!(
            says("a.pdf", 1, Stage::Going(40)),
            Card { line: "Sending a.pdf to Studio…".to_owned(), mark: Mark::Going(40) }
        );
        let ended = |count, end| says("a.pdf", count, Stage::Ended(end));
        for (card, line) in [
            (ended(1, End::Landed(FileOutcome::OnClipboard, String::new())), "Pasted on Studio."),
            (ended(3, End::Landed(FileOutcome::Saved, "b".to_owned())), "3 items are in that folder on Studio."),
            (ended(1, End::Refused(FileRefusal::NoRoom)), "Studio has no room for 2.5 MB. Nothing was sent."),
            (ended(3, End::Cut), "The connection dropped. 3 items weren't sent."),
            (ended(1, End::Failed(FileFailure::CouldntRead)), "This computer couldn't read a.pdf."),
        ] {
            assert_eq!(card.line, line);
        }
    }

    #[test]
    fn only_files_on_their_way_can_be_cancelled_and_long_words_wrap() {
        let fonts = Fonts::load();
        let (sheet, cancel) = card(&fonts, 1.25, &says("a", 1, Stage::Going(0)), 1000.0, false).unwrap();
        assert!(cancel.is_some_and(|cancel| cancel.right() < sheet.w && cancel.bottom() < sheet.h));
        if fonts.measure(SMALL, "a") == 0.0 {
            return;
        }
        let ended = |end, room| card(&fonts, 1.25, &says("a", 1, Stage::Ended(end)), room, false).unwrap();
        let (short, cancel) = ended(End::Failed(FileFailure::Cancelled), 1000.0);
        assert!(cancel.is_none());
        let (long, _) = ended(End::Unanswered, 200.0);
        assert!(long.h > short.h && long.w <= 200.0 + 1.0);
    }
}
