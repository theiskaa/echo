//! Where one transfer is written, and how it is saved: `FileStore+Disk` and `SavedFolder+Disk`. Every name is another
//! device's, so each is opened from the folder that holds it, never through a link, and nothing is ever replaced.

use super::places::{arriving_name, candidates, random_name};
use rustix::fs::{
    AtFlags, CWD, FlockOperation, Mode, OFlags, RenameFlags, StatxFlags, Timespec, Timestamps, UTIME_OMIT, flock,
    fstatvfs, mkdirat, openat, renameat_with, statx, symlinkat, utimensat,
};
use rustix::io::Errno;
use std::fs::{self, File};
use std::io::{self, Seek, SeekFrom};
use std::os::fd::{AsRawFd, OwnedFd};
use std::path::Path;

/// A folder, opened inside another or by its whole path. The last name of it is never followed as a link.
pub fn open_folder(within: Option<&OwnedFd>, path: &Path) -> io::Result<OwnedFd> {
    let flags = OFlags::RDONLY | OFlags::DIRECTORY | OFlags::NOFOLLOW | OFlags::CLOEXEC;
    let opened = match within {
        Some(folder) => openat(folder, path, flags, Mode::empty()),
        None => openat(CWD, path, flags, Mode::empty()),
    };
    Ok(opened?)
}

/// Marks a folder as in use for as long as it is open.
pub fn hold(folder: &OwnedFd) -> Result<(), Errno> {
    flock(folder, FlockOperation::NonBlockingLockExclusive)
}

/// One transfer's folder, hidden in the one it is saved in. It goes with all that is in it unless it was saved.
pub struct Store {
    saved: OwnedFd,
    folder: OwnedFd,
    name: String,
    // It was removed, or saved whole under a name of the person's.
    is_gone: bool,
}

impl Store {
    pub fn new(saved: OwnedFd) -> io::Result<Self> {
        let name = arriving_name();
        // Only the person here may look in what is arriving.
        mkdirat(&saved, &name, Mode::RWXU)?;
        let folder = open_folder(Some(&saved), Path::new(&name))?;
        // Another copy of Echo is clearing it away. Where locks can't be had nothing is ever cleared.
        if hold(&folder) == Err(Errno::WOULDBLOCK) {
            return Err(Errno::WOULDBLOCK.into());
        }
        Ok(Self { saved, folder, name, is_gone: false })
    }

    pub fn folder(&self, path: &[String]) -> io::Result<()> {
        let (within, name) = self.place(path)?;
        Ok(mkdirat(within.as_ref().unwrap_or(&self.folder), name, Mode::from_raw_mode(0o777))?)
    }

    /// A new file, which may be run or not.
    pub fn file(&self, path: &[String], runs: bool) -> io::Result<File> {
        let (within, name) = self.place(path)?;
        let flags = OFlags::WRONLY | OFlags::CREATE | OFlags::EXCL | OFlags::NOFOLLOW | OFlags::CLOEXEC;
        let mode = Mode::from_raw_mode(if runs { 0o777 } else { 0o666 });
        let file = openat(within.as_ref().unwrap_or(&self.folder), name, flags, mode)?;
        Ok(File::from(file))
    }

    /// A file cut short, cut back to its first bytes and open to go on after them.
    pub fn reopen(&self, path: &[String], length: u64) -> io::Result<File> {
        let mut file = self.opened(path, OFlags::WRONLY)?;
        if file.metadata()?.len() < length {
            return Err(io::ErrorKind::UnexpectedEof.into());
        }
        file.set_len(length)?;
        file.seek(SeekFrom::End(0))?;
        Ok(file)
    }

    /// A file cut short, open to read what came of it.
    pub fn read(&self, path: &[String]) -> io::Result<File> {
        self.opened(path, OFlags::RDONLY)
    }

    fn opened(&self, path: &[String], how: OFlags) -> io::Result<File> {
        let (within, name) = self.place(path)?;
        let flags = how | OFlags::NOFOLLOW | OFlags::CLOEXEC;
        Ok(File::from(openat(within.as_ref().unwrap_or(&self.folder), name, flags, Mode::empty())?))
    }

    /// The room left on the disk it is on.
    pub fn room(&self) -> io::Result<u64> {
        room(&self.saved)
    }

    pub fn link(&self, path: &[String], target: &str) -> io::Result<()> {
        let (within, name) = self.place(path)?;
        Ok(symlinkat(target, within.as_ref().unwrap_or(&self.folder), name)?)
    }

