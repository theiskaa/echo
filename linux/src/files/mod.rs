//! Files from another device: taken in, checked and saved. The rules are the shared Mac's, in
//! `Sources/EchoLink/Files` and `Sources/EchoHost/Session/Arrivals.swift`.

mod arrivals;
mod intake;
mod places;
mod receive;
mod store;
mod unpack;

pub use arrivals::{Arrivals, LastWords};
pub use places::{clear_leftovers, echo_folder};
pub use receive::Heard;
