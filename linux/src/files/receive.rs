//! One transfer taken in, message by message: `FileReceiving`'s rules. It runs on a thread of its own, which alone
//! writes and removes what arrives.

use super::intake::{Intake, Open};
use super::store::Store;
use super::unpack::Unpacking;
use crate::wire::{FILE_CREDIT_WINDOW, FileFailure, FileItem, FileMessage, FileOffer, FileOutcome, FilePurpose};
use std::fs::File;
use std::io::{self, Write};
use tokio::sync::mpsc::{Receiver, UnboundedSender};
use tracing::info;

/// What a stream gave next. Its end is the channel's.
#[derive(Debug)]
pub enum Heard {
    Message(FileMessage),
    /// Bytes that are no file message.
    Garbled,
}

/// What became of a transfer.
#[derive(Debug, PartialEq, Eq)]
pub enum Arrival {
    /// Saved, the first item under this name, with this many at the top.
    Saved { name: String, count: usize },
    /// It failed here, or the other device said it did there.
    Failed(FileFailure),
    /// The stream ended before the last of it.
    Cut,
}

// How much is taken before that much credit is given back. A Mac's sender waits with as little as 131,077 bytes
// ungiven, so a later top-up could stop a transfer for good; as `SideCredit.topUp`.
const TOP_UP: usize = 64 * 1024;

/// The last word on a transfer that was saved. Files dropped here are saved as those sent to be kept are, wherever they
/// were let go: the other device then says that they were dropped on this computer, and the banner here where they are.
pub fn landed(purpose: FilePurpose, name: String) -> FileMessage {
    let outcome = if purpose == FilePurpose::Dropped { FileOutcome::Dropped } else { FileOutcome::Saved };
    FileMessage::Landed { outcome, name }
}

#[derive(Default)]
struct Credit {
    ungiven: usize,
    taken: usize,
}

impl Credit {
    // Counts what came: false when it is more than this computer gave room for.
    fn came(&mut self, cost: usize) -> bool {
        self.ungiven += cost;
        self.ungiven <= FILE_CREDIT_WINDOW
    }

    fn took(&mut self, cost: usize) -> Option<u32> {
        self.taken += cost;
        if self.taken < TOP_UP {
            return None;
        }
        self.ungiven -= self.taken;
        u32::try_from(std::mem::take(&mut self.taken)).ok()
    }
}

struct Receiving {
    intake: Intake,
    store: Store,
    writing: Option<File>,
    block: Option<Unpacking>,
}

/// Takes in what `heard` gives until the transfer is over, saying to the other device what it is told on the way and
/// how it ended. Nothing is left of one that wasn't saved.
pub fn receive(
    offer: FileOffer,
    store: Store,
    mut heard: Receiver<Heard>,
    say: &UnboundedSender<FileMessage>,
) -> Arrival {
    let purpose = offer.purpose;
    let intake = Intake::new(offer);
    let mut receiving = Receiving { intake, store, writing: None, block: None };
    let mut credit = Credit::default();
    let ended = loop {
        let message = match heard.blocking_recv() {
            Some(Heard::Message(message)) => message,
            Some(Heard::Garbled) => break Err(FileFailure::BadEntry),
            None => return Arrival::Cut,
        };
        let cost = message.cost();
        if !credit.came(cost) {
            break Err(FileFailure::BadEntry);
        }
        match message {
            // It ended there, and needs no answer.
            FileMessage::Failed(failure) => return Arrival::Failed(failure),
            FileMessage::Done if receiving.block.is_none() => break receiving.land(),
            message => {
                if let Err(failure) = receiving.take(message) {
                    break Err(failure);
                }
            }
        }
        if let Some(bytes) = credit.took(cost) {
            let _ = say.send(FileMessage::Credit { bytes });
        }
    };
    match ended {
        Ok((name, count)) => {
            let _ = say.send(landed(purpose, name.clone()));
            Arrival::Saved { name, count }
        }
        Err(failure) => {
            let _ = say.send(FileMessage::Failed(failure));
            Arrival::Failed(failure)
        }
    }
}

