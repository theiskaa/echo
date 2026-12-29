//! Files from another device, taken in, checked and saved, and files copied here, given to it; and files sent to the
//! computer that is open. The rules are the Mac's, in `Sources/EchoLink/Files`, and in `Sources/EchoHost/Session`,
//! `Arrivals.swift` and `Offers.swift`, and in `Sources/EchoViewer/Files`.

mod arrivals;
pub mod bring;
mod intake;
pub mod offer;
mod offers;
mod pace;
mod pasted;
mod places;
mod receive;
mod send;
mod store;
mod transfers;
mod unpack;
mod walk;

pub use arrivals::{Arrivals, Held, Landing, Lent, Paste, Pasted};
pub use offers::Offers;
pub use pasted::{Copy, PICTURE_MOST, addresses, pasted_folder, paths, picture_type, tidy};
pub use places::{clear, echo_folder};
pub use receive::Heard;
pub use send::{End, Offered, Pacing};
pub use transfers::{Report, Stage, Transfers, What};
pub use walk::{Walk, drag_items};
#[cfg(test)]
pub use store::tests;