    /// Dates a file or folder as it was on the other device. One that can't be keeps the date it has: that isn't worth
    /// the file.
    pub fn date(&self, path: &[String], changed: u64) {
        let Ok((within, name)) = self.place(path) else { return };
        let dates = Timestamps {
            last_access: Timespec { tv_sec: 0, tv_nsec: UTIME_OMIT },
            last_modification: Timespec { tv_sec: i64::try_from(changed).unwrap_or(i64::MAX), tv_nsec: 0 },
        };
        let _ = utimensat(within.as_ref().unwrap_or(&self.folder), name, &dates, AtFlags::SYMLINK_NOFOLLOW);
    }

    /// Saves what arrived whole, in the folder it arrived in or in `another` on the same disk, each item under its own
    /// name or the first free one after it: the name the first was given. Items tied by a link go in together, in one
    /// folder named as the first.
    pub fn save(&mut self, another: Option<&OwnedFd>, tops: &[String], are_tied: bool) -> io::Result<String> {
        let into = another.unwrap_or(&self.saved);
        let first = tops.first().ok_or(io::ErrorKind::NotFound)?;
        if are_tied {
            let name = free(&self.saved, &self.name, into, first)?;
            self.is_gone = true;
            return Ok(name);
        }
        let mut names = Vec::with_capacity(tops.len());
        for top in tops {
            names.push(free(&self.folder, top, into, top)?);
        }
        self.remove();
        Ok(names.swap_remove(0))
    }

    /// Gives what arrived whole a folder of its own, which stays only if it is left there: the folder's name. In it
    /// each item keeps the name it was sent by.
    pub fn set_apart(&mut self) -> io::Result<String> {
        self.name = free(&self.saved, &self.name, &self.saved, &random_name())?;
        Ok(self.name.clone())
    }

    /// Leaves what was set apart where it is.
    pub fn leave(mut self) {
        self.is_gone = true;
    }

    // By the folder held open, wherever that is now.
    fn remove(&mut self) {
        self.is_gone = true;
        let _ = fs::remove_dir_all(format!("/proc/self/fd/{}/{}", self.saved.as_raw_fd(), self.name));
    }

    // The folder a path's last name is in, opened a name at a time: none when that is the transfer's own.
    fn place<'a>(&self, path: &'a [String]) -> io::Result<(Option<OwnedFd>, &'a str)> {
        let (name, folders) = path.split_last().ok_or(io::ErrorKind::NotFound)?;
        let mut within = None;
        for folder in folders {
            within = Some(open_folder(Some(within.as_ref().unwrap_or(&self.folder)), Path::new(folder))?);
        }
        Ok((within, name))
    }
}

impl Drop for Store {
    fn drop(&mut self) {
        if !self.is_gone {
            self.remove();
        }
    }
}

// Moves an item to the first of its names that is free, taken in the same step as the move. A disk that can't do both
// at once says so, and nothing moves: two steps could replace a file made between them.
fn free(from: &OwnedFd, name: &str, to: &OwnedFd, wanted: &str) -> io::Result<String> {
    for candidate in candidates(wanted) {
        match renameat_with(from, name, to, &candidate, RenameFlags::NOREPLACE) {
            Err(Errno::EXIST) => {}
            moved => return Ok(moved.map(|()| candidate)?),
        }
    }
    Err(io::ErrorKind::AlreadyExists.into())
}

/// Whether what is in one folder can be moved to the other as it is. One disk shown at two places is two for that.
pub fn share_a_disk(one: &OwnedFd, other: &OwnedFd) -> bool {
    let place = |folder| {
        let look = statx(folder, "", AtFlags::EMPTY_PATH, StatxFlags::BASIC_STATS | StatxFlags::MNT_ID).ok()?;
        Some((look.stx_mnt_id, look.stx_dev_major, look.stx_dev_minor))
    };
    place(one).is_some_and(|one| place(other) == Some(one))
}

/// The room left on the disk a folder is on, for a person who isn't root.
pub fn room(folder: &OwnedFd) -> io::Result<u64> {
    let disk = fstatvfs(folder)?;
    Ok(disk.f_bavail.saturating_mul(disk.f_frsize))
}

#[cfg(test)]
pub mod tests {
    use super::*;
    use std::io::Write;
    use std::os::unix::fs::{MetadataExt, PermissionsExt, symlink};
    use std::path::PathBuf;

    /// A folder to save in, gone as the test ends.
    pub struct Saved(pub PathBuf);

    impl Saved {
        pub fn new() -> Self {
            let folder = std::env::temp_dir().join(format!("echo-saved-{:016x}", rand::random::<u64>()));
            fs::create_dir(&folder).unwrap();
            Self(folder)
        }

