//! What may arrive in one transfer, decided before anything is written: `FileIntake`'s rules. That two names are one
//! place is the disk's to say, as disks here tell `Readme` from `README`: `store.rs` makes each thing new or fails.

use crate::wire::{FileFailure, FileItem, FileOffer};
use std::collections::{HashMap, HashSet};

// What the paths of folders and links may take of memory: both are kept to the end, and 100,000 of the longest would
// take 1.7 GB (measured). 100,000 ten folders deep, of 20 letters each, take 84 MB.
const KEPT_MOST: usize = 128 * 1024 * 1024;
// What a name takes beside its letters, about.
const NAME_COST: usize = 64;

/// A link to make once every file is written.
#[derive(Debug, PartialEq, Eq)]
pub struct Link {
    pub path: Vec<String>,
    /// `..` for each folder up, then the path down.
    pub target: String,
    // The name at the top of the transfer it points under.
    top: String,
}

/// The file whose data is arriving.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Open {
    pub path: Vec<String>,
    pub changed: u64,
    size: u64,
    runs: bool,
    left: u64,
}

pub struct Intake {
    pub offer: FileOffer,
    items: u32,
    bytes: u64,
    kept: usize,
    /// Each folder and its date, which writing in it changes.
    pub folders: HashMap<Vec<String>, u64>,
    /// The names at the top, in the order they came.
    pub tops: Vec<String>,
    pub links: Vec<Link>,
    /// Whether a link climbs to the top and down again by a name there: saved apart, an item given another name would
    /// leave it pointing at whatever has that name in the folder it is saved in.
    pub are_tied: bool,
    pub open: Option<Open>,
    /// The open file was taken up again after a cut, and its entry has to come again before its bytes.
    pub is_reopened: bool,
}

impl Intake {
    pub fn new(offer: FileOffer) -> Self {
        Self {
            offer,
            items: 0,
            bytes: 0,
            kept: 0,
            folders: HashMap::new(),
            tops: Vec::new(),
            links: Vec::new(),
            are_tied: false,
            open: None,
            is_reopened: false,
        }
    }

    /// Where the transfer stands should its link be cut now: every item before this one came whole, and so many bytes
    /// of it, the open file.
    pub fn held(&self) -> (u32, u64) {
        self.open.as_ref().map_or((self.items, 0), |open| (self.items - 1, open.size - open.left))
    }

    /// The bytes that came so far.
    pub fn written(&self) -> u64 {
        self.bytes - self.open.as_ref().map_or(0, |open| open.left)
    }

    /// The sender goes on with a transfer that was cut, from the bytes held of the open file or from its start, and
    /// from nowhere else.
    pub fn resume(&mut self, offset: u64) -> Result<(), FileFailure> {
        if offset != 0 && offset != self.held().1 {
            return Err(FileFailure::BadEntry);
        }
        if let Some(open) = &mut self.open {
            open.left = open.size - offset;
            self.is_reopened = true;
        }
        Ok(())
    }

    /// An entry came: why the transfer fails, or nothing to make it, or to go on with it when it came again.
    pub fn entry(&mut self, path: &[String], changed: u64, item: &FileItem) -> Result<(), FileFailure> {
        if std::mem::take(&mut self.is_reopened) {
            let is_same = self.open.as_ref().is_some_and(|open| {
                let file = FileItem::File { size: open.size, runs: open.runs };
                open.path == path && open.changed == changed && *item == file
            });
            return if is_same { Ok(()) } else { Err(FileFailure::BadEntry) };
        }
        let (name, folder) = path.split_last().ok_or(FileFailure::BadEntry)?;
        // Only the folder it is in is looked up: that one was let in only once every folder above it had come.
        let has_folder = folder.is_empty() || self.folders.contains_key(folder);
        if self.open.is_some() || self.items >= self.offer.items || !has_folder {
            return Err(FileFailure::BadEntry);
        }
        match item {
            FileItem::File { size, runs } => {
                let bytes = self.bytes.checked_add(*size).filter(|bytes| *bytes <= self.offer.bytes);
                self.bytes = bytes.ok_or(FileFailure::BadEntry)?;
                self.open =
                    (*size > 0).then(|| Open { path: path.to_vec(), changed, size: *size, runs: *runs, left: *size });
            }
            FileItem::Folder => {
                self.keep(path)?;
                self.folders.insert(path.to_vec(), changed);
            }
            FileItem::Link { up, path: down } => {
                // Reading the message made sure that it climbs no higher than the top.
                let kept = folder.len().checked_sub(usize::from(*up)).ok_or(FileFailure::BadEntry)?;
                let top = folder[..kept].iter().chain(down).next().ok_or(FileFailure::BadEntry)?.clone();
                let target = std::iter::repeat_n("..", usize::from(*up)).chain(down.iter().map(String::as_str));
                let target = target.collect::<Vec<_>>().join("/");
                self.keep(path)?;
                self.keep(down)?;
                self.are_tied |= kept == 0;
                self.links.push(Link { path: path.to_vec(), target, top });
            }
        }
        self.items += 1;
        if folder.is_empty() {
            self.tops.push(name.clone());
        }
        Ok(())
    }

