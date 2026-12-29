//! What the device may fetch of what is copied here: `Offers`. One offer stands at a time, a newer copy taking its
//! place, and each is good for one fetch, however that ends.

use super::send::Offered;
use crate::wire::ControlMessage;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

#[derive(Default)]
pub struct Offers {
    state: Mutex<State>,
    /// Held by the fetch under way: it is one at a time.
    pub turn: tokio::sync::Mutex<()>,
}

#[derive(Default)]
struct State {
    // How many there have been. The last one's number is this.
    count: u32,
    standing: Option<Arc<Offered>>,
    // Whether the last offer is still of what was copied last, here or by the device.
    is_newest: bool,
    goes_again: bool,
}

impl Offers {
    fn state(&self) -> MutexGuard<'_, State> {
        self.state.lock().unwrap_or_else(PoisonError::into_inner)
    }

    /// Makes a copy the one offered: the word that tells the device.
    pub fn stand(&self, offered: Offered) -> ControlMessage {
        let mut state = self.state();
        let offer = offered.offer();
        let count = state.count + 1;
        *state = State { count, standing: Some(Arc::new(offered)), is_newest: true, goes_again: false };
        ControlMessage::FilesOffered {
            id: count,
            purpose: offer.purpose,
            items: offer.items,
            bytes: offer.bytes,
            name: offer.name,
        }
    }

    /// Something newer was copied here, which isn't offered.
    pub fn withdraw(&self) {
        self.state().standing = None;
        self.passed();
    }

    /// The device gave a copy of its own. What stands may still be fetched, but isn't offered again.
    pub fn passed(&self) {
        let mut state = self.state();
        (state.is_newest, state.goes_again) = (false, false);
    }

    /// What was offered under this number, if it still stands.
    pub fn take(&self, id: u32) -> Option<Arc<Offered>> {
        let mut state = self.state();
        if state.count == id { state.standing.take() } else { None }
    }

    /// This computer was locked before what was offered so was all there: it goes at the next let go, unless something
    /// newer was copied since.
    pub fn again(&self, id: u32) {
        let mut state = self.state();
        state.goes_again |= state.is_newest && state.count == id;
    }

    /// Whether what was offered last is to be offered again, asked once.
    pub fn goes_again(&self) -> bool {
        std::mem::take(&mut self.state().goes_again)
    }
}

#[cfg(test)]
mod tests {
    use super::super::walk::Walk;
    use super::*;
    use crate::wire::FilePurpose;

    fn picture() -> Offered {
        Offered { purpose: FilePurpose::PastedPicture, walk: Walk::picture("Picture.png", vec![1]) }
    }

    #[test]
    fn an_offer_is_good_for_one_fetch_until_a_newer_one_stands() {
        let offers = Offers::default();
        assert!(matches!(offers.stand(picture()), ControlMessage::FilesOffered { id: 1, items: 1, bytes: 1, .. }));
        assert!(matches!(offers.stand(picture()), ControlMessage::FilesOffered { id: 2, .. }));
        assert!(offers.take(1).is_none());
        assert!(offers.take(2).is_some());
        assert!(offers.take(2).is_none());
        offers.stand(picture());
        offers.withdraw();
        assert!(offers.take(3).is_none());
    }

    #[test]
    fn what_a_lock_stopped_goes_again_unless_something_newer_was_copied() {
        let offers = Offers::default();
        offers.stand(picture());
        offers.again(1);
        assert!(offers.goes_again());
        assert!(!offers.goes_again());
        let newer: [fn(&Offers); 3] = [Offers::passed, Offers::withdraw, |offers| drop(offers.stand(picture()))];
        for newer in newer {
            let offers = Offers::default();
            offers.stand(picture());
            newer(&offers);
            offers.again(1);
            assert!(!offers.goes_again());
        }
    }
}
