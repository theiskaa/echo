//! One transfer taken in, message by message: `FileReceiving`'s rules. It runs on a thread of its own, which alone
//! writes and removes what arrives.

use super::intake::Intake;
use super::pasted::picture_type;
use super::places::saved_folder;
use super::store::Store;
use super::unpack::Unpacking;
use crate::clipboard::{Files, Shareable};
use crate::wire::{FILE_CREDIT_WINDOW, FileFailure, FileItem, FileMessage, FileOffer, FilePurpose};
use sha2::{Digest, Sha256};
use std::fs::File;
use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use tokio::sync::mpsc::error::TryRecvError;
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
    /// All of it came and is saved, a paste only to be put on the clipboard: the first item's name, and how many are at
    /// the top.
    Saved { name: String, count: usize },
    /// It failed here, or the other device said it did there.
    Failed(FileFailure),
    /// The stream ended before the last of it.
    Cut,
}

// How much is taken before that much credit is given back. A Mac's sender waits with as little as 131,077 bytes
// ungiven, so a later top-up could stop a transfer for good; as `SideCredit.topUp`.
pub const TOP_UP: usize = 64 * 1024;
// How much is read back between two looks at whether the sender gave up, as `FilePrefix.piece`.
pub(super) const READ_BACK: usize = 1 << 20;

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

/// A transfer on its way in: what came of it, whichever stream it came on.
pub struct Receiving {
    intake: Intake,
    store: Store,
    writing: Option<File>,
    block: Option<Unpacking>,
    /// The bytes of files that came so far.
    pub came: Arc<AtomicU64>,
}

// Why a transfer is over before it was saved.
enum Over {
    Cut,
    Here(FileFailure),
    // It ended there, and needs no answer.
    There(FileFailure),
}

impl From<FileFailure> for Over {
    fn from(failure: FileFailure) -> Self {
        Self::Here(failure)
    }
}

impl Receiving {
    pub fn new(offer: FileOffer, store: Store) -> Self {
        Self { intake: Intake::new(offer), store, writing: None, block: None, came: Arc::default() }
    }

    /// The room left on the disk it is written to, and the bytes still to come.
    pub fn room(&self) -> io::Result<(u64, u64)> {
        Ok((self.store.room()?, self.intake.offer.bytes - self.intake.written()))
    }

    /// Takes in what `heard` gives until the transfer is over, saying to the other device what it is told on the way
    /// and why it failed. One that `is_resumed` goes on from what an earlier stream brought. After a cut it can be run
    /// again.
    pub fn run(&mut self, is_resumed: bool, mut heard: Receiver<Heard>, say: &UnboundedSender<FileMessage>) -> Arrival {
        // Said by nobody when the stream is gone, which its reader tells.
        let tell = |word| drop(say.send(word));
        let ended = self.read_back(is_resumed, &mut heard, tell).and_then(|()| self.take_all(&mut heard, tell));
        match ended {
            Ok((name, count)) => Arrival::Saved { name, count },
            Err(Over::Here(failure)) => {
                tell(FileMessage::Failed(failure));
                Arrival::Failed(failure)
            }
            Err(Over::There(failure)) => Arrival::Failed(failure),
            Err(Over::Cut) => {
                // Half a block is worth nothing: what is held is what was written.
                (self.writing, self.block) = (None, None);
                Arrival::Cut
            }
        }
    }

