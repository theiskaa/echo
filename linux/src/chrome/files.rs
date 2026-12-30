//! The card in the picture's corner while files go to the other computer or come from it, and for a moment after: what
//! goes and how far it is, or what became of it, in the words of `ViewerWords+Files.swift` and `+Fetches.swift`.

use super::motion::{Curve, Fade};
use super::notes::Sheet;
use super::{
    CALLOUT, DARK_INK, FILL_PRESSED, Hit, LIVE, OVERLAY, OVERLAY_TEXT, R, SEGMENT, SMALL, STATS, WAITING,
};
use crate::files::{End, Report, Stage, bring};
use crate::paint::{self, Fonts, Glyph, Ink};
use crate::wire::{FileFailure, FileOutcome, FilePurpose, FileRefusal};
use std::time::{Duration, Instant};

/// How long what became of files stays once it can be read: `Visit.passingNote`.
pub(super) const HOLD: Duration = Duration::from_secs(6);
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
const BRING: &str = "Bring";

/// Files or a picture on their way.
pub enum Files {
    /// To the other computer.
    Sent(Report),
    /// From it.
    Brought(bring::Report),
}

impl Files {
    pub(super) fn is_sent(&self) -> bool {
        matches!(self, Self::Sent(_))
    }

    pub(super) fn begins(&self) -> bool {
        match self {
            Self::Sent(report) => report.stage == Stage::Going(0),
            Self::Brought(report) => matches!(report.stage, bring::Stage::Coming(0) | bring::Stage::Asking),
        }
    }

    pub(super) fn is_over(&self) -> bool {
        match self {
            Self::Sent(report) => matches!(report.stage, Stage::Ended(_)),
            Self::Brought(report) => matches!(report.stage, bring::Stage::Ended(_)),
        }
    }

    pub(super) fn is_gone(&self) -> bool {
        matches!(self, Self::Brought(report) if report.stage == bring::Stage::PutAway)
    }
}

/// What the card shows, and since when.
pub(super) struct Shelf {
    /// What goes there and what comes from there, one of each at most. The one that shows is last.
    files: Vec<Files>,
    /// When it goes, once it could be read.
    until: Option<Instant>,
    pub(super) fade: Fade,
    /// Where the card is, and its buttons on it.
    pub(super) at: Option<R>,
    pub(super) buttons: Buttons,
}

impl Shelf {
    pub(super) fn new(now: Instant) -> Self {
        Self { files: Vec::new(), until: None, fade: Fade::at(0.0, now), at: None, buttons: Vec::new() }
    }

    /// Takes how files are getting on. Those that began last show.
    pub(super) fn show(&mut self, files: Files, now: Instant) {
        let place = self.files.iter().position(|other| other.is_sent() == files.is_sent());
        match place {
            Some(place) if place + 1 == self.files.len() => {
                self.until = files.is_gone().then_some(now);
                if !files.is_gone() {
                    self.files[place] = files;
                }
            }
            Some(place) if files.is_gone() => drop(self.files.remove(place)),
            Some(place) if !files.begins() && (files.is_over() || !self.files[place].is_over()) => {
                self.files[place] = files;
            }
            None if files.is_gone() => {}
            _ => {
                self.files.retain(|other| other.is_sent() != files.is_sent());
                // What was being read, or had been, doesn't come back once this is over.
                if self.until.take().is_some() {
                    self.files.pop();
                }
                self.files.push(files);
            }
        }
    }

    /// What became of files goes once it could be read for its time. Until then it stays.
    pub(super) fn settle(&mut self, live: bool, is_read: bool, now: Instant) {
        if self.files.len() > 1 && self.until.is_some_and(|until| now >= until) {
            self.files.pop();
            self.until = None;
        }
        if is_read && self.until.is_none() && self.files.last().is_some_and(Files::is_over) {
            self.until = Some(now + HOLD);
        }
        let shows = live && !self.files.is_empty() && self.until.is_none_or(|until| now < until);
        self.fade.set(if shows { 1.0 } else { 0.0 }, 0.15, Curve::Strong, now);
    }

