//! Files from another device, taken in, checked and saved, and files copied here, given to it. The rules are the
//! shared Mac's, in `Sources/EchoLink/Files` and, in `Sources/EchoHost/Session`, `Arrivals.swift` and `Offers.swift`.

mod arrivals;
mod intake;
pub mod offer;
mod offers;
mod pace;
mod pasted;
mod places;
mod receive;
mod send;
mod store;
mod unpack;
mod walk;

pub use arrivals::{Arrivals, Held, Paste, Pasted};
pub use offers::Offers;
pub use pasted::{Copy, PICTURE_MOST, addresses, paths, picture_type, tidy};
pub use places::{clear, echo_folder};
pub use receive::Heard;
pub use send::{Offered, Pacing};
pub use walk::Walk;
#[cfg(test)]
pub use store::tests;