        pub fn store(&self) -> Store {
            Store::new(open_folder(None, &self.0).unwrap()).unwrap()
        }

        /// The names in it, in order.
        pub fn names(&self) -> Vec<String> {
            let mut names: Vec<String> =
                fs::read_dir(&self.0).unwrap().map(|entry| entry.unwrap().file_name().into_string().unwrap()).collect();
            names.sort();
            names
        }
    }

    impl Drop for Saved {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.0);
        }
    }

    pub fn path(text: &str) -> Vec<String> {
        text.split('/').map(str::to_owned).collect()
    }

    #[test]
    fn what_arrived_is_seen_only_once_it_is_saved_and_replaces_nothing() {
        let saved = Saved::new();
        fs::write(saved.0.join("note.txt"), "mine").unwrap();
        let mut store = saved.store();
        store.file(&path("note.txt"), false).unwrap().write_all(b"theirs").unwrap();
        assert_eq!(fs::metadata(saved.0.join(&store.name)).unwrap().permissions().mode() & 0o777, 0o700);
        assert_eq!(store.save(None, &path("note.txt"), false).unwrap(), "note 2.txt");
        assert_eq!(saved.names(), ["note 2.txt", "note.txt"]);
        assert_eq!(fs::read(saved.0.join("note.txt")).unwrap(), b"mine");
        assert_eq!(fs::read(saved.0.join("note 2.txt")).unwrap(), b"theirs");
    }

    #[test]
    fn one_that_isnt_saved_leaves_nothing() {
        let saved = Saved::new();
        let store = saved.store();
        store.folder(&path("a")).unwrap();
        store.file(&path("a/b"), false).unwrap();
        drop(store);
        assert_eq!(saved.names(), [""; 0]);
    }

    #[test]
    fn a_thing_is_made_new_or_not_at_all() {
        let saved = Saved::new();
        let store = saved.store();
        store.file(&path("a"), false).unwrap();
        store.link(&path("l"), "a").unwrap();
        assert!(store.file(&path("a"), false).is_err());
        assert!(store.file(&path("l"), false).is_err());
        assert!(store.folder(&path("a")).is_err());
        assert!(store.link(&path("a"), "l").is_err());
    }

    #[test]
    fn nothing_is_written_through_a_link() {
        let (saved, elsewhere) = (Saved::new(), Saved::new());
        let store = saved.store();
        symlink(&elsewhere.0, saved.0.join(&store.name).join("out")).unwrap();
        assert!(store.file(&path("out/a"), false).is_err());
        assert!(store.folder(&path("out/a")).is_err());
        store.date(&path("out"), 1);
        assert_ne!(fs::metadata(&elsewhere.0).unwrap().mtime(), 1);
        assert_eq!(elsewhere.names(), [""; 0]);
        let echo = saved.0.join("Echo");
        symlink(&elsewhere.0, &echo).unwrap();
        assert!(open_folder(None, &echo).is_err());
    }

    #[test]
    fn a_file_keeps_its_date_and_isnt_made_to_run() {
        let saved = Saved::new();
        let mut store = saved.store();
        drop(store.file(&path("run.sh"), false).unwrap());
        store.date(&path("run.sh"), 1_700_000_000);
        store.save(None, &path("run.sh"), false).unwrap();
        let kept = fs::metadata(saved.0.join("run.sh")).unwrap();
        assert_eq!((kept.mtime(), kept.permissions().mode() & 0o111), (1_700_000_000, 0));
    }

    #[test]
    fn items_tied_by_a_link_are_saved_in_one_folder() {
        let saved = Saved::new();
        fs::create_dir(saved.0.join("Work")).unwrap();
        let mut store = saved.store();
        store.folder(&path("Work")).unwrap();
        store.link(&path("latest"), "Work").unwrap();
        assert_eq!(store.save(None, &["Work".to_owned(), "latest".to_owned()], true).unwrap(), "Work 2");
        assert_eq!(saved.names(), ["Work", "Work 2"]);
        assert_eq!(fs::read_link(saved.0.join("Work 2/latest")).unwrap(), Path::new("Work"));
    }

    #[test]
    fn the_deepest_path_there_is_can_be_made() {
        let saved = Saved::new();
        let mut store = saved.store();
        let deep = vec!["n".repeat(255); 32];
        (1..32).for_each(|depth| store.folder(&deep[..depth]).unwrap());
        store.file(&deep, false).unwrap();
        assert_eq!(store.save(None, &deep[..1], false).unwrap(), deep[0]);
        // Too long to be removed by its whole path, as the test's own folder is.
        assert_eq!(saved.names().len(), 1);
    }
}
