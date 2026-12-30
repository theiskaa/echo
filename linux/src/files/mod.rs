//! Files from another device, taken in, checked and saved, and files copied here, given to it; and files sent to the
//! computer that is open. The rules are the Mac's, in `Sources/EchoLink/Files`, and in `Sources/EchoHost/Session`,
//! `Arrivals.swift` and `Offers.swift`, and in `Sources/EchoViewer/Files`.

mod arrivals;
pub mod bring;
mod intake;
mod keeping;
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

pub use arrivals::{Arrivals, Landing, Paste, Pasted};
pub use keeping::Keeping;
pub use offers::Offers;
pub use pasted::{
    LIST, LIST_MOST, PICTURE_MOST, addresses, hand_list, list, pasted_folder, paths, picture_type, tidy,
};
pub use places::{clear, echo_folder};
pub use receive::Heard;
pub use send::{End, Offered, Pacing};
pub use transfers::{Before, Report, Stage, Transfers, What};
pub use walk::{Unsendable, Walk, drag_items};
#[cfg(test)]
pub use store::tests;
