//! Which of this computer's displays the viewer shows, decided anew as it asks for one and as the displays here change.

use crate::screen::Display;
use crate::wire::Region;

/// What the viewer asked to see: a display by its number, or a part of it, at a size in its own pixels.
#[derive(Clone, Copy)]
pub struct Viewport {
    pub display: u32,
    pub width: u32,
    pub height: u32,
    pub region: Option<Region>,
    pub ask: u32,
}

/// What to show for a viewport: a display there is, and its place, a number that changes with the display. The
/// pointer's messages name it, so one sent for a display shown before lands nowhere.
pub type Shows = (Viewport, Display, u32);

#[derive(Default)]
pub struct Showing {
    displays: Vec<Display>,
    asked: Option<Viewport>,
    shown: Option<Display>,
    place: u32,
}

impl Showing {
    /// The displays as they are now. A display shown that changed or went is shown anew, without waiting to be asked.
    pub fn displays(&mut self, displays: Vec<Display>) -> Option<Shows> {
        self.displays = displays;
        let next = self.next()?;
        if self.shown.as_ref() == Some(&next) { None } else { self.show() }
    }

    pub fn viewport(&mut self, viewport: Viewport) -> Option<Shows> {
        self.asked = Some(viewport);
        self.show()
    }

    // The display the viewer asked for; one this computer doesn't have is its first.
    fn next(&self) -> Option<Display> {
        let asked = self.asked?;
        self.displays.iter().find(|display| display.id == asked.display).or(self.displays.first()).cloned()
    }

    fn show(&mut self) -> Option<Shows> {
        let (viewport, display) = (self.asked?, self.next()?);
        if self.shown.as_ref().is_none_or(|shown| shown.id != display.id) {
            self.place = self.place.wrapping_add(1);
        }
        self.shown = Some(display.clone());
        Some((viewport, display, self.place))
    }
}

#[cfg(test)]
mod tests {
    use super::{Showing, Viewport};
    use crate::screen::Display;
    use wayland_client::protocol::wl_output::Transform;

    fn display(id: u32, pixels: (u32, u32)) -> Display {
        Display { id, name: format!("Display {id}"), pixels, points: pixels, transform: Transform::Normal }
    }

    fn viewport(display: u32, ask: u32) -> Viewport {
        Viewport { display, width: 0, height: 0, region: None, ask }
    }

    // The display and the place shown.
    fn shown(shows: Option<super::Shows>) -> Option<(u32, u32)> {
        shows.map(|(_, display, place)| (display.id, place))
    }

    #[test]
    fn a_display_this_computer_doesnt_have_is_its_first() {
        let mut showing = Showing::default();
        assert_eq!(shown(showing.viewport(viewport(9, 1))), None);
        assert_eq!(shown(showing.displays(vec![display(4, (2, 2)), display(5, (2, 2))])), Some((4, 1)));
        assert_eq!(shown(showing.viewport(viewport(9, 2))), Some((4, 1)));
    }

    #[test]
    fn a_display_shown_that_changed_or_went_is_shown_anew_and_no_other_change_shows_it() {
        let mut showing = Showing::default();
        showing.displays(vec![display(4, (2, 2)), display(5, (2, 2))]);
        showing.viewport(viewport(5, 1));
        assert_eq!(shown(showing.displays(vec![display(4, (8, 8)), display(5, (2, 2)), display(6, (2, 2))])), None);
        assert_eq!(shown(showing.displays(vec![display(4, (8, 8)), display(5, (4, 4))])), Some((5, 1)));
        assert_eq!(shown(showing.displays(vec![display(4, (8, 8))])), Some((4, 2)));
    }

    #[test]
    fn the_place_changes_only_with_the_display() {
        let mut showing = Showing::default();
        showing.displays(vec![display(4, (2, 2)), display(5, (2, 2))]);
        let places = [4, 4, 5, 4].map(|id| shown(showing.viewport(viewport(id, 1))).map(|(_, place)| place));
        assert_eq!(places, [Some(1), Some(1), Some(2), Some(3)]);
    }
}