impl Receiving {
    // While a block arrives only its slices may; everything else waits for the last of them.
    fn take(&mut self, message: FileMessage) -> Result<(), FileFailure> {
        match (message, &mut self.block) {
            (FileMessage::Entry { path, changed, item }, None) => self.entry(path, changed, &item),
            (FileMessage::Data(bytes), None) => self.data(&bytes),
            (FileMessage::Block { method, unpacked, packed }, None) => {
                self.block = Some(Unpacking::new(method, unpacked, packed));
                Ok(())
            }
            (FileMessage::Packed(slice), Some(block)) => {
                if !block.take(&slice) {
                    return Err(FileFailure::BadEntry);
                }
                let Some(block) = self.block.take_if(|block| block.is_whole()) else { return Ok(()) };
                block.messages().ok_or(FileFailure::BadEntry)?.into_iter().try_for_each(|message| self.take(message))
            }
            _ => Err(FileFailure::BadEntry),
        }
    }

    fn entry(&mut self, path: Vec<String>, changed: u64, item: &FileItem) -> Result<(), FileFailure> {
        self.intake.entry(&path, changed, item)?;
        match item {
            FileItem::File { size, .. } => {
                self.writing = Some(self.store.file(&path).map_err(failed)?);
                if *size == 0 {
                    self.close(&Open { path, changed, left: 0 });
                }
            }
            FileItem::Folder => self.store.folder(&path).map_err(failed)?,
            // Made last, so nothing is ever written through one.
            FileItem::Link { .. } => {}
        }
        Ok(())
    }

    fn data(&mut self, bytes: &[u8]) -> Result<(), FileFailure> {
        let whole = self.intake.data(bytes.len())?;
        self.writing.as_mut().ok_or(FileFailure::BadEntry)?.write_all(bytes).map_err(failed)?;
        if let Some(file) = whole {
            self.close(&file);
        }
        Ok(())
    }

    fn close(&mut self, file: &Open) {
        self.writing = None;
        self.store.date(&file.path, file.changed);
    }

    // Everything came: links now, then each folder its date, and all of it saved.
    fn land(self) -> Result<(String, usize), FileFailure> {
        self.intake.done()?;
        for link in &self.intake.links {
            self.store.link(&link.path, &link.target).map_err(failed)?;
        }
        for (path, changed) in &self.intake.folders {
            self.store.date(path, *changed);
        }
        let name = self.store.save(&self.intake.tops, self.intake.are_tied).map_err(failed)?;
        Ok((name, self.intake.tops.len()))
    }
}

