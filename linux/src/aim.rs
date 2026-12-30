//! Which of the other computer's displays a move, a click or a scroll lands on: the one in the picture the person sees.
//! While another display is asked for and its picture hasn't come, nothing lands, as the other computer may show either
//! by then.

/// A picture the other computer started.
#[derive(Clone, Copy, Debug)]
pub struct Start {
    pub generation: u32,
    pub display: u32,
    /// The number of the viewport it was started for.
    pub answers: u32,
    /// What the other computer calls the display it shows, in this picture.
    pub place: u32,
}

#[derive(Default)]
pub struct Aim {
    started: Option<Start>,
    /// The display asked for and the number of the last viewport that asked, until a picture of it answers.
    asked: Option<(u32, u32)>,
    /// The picture on the screen, by its generation.
    shown: Option<u32>,
}

impl Aim {
    /// Another display is asked for, by the viewport of this number.
    pub fn switches(&mut self, display: u32, ask: u32) {
        self.asked = Some((display, ask));
    }

    /// The display shown or asked for already is asked for again, as in another size.
    pub fn asks_again(&mut self, ask: u32) {
        if let Some((_, last)) = &mut self.asked {
            *last = ask;
        }
    }

    pub fn started(&mut self, start: Start) {
        // Numbers go on past their largest, so which of two is later shows in their difference.
        if self.asked.is_some_and(|(display, ask)| {
            start.display == display && start.answers.wrapping_sub(ask) as i32 >= 0
        }) {
            self.asked = None;
        }
        self.started = Some(start);
    }

    pub fn shows(&mut self, generation: u32) {
        self.shown = Some(generation);
    }

    /// Whether the display shown at this place is still the one, also while a picture of it in another size comes.
    pub fn stays_at(&self, place: u32) -> bool {
        self.asked.is_none() && self.started.is_some_and(|start| start.place == place)
    }

    /// Where what the person does on the picture now goes; none while it goes nowhere.
    pub fn place(&self) -> Option<u32> {
        let start = self.started?;
        (self.asked.is_none() && self.shown == Some(start.generation)).then_some(start.place)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn start(generation: u32, display: u32, answers: u32, place: u32) -> Start {
        Start { generation, display, answers, place }
    }

    #[test]
    fn nothing_lands_until_the_picture_of_the_display_asked_for_shows() {
        let mut aim = Aim::default();
        aim.switches(7, 1);
        assert_eq!(aim.place(), None);
        aim.started(start(1, 7, 1, 1));
        assert_eq!(aim.place(), None);
        aim.shows(1);
        assert_eq!(aim.place(), Some(1));
        // Display 8, then 7 again: neither the picture still on the screen nor the late start of 8 takes a click.
        aim.switches(8, 2);
        assert_eq!(aim.place(), None);
        aim.switches(7, 3);
        aim.started(start(2, 8, 2, 2));
        aim.shows(2);
        assert_eq!(aim.place(), None);
        aim.started(start(3, 7, 3, 3));
        assert_eq!(aim.place(), None);
        aim.shows(3);
        assert_eq!(aim.place(), Some(3));
    }

    #[test]
    fn a_new_size_of_the_same_display_only_waits_for_its_picture() {
        let mut aim = Aim::default();
        aim.switches(7, u32::MAX);
        aim.asks_again(0);
        aim.started(start(1, 7, u32::MAX, 1));
        aim.shows(1);
        assert_eq!(aim.place(), None);
        aim.started(start(2, 7, 0, 1));
        assert!(aim.place().is_none() && aim.stays_at(1) && !aim.stays_at(2));
        aim.shows(2);
        assert_eq!(aim.place(), Some(1));
        aim.asks_again(1);
        assert_eq!(aim.place(), Some(1));
        aim.switches(8, 2);
        assert!(!aim.stays_at(1));
    }
}