    /// When it goes, also once its time is up, until it is seen to go.
    pub(super) fn ends(&self) -> Option<Instant> {
        self.until.filter(|_| self.fade.target() > 0.5)
    }

    /// The words of what shows, while any of it is seen.
    pub(super) fn card(&self, name: &str, now: Instant) -> Option<Card> {
        self.files.last().filter(|_| self.fade.value(now) > 0.001).map(|files| Card::of(files, name))
    }

    pub(super) fn hit(&self, x: f32, y: f32) -> Option<Hit> {
        let card = self.at?;
        self.buttons.iter().find(|(at, _)| at.contains(x - card.x, y - card.y)).map(|(_, hit)| *hit)
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
enum Mark {
    /// How much of it went, of 100.
    Going(u8),
    Done,
    Problem,
    /// It waits to be asked for.
    Offered,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub(super) struct Card {
    line: String,
    /// Under it, while it is offered.
    detail: String,
    mark: Mark,
    /// The number of a copy from there.
    id: Option<u32>,
}

impl Card {
    fn new(line: String, mark: Mark) -> Self {
        Self { line, detail: String::new(), mark, id: None }
    }

    #[cfg(test)]
    pub(super) fn line(&self) -> &str {
        &self.line
    }

    /// What the card says of files to or from the computer of this name.
    pub(super) fn of(files: &Files, name: &str) -> Self {
        match files {
            Files::Sent(report) => Self::sent(report, name),
            Files::Brought(report) => Self { id: Some(report.offer.id), ..Self::brought(report, name) },
        }
    }

    fn sent(report: &Report, name: &str) -> Self {
        let (file, count) = (report.name.as_str(), report.count);
        // One by its name, and more by how many they are.
        let items = if count == 1 { file.to_owned() } else { format!("{count} items") };
        let were = if count == 1 { "wasn't" } else { "weren't" };
        let end = match &report.stage {
            Stage::Going(share) => {
                return Self::new(format!("Sending {items} to {name}…"), Mark::Going(*share));
            }
            Stage::Ended(end) => end,
        };
        let is_picture = report.purpose == FilePurpose::PastedPicture;
        let (paste, act) =
            if report.purpose == FilePurpose::Dropped { ("save", "drop") } else { ("paste", "paste") };
        let couldnt_paste = match (is_picture, count) {
            (true, _) => format!("{name} couldn't paste the picture."),
            (false, 1) => format!("{name} couldn't {paste} {file}."),
            (false, _) => format!("{name} couldn't {paste} all of the files."),
        };
        let line = match end {
            End::Landed(outcome, landed) => {
                let landed = if landed.is_empty() { file } else { landed };
                let (landed, are, was) =
                    if count == 1 { (landed, "is", "was") } else { (items.as_str(), "are", "were") };
                let line = match outcome {
                    FileOutcome::OnClipboard => format!("Pasted on {name}."),
                    FileOutcome::Dropped => format!("{landed} {was} dropped on {name}."),
                    FileOutcome::Saved | FileOutcome::Opened => format!("{landed} {are} in that folder on {name}."),
                    FileOutcome::Shown => {
                        format!("{landed} {are} shown in Finder on {name}. What isn't moved from there goes in a week.")
                    }
                };
                return Self::new(line, Mark::Done);
            }
            End::Refused(FileRefusal::NoRoom) if is_picture => {
                format!("That picture is too big to paste on {name}.")
            }
            End::Refused(FileRefusal::NoRoom) => {
                format!("{name} has no room for {}. Nothing was sent.", crate::byte_size(report.bytes))
            }
            End::Refused(FileRefusal::NotAllowed) => format!("{name} lets you watch, not control."),
            End::Refused(FileRefusal::Locked) => format!("{name} is locked. Unlock it there, then {act} again."),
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
            End::DisplayChanged => {
                let them = if count == 1 { "it" } else { "them" };
                format!("Another display came on screen, so {items} {were} sent. Drop {them} again.")
            }
            End::NotControlled => format!("{items} {were} sent: control of {name} stopped first. Drop again."),
            End::Unanswered => {
                let they = if count == 1 { "It" } else { "They" };
                format!("{name} didn't say what became of {items}. {they} may be there.")
            }
        };
        Self::new(line, Mark::Problem)
    }

    fn brought(report: &bring::Report, name: &str) -> Self {
        let (file, count) = (report.offer.name.as_str(), report.offer.items);
        let is_picture = report.offer.purpose == FilePurpose::PastedPicture;
        let items = match (is_picture, count) {
            (true, _) => "the picture".to_owned(),
            (false, 1) => file.to_owned(),
            (false, _) => format!("{count} items"),
        };
        let first = if is_picture { "The picture" } else { &items };
        let were = if count == 1 { "wasn't" } else { "weren't" };
        let size = crate::byte_size(report.offer.bytes);
        let end = match report.stage {
            bring::Stage::Asking | bring::Stage::PutAway => {
                let detail = format!("{size} on {name}");
                return Self { detail, ..Self::new(format!("Bring {items} here?"), Mark::Offered) };
            }
            bring::Stage::Coming(share) => {
                return Self::new(format!("Getting {items} from {name}…"), Mark::Going(share));
            }
            bring::Stage::Ended(end) => end,
        };
        let is_drag = report.offer.purpose == FilePurpose::Dragged;
        let again = if is_drag { "drag" } else { "copy" };
        let line = match end {
            bring::End::Copied => {
                return Self::new(format!("Copied from {name}. You can paste it here."), Mark::Done);
            }
            bring::End::Placed => {
                let was = if count == 1 { "was" } else { "were" };
                return Self::new(format!("{items} {was} dropped here."), Mark::Done);
            }
            bring::End::NewerHere if is_picture => {
                "You copied something else here, so the picture isn't on the clipboard.".to_owned()
            }
            bring::End::NewerHere => {
                let arent = if count == 1 { format!("{file} isn't") } else { format!("the {items} aren't") };
                format!(
                    "You copied something else here, so {arent} on the clipboard. What isn't moved from the folder \
                     that opened goes in a week."
                )
            }
            bring::End::NotOnClipboard => {
                format!(
                    "This computer's clipboard didn't take {items}. What isn't moved from the folder that opened goes \
                     in a week."
                )
            }
            bring::End::TooBig => "That picture is too big to bring here.".to_owned(),
            bring::End::Refused(FileRefusal::NotAllowed) => format!("{name} lets you watch, not control."),
            bring::End::Refused(FileRefusal::Locked) => {
                format!("{name} is locked. Unlock it there, then {again} again.")
            }
            bring::End::Refused(_) if is_drag => format!("{first} {were} brought from {name}. Drag again."),
            bring::End::Refused(_) => format!("That copy on {name} was replaced. Copy it again there."),
            bring::End::Failed(FileFailure::Cancelled) => "Cancelled.".to_owned(),
            bring::End::Failed(FileFailure::CouldntRead) if count > 1 => {
                format!("{name} couldn't read one of the files.")
            }
            bring::End::Failed(FileFailure::CouldntRead) => format!("{name} couldn't read {items}."),
            bring::End::Failed(FileFailure::CouldntWrite | FileFailure::NoRoom) if count > 1 => {
                "This computer couldn't save all of the files.".to_owned()
            }
            bring::End::Failed(FileFailure::CouldntWrite | FileFailure::NoRoom) | bring::End::CantSaveHere => {
                format!("This computer couldn't save {items}.")
            }
            bring::End::Failed(FileFailure::BadEntry) => {
                format!("{first} couldn't be brought from {name}. Nothing was kept.")
            }
            bring::End::NoRoomHere => format!("This computer has no room for {size}. Nothing was brought."),
            bring::End::Cut => format!("The connection dropped. {first} {were} brought."),
            bring::End::NoAnswer => format!("{name} didn't answer in time. {first} {were} brought."),
        };
        Self::new(line, Mark::Problem)
    }
}

type Buttons = Vec<(R, Hit)>;

/// The card, painted, and its buttons within it.
pub(super) fn card(
    fonts: &Fonts,
    scale: f32,
    card: &Card,
    room: f32,
    pressed: Option<Hit>,
) -> Option<(Sheet, Buttons)> {
    let most = WIDTH.min(room);
    match card.mark {
        Mark::Going(share) => return going(fonts, scale, card, share, most, pressed),
        Mark::Offered => return offered(fonts, scale, card, most, pressed),
        Mark::Done | Mark::Problem => {}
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
    Some((sheet, Vec::new()))
}

// A button that ends at `right`, drawn: where it is.
fn button(sheet: &mut Sheet, fonts: &Fonts, words: &str, (right, cy): (f32, f32), face: Ink) -> R {
    let w = fonts.measure(CALLOUT, words) + BUTTON_PADDING * 2.0;
    let at = R::new(right - w, cy - BUTTON / 2.0, w, BUTTON);
    let m = sheet.margin;
    sheet.painter.fill(paint::capsule(m + at.x, m + at.y, at.w, at.h), face);
    sheet.painter.text_centred(fonts, CALLOUT, words, m + at.cx(), m + at.cy(), OVERLAY_TEXT);
    at
}

fn face(hit: Hit, pressed: Option<Hit>) -> Ink {
    if pressed == Some(hit) { FILL_PRESSED } else { SEGMENT }
}

// What it is, and under it how large, with Cancel and Bring beside that.
fn offered(fonts: &Fonts, scale: f32, card: &Card, w: f32, pressed: Option<Hit>) -> Option<(Sheet, Buttons)> {
    let id = card.id?;
    let mut sheet = Sheet::new(w, PADDING * 2.0 + LINE + GAP + BUTTON, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    sheet.painter.fill(paint::rounded(m, m, w, h, RADIUS), OVERLAY);
    let cy = h - PADDING - BUTTON / 2.0;
    let bring = button(&mut sheet, fonts, BRING, (w - PADDING, cy), face(Hit::Bring(id), pressed));
    let cancel = button(&mut sheet, fonts, CANCEL, (bring.x - GAP, cy), face(Hit::CancelBring(id), pressed));
    let p = &mut sheet.painter;
    let line = fonts.elide(SMALL, &card.line, w - PADDING * 2.0);
    p.text(fonts, SMALL, &line, m + PADDING, m + PADDING + LINE / 2.0, OVERLAY_TEXT);
    let detail = fonts.elide(SMALL, &card.detail, (cancel.x - GAP - PADDING).max(0.0));
    p.text(fonts, SMALL, &detail, m + PADDING, m + cy, OVERLAY_TEXT.faded(0.6));
    Some((sheet, vec![(bring, Hit::Bring(id)), (cancel, Hit::CancelBring(id))]))
}

// The words over a bar, with the share after it, and Cancel beside them.
fn going(
    fonts: &Fonts,
    scale: f32,
    card: &Card,
    share: u8,
    w: f32,
    pressed: Option<Hit>,
) -> Option<(Sheet, Buttons)> {
    let mut sheet = Sheet::new(w, PADDING * 2.0 + LINE + GAP + BAR, 1.0, scale)?;
    let (m, w, h) = (sheet.margin, sheet.w, sheet.h);
    sheet.painter.fill(paint::rounded(m, m, w, h, RADIUS), OVERLAY);
    let hit = card.id.map_or(Hit::CancelFiles, Hit::CancelBring);
    // Once all of it went there, it can't be stopped any more. What comes here can.
    let cancel = (share < 100 || card.id.is_some())
        .then(|| button(&mut sheet, fonts, CANCEL, (w - PADDING, h / 2.0), face(hit, pressed)));
    let words = cancel.map_or(w - PADDING, |cancel| cancel.x - GAP) - PADDING;
    let track = (words - GAP - fonts.measure(STATS, WHOLE)).max(0.0);
    let p = &mut sheet.painter;
    let line = fonts.elide(SMALL, &card.line, words.max(40.0));
    p.text(fonts, SMALL, &line, m + PADDING, m + PADDING + LINE / 2.0, OVERLAY_TEXT);
    let cy = m + h - PADDING - BAR / 2.0;
    p.fill(paint::capsule(m + PADDING, cy - BAR / 2.0, track, BAR), TRACK);
    // Round at both ends from the start.
    let gone = (track * f32::from(share) / 100.0).max(BAR).min(track);
    p.fill(paint::capsule(m + PADDING, cy - BAR / 2.0, gone, BAR), OVERLAY_TEXT);
    p.text_ending(fonts, STATS, &format!("{share}%"), m + PADDING + words, cy, OVERLAY_TEXT.faded(0.6));
    Some((sheet, cancel.map(|cancel| (cancel, hit)).into_iter().collect()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn says(name: &str, count: usize, stage: Stage) -> Card {
        let (name, purpose) = (name.to_owned(), FilePurpose::PastedFiles);
        let report = Report { name, count, purpose, bytes: 2_500_000, stage };
        Card::of(&Files::Sent(report), "Studio")
    }

    #[test]
    fn the_card_says_what_goes_and_what_became_of_it() {
        assert_eq!(
            says("a.pdf", 1, Stage::Going(40)),
            Card::new("Sending a.pdf to Studio…".to_owned(), Mark::Going(40))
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
        let (sheet, cancel) = card(&fonts, 1.25, &says("a", 1, Stage::Going(0)), 1000.0, None).unwrap();
        assert!(cancel[0].0.right() < sheet.w && cancel[0].0.bottom() < sheet.h);
        if fonts.measure(SMALL, "a") == 0.0 {
            return;
        }
        let ended = |end, room| card(&fonts, 1.25, &says("a", 1, Stage::Ended(end)), room, None).unwrap();
        let (short, cancel) = ended(End::Failed(FileFailure::Cancelled), 1000.0);
        assert!(cancel.is_empty());
        let (long, _) = ended(End::Unanswered, 200.0);
        assert!(long.h > short.h && long.w <= 200.0 + 1.0);
    }

    #[test]
    fn what_was_copied_there_is_offered_by_its_name_and_size() {
        let says = |items, purpose, stage| {
            let offer = bring::Offer { id: 4, purpose, items, bytes: 40_000_000, name: "a.mov".to_owned() };
            Card::of(&Files::Brought(bring::Report { offer, stage }), "Studio")
        };
        let asks = says(1, FilePurpose::PastedFiles, bring::Stage::Asking);
        assert_eq!((asks.line.as_str(), asks.detail.as_str()), ("Bring a.mov here?", "40.0 MB on Studio"));
        let ended = |items, purpose, end| says(items, purpose, bring::Stage::Ended(end)).line;
        assert_eq!(
            ended(3, FilePurpose::PastedFiles, bring::End::NoAnswer),
            "Studio didn't answer in time. 3 items weren't brought."
        );
        assert_eq!(
            ended(1, FilePurpose::PastedPicture, bring::End::Cut),
            "The connection dropped. The picture wasn't brought."
        );
        let (sheet, buttons) = card(&Fonts::load(), 1.0, &asks, 1000.0, None).unwrap();
        let [(bring, _), (cancel, _)] = buttons[..] else { panic!("two buttons") };
        assert!(cancel.right() < bring.x && bring.right() < sheet.w && bring.bottom() < sheet.h);
    }
}