// The disk said no: a name it has already was sent twice.
fn failed(error: io::Error) -> FileFailure {
    info!("What arrives couldn't be written: {error}");
    if error.kind() == io::ErrorKind::AlreadyExists { FileFailure::BadEntry } else { FileFailure::CouldntWrite }
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::{Saved, path};
    use super::*;
    use crate::wire::FileMethod;
    use std::fs;
    use std::os::unix::fs::MetadataExt;
    use tokio::sync::mpsc::{channel, unbounded_channel};

    const BAD: Arrival = Arrival::Failed(FileFailure::BadEntry);
    // A folder of two files, made by `compression_tool` on a Mac (macOS 27), which packs as Echo does there.
    const NUMBERS: usize = 108_894;
    const UNPACKED: u32 = 109_031;
    const LZFSE: &[u8] = include_bytes!("../../fixtures/blocks/mac.lzfse");
    const LZMA: &[u8] = include_bytes!("../../fixtures/blocks/mac.lzma");

    fn offer(items: u32, bytes: usize) -> FileOffer {
        FileOffer { purpose: FilePurpose::Kept, x: 0, y: 0, items, bytes: bytes as u64, name: "a".to_owned() }
    }

    fn file(at: &str, size: usize) -> FileMessage {
        let item = FileItem::File { size: size as u64, runs: true };
        FileMessage::Entry { path: path(at), changed: 1_700_000_000, item }
    }

    fn data(count: usize) -> FileMessage {
        FileMessage::Data(vec![b'e'; count])
    }

    // What became of a transfer whose stream gave these and then ended, and what was said of it.
    fn take(saved: &Saved, offer: FileOffer, messages: Vec<Heard>) -> (Arrival, Vec<FileMessage>) {
        let (hand, heard) = channel(messages.len().max(1));
        messages.into_iter().for_each(|message| hand.try_send(message).unwrap());
        drop(hand);
        let (say, mut told) = unbounded_channel();
        let arrival = receive(offer, saved.store(), heard, &say);
        (arrival, std::iter::from_fn(|| told.try_recv().ok()).collect())
    }

    fn heard(messages: impl IntoIterator<Item = FileMessage>) -> Vec<Heard> {
        messages.into_iter().map(Heard::Message).collect()
    }

    fn block(method: FileMethod, packed: &[u8], unpacked: u32) -> Vec<FileMessage> {
        let mut messages = vec![FileMessage::Block { method, unpacked, packed: packed.len() as u32 }];
        messages.extend(packed.chunks(10_000).map(|slice| FileMessage::Packed(slice.to_vec())));
        messages
    }

    #[test]
    fn a_folder_with_a_link_is_saved_whole_and_said_so() {
        let saved = Saved::new();
        let folder = FileMessage::Entry { path: path("Work"), changed: 1_600_000_000, item: FileItem::Folder };
        let link = FileItem::Link { up: 0, path: path("note.txt") };
        let link = FileMessage::Entry { path: path("Work/latest"), changed: 0, item: link };
        let files = [file("Work/note.txt", 5), data(2), data(3), file("Work/empty", 0), FileMessage::Done];
        let sent = [folder, link].into_iter().chain(files);
        let (arrival, said) = take(&saved, offer(4, 5), heard(sent));
        assert_eq!(arrival, Arrival::Saved { name: "Work".to_owned(), count: 1 });
        assert_eq!(said, [FileMessage::Landed { outcome: FileOutcome::Saved, name: "Work".to_owned() }]);
        let work = saved.0.join("Work");
        assert_eq!(fs::read(work.join("latest")).unwrap(), b"eeeee");
        assert_eq!(fs::metadata(&work).unwrap().mtime(), 1_600_000_000);
        assert_eq!(fs::metadata(work.join("note.txt")).unwrap().mtime(), 1_700_000_000);
        assert_eq!(fs::metadata(work.join("empty")).unwrap().len(), 0);
    }

    #[test]
    fn one_cut_cancelled_or_garbled_leaves_nothing() {
        let saved = Saved::new();
        let part = || heard([file("a", 5), data(2)]);
        assert_eq!(take(&saved, offer(1, 5), part()), (Arrival::Cut, vec![]));
        let mut cancelled = part();
        cancelled.push(Heard::Message(FileMessage::Failed(FileFailure::Cancelled)));
        assert_eq!(take(&saved, offer(1, 5), cancelled), (Arrival::Failed(FileFailure::Cancelled), vec![]));
        let mut garbled = part();
        garbled.push(Heard::Garbled);
        assert_eq!(take(&saved, offer(1, 5), garbled), (BAD, vec![FileMessage::Failed(FileFailure::BadEntry)]));
        assert_eq!(saved.names(), [""; 0]);
    }

    #[test]
    fn a_name_sent_twice_is_a_bad_entry() {
        let saved = Saved::new();
        assert_eq!(take(&saved, offer(2, 0), heard([file("a", 0), file("a", 0)])).0, BAD);
    }

    #[test]
    fn nothing_comes_out_of_its_turn() {
        let saved = Saved::new();
        let begun = || FileMessage::Block { method: FileMethod::Lzfse, unpacked: 20, packed: 9 };
        for wrong in [
            vec![FileMessage::Packed(vec![0])],
            vec![begun(), begun()],
            vec![begun(), file("a", 0)],
            vec![begun(), FileMessage::Done],
            vec![FileMessage::Accept],
            vec![FileMessage::Credit { bytes: 1 }],
            vec![FileMessage::Offer(offer(1, 0))],
            vec![FileMessage::From { offset: 0 }],
        ] {
            assert_eq!(take(&saved, offer(1, 0), heard(wrong)).0, BAD);
        }
    }

    // A Mac's sender waits with 131,077 bytes ungiven, however small its pieces.
    #[test]
    fn a_sender_is_given_room_before_it_waits() {
        let saved = Saved::new();
        let (hand, incoming) = channel(1);
        let (say, mut told) = unbounded_channel();
        let store = saved.store();
        let receiver = std::thread::spawn(move || receive(offer(1, 1_000_000), store, incoming, &say));
        let mut ungiven = 0;
        let mut send = |message: FileMessage, ungiven: &mut usize| {
            *ungiven += message.cost();
            while *ungiven > 131_077 {
                match told.blocking_recv() {
                    Some(FileMessage::Credit { bytes }) => *ungiven -= bytes as usize,
                    other => panic!("no room was given: {other:?}"),
                }
            }
            hand.blocking_send(Heard::Message(message)).unwrap();
        };
        send(file("a", 1_000_000), &mut ungiven);
        (0..800).for_each(|_| send(data(1_250), &mut ungiven));
        send(FileMessage::Done, &mut ungiven);
        assert_eq!(receiver.join().unwrap(), Arrival::Saved { name: "a".to_owned(), count: 1 });
    }

    #[test]
    fn more_than_the_room_given_is_refused() {
        let mut credit = Credit::default();
        assert!(credit.came(FILE_CREDIT_WINDOW));
        assert_eq!(credit.took(TOP_UP - 1), None);
        assert!(!credit.came(1));
        assert_eq!(credit.took(1), Some(TOP_UP as u32));
        assert!(credit.came(TOP_UP - 1));
    }

    #[test]
    fn a_block_packed_on_a_mac_is_unpacked() {
        for (method, packed) in [(FileMethod::Lzfse, LZFSE), (FileMethod::Lzma, LZMA)] {
            let saved = Saved::new();
            let mut sent = block(method, packed, UNPACKED);
            sent.push(FileMessage::Done);
            let (arrival, _) = take(&saved, offer(3, NUMBERS + 5), heard(sent));
            assert_eq!(arrival, Arrival::Saved { name: "Notes".to_owned(), count: 1 });
            let numbers: String = (1..=20_000).map(|number| format!("{number}\n")).collect();
            assert_eq!(fs::read_to_string(saved.0.join("Notes/numbers.txt")).unwrap(), numbers);
            assert_eq!(fs::read(saved.0.join("Notes/short.txt")).unwrap(), b"short");
        }
    }

    #[test]
    fn a_block_that_isnt_what_it_says_is_a_bad_entry() {
        for (method, other, packed) in
            [(FileMethod::Lzfse, FileMethod::Lzma, LZFSE), (FileMethod::Lzma, FileMethod::Lzfse, LZMA)]
        {
            let saved = Saved::new();
            let whole = |method, packed: &[u8], unpacked| {
                take(&saved, offer(3, NUMBERS + 5), heard(block(method, packed, unpacked))).0
            };
            assert_eq!(whole(method, packed, UNPACKED), Arrival::Cut);
            assert_eq!(whole(method, packed, UNPACKED - 1), BAD);
            assert_eq!(whole(method, packed, UNPACKED + 1), BAD);
            assert_eq!(whole(other, packed, UNPACKED), BAD);
            assert_eq!(whole(method, &packed[..packed.len() - 1], UNPACKED), BAD);
            assert_eq!(whole(method, &[packed, b"more"].concat(), UNPACKED), BAD);
            // Whatever a changed byte makes of it, it ends as one or the other.
            for at in (0..packed.len()).step_by(97) {
                let mut changed = packed.to_vec();
                changed[at] ^= 0x55;
                assert!([Arrival::Cut, BAD].contains(&whole(method, &changed, UNPACKED)), "byte {at}");
            }
        }
    }
}