    fn keep(&mut self, path: &[String]) -> Result<(), FileFailure> {
        self.kept += path.iter().map(|name| name.len() + NAME_COST).sum::<usize>();
        if self.kept <= KEPT_MOST { Ok(()) } else { Err(FileFailure::BadEntry) }
    }

    /// Data came for the open file: that file, once this was the last of it.
    pub fn data(&mut self, count: usize) -> Result<Option<Open>, FileFailure> {
        let open = self.open.as_mut().filter(|_| !self.is_reopened).ok_or(FileFailure::BadEntry)?;
        open.left = open.left.checked_sub(count as u64).ok_or(FileFailure::BadEntry)?;
        Ok(if open.left == 0 { self.open.take() } else { None })
    }

    /// Done came: everything offered must have, and every link must point under a name at the top. A Mac takes names
    /// alike but for case as one, so a link of its may say one so.
    pub fn done(&self) -> Result<(), FileFailure> {
        let tops: HashSet<String> = self.tops.iter().map(|top| top.to_lowercase()).collect();
        let is_whole = self.open.is_none() && self.items == self.offer.items && self.bytes == self.offer.bytes;
        if is_whole && self.links.iter().all(|link| tops.contains(&link.top.to_lowercase())) {
            Ok(())
        } else {
            Err(FileFailure::BadEntry)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::wire::FilePurpose;

    const BAD: Result<(), FileFailure> = Err(FileFailure::BadEntry);

    fn intake(items: u32, bytes: u64) -> Intake {
        Intake::new(FileOffer { purpose: FilePurpose::Kept, x: 0, y: 0, items, bytes, name: "a".to_owned() })
    }

    fn path(text: &str) -> Vec<String> {
        text.split('/').map(str::to_owned).collect()
    }

    fn file(intake: &mut Intake, at: &str, size: u64) -> Result<(), FileFailure> {
        intake.entry(&path(at), 0, &FileItem::File { size, runs: false })
    }

    fn folder(intake: &mut Intake, at: &str) -> Result<(), FileFailure> {
        intake.entry(&path(at), 0, &FileItem::Folder)
    }

    fn link(intake: &mut Intake, at: &str, up: u8, down: &str) -> Result<(), FileFailure> {
        intake.entry(&path(at), 0, &FileItem::Link { up, path: path(down) })
    }

    #[test]
    fn no_more_comes_than_was_offered() {
        let mut one = intake(1, 5);
        assert_eq!(file(&mut one, "a", 6), BAD);
        assert_eq!(file(&mut one, "a", 0), Ok(()));
        assert_eq!(file(&mut one, "b", 0), BAD);
        let mut two = intake(2, u64::MAX);
        assert_eq!(file(&mut two, "a", u64::MAX), Ok(()));
        two.open = None;
        assert_eq!(file(&mut two, "b", 1), BAD);
    }

    #[test]
    fn nothing_comes_before_its_folder_or_under_what_is_none() {
        let mut intake = intake(9, 0);
        assert_eq!(file(&mut intake, "a/b", 0), BAD);
        assert_eq!(file(&mut intake, "f", 0), Ok(()));
        assert_eq!(file(&mut intake, "f/b", 0), BAD);
        assert_eq!(link(&mut intake, "l", 0, "f"), Ok(()));
        assert_eq!(file(&mut intake, "l/b", 0), BAD);
        assert_eq!(folder(&mut intake, "a"), Ok(()));
        assert_eq!(file(&mut intake, "a/b", 0), Ok(()));
    }

    #[test]
    fn paths_that_would_fill_the_memory_are_refused() {
        let mut intake = intake(100_000, 0);
        let longest = vec!["n".repeat(255); 32].join("/");
        folder(&mut intake, "a").unwrap();
        let taken = (0..100_000).take_while(|name| link(&mut intake, &name.to_string(), 0, &longest).is_ok()).count();
        assert!((13_000..13_200).contains(&taken), "{taken} of the longest links were taken");
    }

    #[test]
    fn a_files_data_is_its_size_and_the_next_waits_for_it() {
        let mut intake = intake(2, 9);
        assert_eq!(intake.data(1), Err(FileFailure::BadEntry));
        assert_eq!(file(&mut intake, "a", 5), Ok(()));
        assert_eq!(intake.data(3), Ok(None));
        assert_eq!(file(&mut intake, "b", 1), BAD);
        assert_eq!(intake.data(2).map(|open| open.map(|open| open.path)), Ok(Some(path("a"))));
        assert_eq!(file(&mut intake, "b", 1), Ok(()));
        assert_eq!(intake.data(2), Err(FileFailure::BadEntry));
    }

    #[test]
    fn a_transfer_taken_up_goes_on_from_what_is_held_or_the_files_start() {
        let held = |offset| {
            let mut intake = intake(2, 9);
            file(&mut intake, "a", 4).unwrap();
            intake.data(4).unwrap();
            file(&mut intake, "b", 5).unwrap();
            intake.data(3).unwrap();
            assert_eq!((intake.held(), intake.written()), ((1, 3), 7));
            let resumed = intake.resume(offset);
            (intake, resumed)
        };
        assert_eq!(held(2).1, BAD);
        for (offset, left) in [(3, 2), (0, 5)] {
            let (mut intake, resumed) = held(offset);
            assert_eq!(resumed, Ok(()));
            assert_eq!(intake.data(1), Err(FileFailure::BadEntry), "its entry comes first");
            assert_eq!(file(&mut intake, "b", 5), Ok(()));
            assert!(intake.data(left).unwrap().is_some());
            assert_eq!(intake.done(), Ok(()));
        }
        let (mut other, _) = held(3);
        assert_eq!(file(&mut other, "b", 6), BAD);
        let mut between = intake(2, 0);
        file(&mut between, "a", 0).unwrap();
        assert_eq!((between.held(), between.resume(0)), ((1, 0), Ok(())));
        assert_eq!(file(&mut between, "b", 0), Ok(()));
    }

    #[test]
    fn done_wants_every_item_and_byte() {
        let mut intake = intake(2, 5);
        assert_eq!(intake.done(), BAD);
        folder(&mut intake, "a").unwrap();
        assert_eq!(intake.done(), BAD);
        file(&mut intake, "a/b", 5).unwrap();
        assert_eq!(intake.done(), BAD);
        intake.data(5).unwrap();
        assert_eq!(intake.done(), Ok(()));
    }

    #[test]
    fn a_link_points_under_a_name_that_came() {
        let linked = |up, down| {
            let mut intake = intake(2, 0);
            folder(&mut intake, "Work").unwrap();
            link(&mut intake, "Work/latest", up, down).unwrap();
            (intake.done(), intake.are_tied, intake.links.remove(0).target)
        };
        assert_eq!(linked(0, "notes"), (Ok(()), false, "notes".to_owned()));
        assert_eq!(linked(1, "Work/notes"), (Ok(()), true, "../Work/notes".to_owned()));
        assert_eq!(linked(1, "work/notes"), (Ok(()), true, "../work/notes".to_owned()));
        assert_eq!(linked(1, "Other"), (BAD, true, "../Other".to_owned()));
    }
}