    // Says what is held of a transfer taken up, with the SHA-256 of what came of the open file, and hears where the
    // sender goes on from. A sender that gave up, or left, is heard between two reads.
    fn read_back(
        &mut self,
        is_resumed: bool,
        heard: &mut Receiver<Heard>,
        tell: impl Fn(FileMessage),
    ) -> Result<(), Over> {
        if !is_resumed {
            return Ok(());
        }
        let (item, mut offset) = self.intake.held();
        let mut digest = Sha256::new();
        if let Some(open) = self.intake.open.as_ref().filter(|_| offset > 0) {
            let mut file = self.store.read(&open.path);
            let mut piece = vec![0; READ_BACK];
            let mut left = offset;
            while left > 0 {
                match heard.try_recv() {
                    Err(TryRecvError::Empty) => {}
                    Err(TryRecvError::Disconnected) => return Err(Over::Cut),
                    Ok(Heard::Message(FileMessage::Failed(failure))) => return Err(Over::There(failure)),
                    Ok(_) => return Err(FileFailure::BadEntry.into()),
                }
                let count = left.min(READ_BACK as u64) as usize;
                let read = file.as_mut().is_ok_and(|file| file.read_exact(&mut piece[..count]).is_ok());
                if !read {
                    // None of it can be shown to be the sender's, so it can only be sent again from its start.
                    (offset, digest) = (0, Sha256::new());
                    self.intake.resume(0)?;
                    break;
                }
                digest.update(&piece[..count]);
                left -= count as u64;
            }
        }
        info!("A transfer goes on at item {item}, {offset} bytes in");
        tell(FileMessage::Held { item, offset, digest: digest.finalize().into() });
        match heard.blocking_recv() {
            None => Err(Over::Cut),
            Some(Heard::Message(FileMessage::Failed(failure))) => Err(Over::There(failure)),
            Some(Heard::Message(FileMessage::From { offset })) => {
                self.intake.resume(offset)?;
                if let Some(open) = &self.intake.open {
                    self.writing = Some(self.store.reopen(&open.path, offset).map_err(failed)?);
                }
                Ok(())
            }
            Some(_) => Err(FileFailure::BadEntry.into()),
        }
    }

    fn take_all(
        &mut self,
        heard: &mut Receiver<Heard>,
        tell: impl Fn(FileMessage),
    ) -> Result<(String, usize), Over> {
        let mut credit = Credit::default();
        loop {
            let message = match heard.blocking_recv() {
                Some(Heard::Message(message)) => message,
                Some(Heard::Garbled) => return Err(FileFailure::BadEntry.into()),
                None => return Err(Over::Cut),
            };
            let cost = message.cost();
            if !credit.came(cost) {
                return Err(FileFailure::BadEntry.into());
            }
            match message {
                FileMessage::Failed(failure) => return Err(Over::There(failure)),
                FileMessage::Done if self.block.is_none() => return Ok(self.land()?),
                message => self.take(message)?,
            }
            if let Some(bytes) = credit.took(cost) {
                tell(FileMessage::Credit { bytes });
            }
        }
    }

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
        let came_again = self.intake.is_reopened;
        self.intake.entry(&path, changed, item)?;
        if came_again {
            return Ok(());
        }
        match item {
            FileItem::File { size, runs } => {
                // Nothing here asks before running what came from elsewhere, as macOS does, so only what the person
                // pastes, or drags here, keeps that it may be run.
                let is_theirs = matches!(self.intake.offer.purpose, FilePurpose::PastedFiles | FilePurpose::Dragged);
                let runs = *runs && is_theirs;
                self.writing = Some(self.store.file(&path, runs).map_err(failed)?);
                if *size == 0 {
                    self.close(&path, changed);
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
        self.came.store(self.intake.written(), Ordering::Relaxed);
        if let Some(file) = whole {
            self.close(&file.path, file.changed);
        }
        Ok(())
    }

    fn close(&mut self, path: &[String], changed: u64) {
        self.writing = None;
        self.store.date(path, changed);
    }

    // Everything came: links now, then each folder its date, and all of it saved. What is pasted or was dropped is left
    // where it arrived.
    fn land(&mut self) -> Result<(String, usize), FileFailure> {
        self.intake.done()?;
        for link in &self.intake.links {
            self.store.link(&link.path, &link.target).map_err(failed)?;
        }
        for (path, changed) in &self.intake.folders {
            self.store.date(path, *changed);
        }
        let tops = &self.intake.tops;
        let name = match self.intake.offer.purpose {
            FilePurpose::Kept => self.store.save(None, tops, self.intake.are_tied).map_err(failed)?,
            _ => tops.first().ok_or(FileFailure::BadEntry)?.clone(),
        };
        Ok((name, tops.len()))
    }

    /// What a paste that came whole puts on the clipboard: its files, set apart in `folder`, or the picture itself.
    pub fn copy(&mut self, folder: &Path) -> Result<Shareable, FileFailure> {
        let tops = &self.intake.tops;
        if self.intake.offer.purpose == FilePurpose::PastedPicture {
            let mut bytes = Vec::new();
            // The one item there is, by its path.
            self.store.read(tops).and_then(|mut file| file.read_to_end(&mut bytes)).map_err(failed)?;
            if picture_type(&bytes).is_none() {
                info!("A pasted picture is of a kind that isn't taken here");
                return Err(FileFailure::BadEntry);
            }
            return Ok(Shareable::Picture(bytes));
        }
        self.set_apart(folder).map(|paths| Shareable::Files(Files::new(paths)))
    }

    /// Where the files are that came whole, in a folder of their own in `folder`.
    pub fn set_apart(&mut self, folder: &Path) -> Result<Vec<PathBuf>, FileFailure> {
        let apart = folder.join(self.store.set_apart().map_err(failed)?);
        Ok(self.intake.tops.iter().map(|top| apart.join(top)).collect())
    }

    /// Saves files that came whole and were let go on nothing that took them: the name of the first.
    pub fn save(&mut self, folder: &Path) -> Result<String, FileFailure> {
        let into = saved_folder(folder).map_err(failed)?;
        self.store.save(Some(&into), &self.intake.tops, self.intake.are_tied).map_err(failed)
    }

    /// Leaves files set apart where they are, for whoever takes them.
    pub fn leave(self) {
        self.store.leave();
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
        run(&mut Receiving::new(offer, saved.store()), false, messages)
    }

    fn run(receiving: &mut Receiving, is_resumed: bool, messages: Vec<Heard>) -> (Arrival, Vec<FileMessage>) {
        let (hand, heard) = channel(messages.len().max(1));
        messages.into_iter().for_each(|message| hand.try_send(message).unwrap());
        drop(hand);
        let (say, mut told) = unbounded_channel();
        let arrival = receiving.run(is_resumed, heard, &say);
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
    fn only_what_the_person_pastes_or_drags_here_may_still_be_run() {
        use FilePurpose::*;
        for (purpose, runs) in [(Kept, false), (Dropped, false), (PastedFiles, true), (Dragged, true)] {
            let saved = Saved::new();
            let mut receiving = Receiving::new(FileOffer { purpose, ..offer(1, 0) }, saved.store());
            let (arrival, _) = run(&mut receiving, false, heard([file("a", 0), FileMessage::Done]));
            assert!(matches!(arrival, Arrival::Saved { .. }));
            // What was sent to be kept is in its folder already.
            let at = receiving.set_apart(&saved.0).map_or(saved.0.join("a"), |files| files[0].clone());
            assert_eq!(fs::metadata(at).unwrap().mode() & 0o111 != 0, runs, "{purpose:?}");
        }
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
        assert_eq!(said, []);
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

    fn sha(bytes: &[u8]) -> [u8; 32] {
        Sha256::digest(bytes).into()
    }

    // A transfer of two files cut in the second, two of its five bytes in.
    fn cut(saved: &Saved) -> Receiving {
        let mut receiving = Receiving::new(offer(2, 8), saved.store());
        let sent = heard([file("a", 3), data(3), file("b", 5), data(2)]);
        assert_eq!(run(&mut receiving, false, sent), (Arrival::Cut, vec![]));
        receiving
    }

    // What the other device says once it heard what is held: the channel's wait stands for its own.
    fn resumed(receiving: &mut Receiving, messages: Vec<FileMessage>) -> (Arrival, Vec<FileMessage>) {
        let (hand, incoming) = channel(1);
        let (say, mut told) = unbounded_channel();
        std::thread::scope(|scope| {
            let running = scope.spawn(move || receiving.run(true, incoming, &say));
            let mut said: Vec<FileMessage> = told.blocking_recv().into_iter().collect();
            for message in messages {
                let _ = hand.blocking_send(Heard::Message(message));
            }
            drop(hand);
            said.extend(std::iter::from_fn(|| told.blocking_recv()));
            (running.join().unwrap(), said)
        })
    }

    #[test]
    fn a_transfer_cut_in_a_file_goes_on_in_it() {
        for (from, rest) in [(2, 3), (0, 5)] {
            let saved = Saved::new();
            let mut receiving = cut(&saved);
            let sent = vec![FileMessage::From { offset: from }, file("b", 5), data(rest), FileMessage::Done];
            let (arrival, said) = resumed(&mut receiving, sent);
            assert_eq!(arrival, Arrival::Saved { name: "a".to_owned(), count: 2 });
            assert_eq!(said[0], FileMessage::Held { item: 1, offset: 2, digest: sha(b"ee") });
            assert_eq!(fs::read(saved.0.join("b")).unwrap(), b"eeeee");
            assert_eq!(saved.names(), ["a", "b"]);
        }
    }

    #[test]
    fn a_transfer_can_be_cut_again_and_again() {
        let saved = Saved::new();
        let mut receiving = cut(&saved);
        assert_eq!(resumed(&mut receiving, vec![]).0, Arrival::Cut);
        assert_eq!(resumed(&mut receiving, vec![FileMessage::From { offset: 2 }]).0, Arrival::Cut);
        let more = vec![FileMessage::From { offset: 2 }, file("b", 5), data(2)];
        assert_eq!(resumed(&mut receiving, more).0, Arrival::Cut);
        // All of it came but the last word.
        let (arrival, said) =
            resumed(&mut receiving, vec![FileMessage::From { offset: 4 }, file("b", 5), data(1)]);
        assert_eq!(arrival, Arrival::Cut);
        assert_eq!(said[0], FileMessage::Held { item: 1, offset: 4, digest: sha(b"eeee") });
        let (arrival, said) = resumed(&mut receiving, vec![FileMessage::From { offset: 0 }, FileMessage::Done]);
        assert_eq!(said[0], FileMessage::Held { item: 2, offset: 0, digest: sha(b"") });
        assert_eq!(arrival, Arrival::Saved { name: "a".to_owned(), count: 2 });
    }

    #[test]
    fn half_a_block_is_thrown_away_with_the_link() {
        let saved = Saved::new();
        let mut receiving = Receiving::new(offer(3, NUMBERS + 5), saved.store());
        let half = heard(block(FileMethod::Lzfse, LZFSE, UNPACKED).into_iter().take(2));
        assert_eq!(run(&mut receiving, false, half).0, Arrival::Cut);
        let mut sent = vec![FileMessage::From { offset: 0 }];
        sent.extend(block(FileMethod::Lzfse, LZFSE, UNPACKED));
        sent.push(FileMessage::Done);
        assert_eq!(resumed(&mut receiving, sent).0, Arrival::Saved { name: "Notes".to_owned(), count: 1 });
    }

    #[test]
    fn one_taken_up_only_goes_on_from_what_is_held() {
        for wrong in [
            vec![file("b", 5)],
            vec![FileMessage::From { offset: 1 }],
            vec![FileMessage::From { offset: 2 }, data(3)],
            vec![FileMessage::From { offset: 2 }, file("c", 5)],
            vec![FileMessage::From { offset: 2 }, FileMessage::From { offset: 2 }],
        ] {
            let saved = Saved::new();
            assert_eq!(resumed(&mut cut(&saved), wrong).0, BAD);
            assert_eq!(saved.names(), [""; 0]);
        }
    }

    #[test]
    fn a_sender_that_gave_up_meanwhile_isnt_read_back_for() {
        let saved = Saved::new();
        let mut receiving = cut(&saved);
        let cancelled = heard([FileMessage::Failed(FileFailure::Cancelled)]);
        assert_eq!(run(&mut receiving, true, cancelled), (Arrival::Failed(FileFailure::Cancelled), vec![]));
    }

    #[test]
    fn what_cant_be_read_back_is_asked_for_from_its_start() {
        let saved = Saved::new();
        let mut receiving = cut(&saved);
        receiving.store.reopen(&path("b"), 1).unwrap();
        let sent = vec![FileMessage::From { offset: 0 }, file("b", 5), data(5), FileMessage::Done];
        let (arrival, said) = resumed(&mut receiving, sent);
        assert_eq!(said[0], FileMessage::Held { item: 1, offset: 0, digest: sha(b"") });
        assert_eq!(arrival, Arrival::Saved { name: "a".to_owned(), count: 2 });
    }

    // A Mac's sender waits with 131,077 bytes ungiven, however small its pieces.
    #[test]
    fn a_sender_is_given_room_before_it_waits() {
        let saved = Saved::new();
        let (hand, incoming) = channel(1);
        let (say, mut told) = unbounded_channel();
        let store = saved.store();
        let mut receiving = Receiving::new(offer(1, 1_000_000), store);
        let receiver = std::thread::spawn(move || receiving.run(false, incoming, &say));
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
    fn a_name_takes_room_as_data_does() {
        let saved = Saved::new();
        let mut receiving = Receiving::new(offer(3_000, 0), saved.store());
        let sent = (0..3_000).map(|number| file(&format!("a name of some length {number}"), 0));
        let (_, said) = run(&mut receiving, false, heard(sent));
        assert!(said.iter().any(|said| matches!(said, FileMessage::Credit { .. })), "{} words", said.len());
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
