//! What was copied here, as the entries of one transfer: `FileWalk`. A folder goes before what is in it, in the order
//! of names, and a link only when what it points at goes too, so none reaches outside what was copied. Pipes, sockets
//! and devices are left out.

use super::places::{candidates, fitted};
use crate::wire::{
    DRAG_MAX_ITEMS, DragItem, DragItemKind, FILE_OFFER_MAX_ITEMS, FileItem, WIRE_PATH_MAX, is_allowed_path_part,
};
use std::collections::HashSet;
use std::fs::{self, Metadata};
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Component, Path, PathBuf};
use std::sync::Arc;

/// What a picture goes by, as `HeldPicture.name`.
pub const PICTURE: &str = "Picture.png";

/// Everything a transfer carries.
#[derive(Default)]
pub struct Walk {
    pub items: Vec<Item>,
    /// The bytes of every file.
    pub bytes: u64,
    /// The names of what was copied, as they go: two of one name, from different folders, get a number.
    pub roots: Vec<String>,
}

pub struct Item {
    pub path: Vec<String>,
    pub changed: u64,
    pub item: FileItem,
    /// Where a file's bytes are.
    pub source: Option<Source>,
}

pub enum Source {
    Disk(PathBuf),
    Memory(Arc<[u8]>),
}

/// Why what was copied can't all go.
#[derive(Debug, PartialEq, Eq)]
pub enum Unsendable {
    /// Something in what goes by this name can't be read, or named there.
    Unreadable(String),
    /// More than a transfer carries.
    TooMany,
    Stopped,
}

impl Walk {
    /// Looks through what was copied, until it `stops`, which is asked before each item.
    pub fn new(copied: &[PathBuf], stops: impl Fn() -> bool) -> Result<Self, Unsendable> {
        if copied.is_empty() {
            return Err(Unsendable::TooMany);
        }
        let places = places(copied)?;
        let mut walking = Walking { walk: Self::default(), places: &places, stops, ended: None };
        for (real, name) in &places {
            if walking.add(real, std::slice::from_ref(name)).is_none() {
                return Err(walking.ended.unwrap_or_else(|| Unsendable::Unreadable(name.clone())));
            }
        }
        let mut walk = walking.walk;
        walk.roots = places.into_iter().map(|(_, name)| name).collect();
        if walk.items.is_empty() { Err(Unsendable::Unreadable(shown(&copied[0]))) } else { Ok(walk) }
    }

    /// Whether so many bytes of this item can have come: some of a file, but not all, or none.
    pub fn has(&self, item: u32, offset: u64) -> bool {
        let size = match self.items.get(item as usize).map(|item| &item.item) {
            Some(FileItem::File { size, .. }) => *size,
            _ => 0,
        };
        item as usize <= self.items.len() && (offset == 0 || offset < size)
    }

    /// A picture held in memory.
    pub fn picture(bytes: Vec<u8>) -> Self {
        let size = bytes.len() as u64;
        let item = Item {
            path: vec![PICTURE.to_owned()],
            changed: 0,
            item: FileItem::File { size, runs: false },
            source: Some(Source::Memory(bytes.into())),
        };
        Self { items: vec![item], bytes: size, roots: vec![PICTURE.to_owned()] }
    }
}

// Where each thing copied is, and its name as it goes.
fn places(copied: &[PathBuf]) -> Result<Vec<(PathBuf, String)>, Unsendable> {
    let mut taken = HashSet::new();
    let place = |path: &PathBuf| {
        // One that is a link itself is followed.
        let place = fs::canonicalize(path).ok().and_then(|real| {
            let name = fitted(real.file_name()?.to_str()?);
            let name = candidates(&name).find(|name| taken.insert(key(name)))?;
            Some((real, name))
        });
        place.ok_or_else(|| Unsendable::Unreadable(shown(path)))
    };
    copied.iter().map(place).collect()
}

/// What a drag of files is offered as, each by the name and the kind it will go as: none when they can't be.
pub fn drag_items(files: &[PathBuf]) -> Option<Vec<DragItem>> {
    if !(1..=DRAG_MAX_ITEMS).contains(&files.len()) {
        return None;
    }
    let item = |(place, name): (PathBuf, String)| {
        let look = fs::symlink_metadata(place).ok()?;
        let kind = if look.is_dir() { DragItemKind::Folder } else { DragItemKind::File };
        ((look.is_file() || look.is_dir()) && is_allowed_path_part(&name)).then_some(DragItem { kind, name })
    };
    places(files).ok()?.into_iter().map(item).collect()
}

impl Item {
    /// Whether a file is still as it was looked at.
    pub fn is_unchanged(&self) -> bool {
        self.still(|look| self.item == file(look) && self.changed == changed(look))
    }

    /// Whether a file is still a file, and as large.
    pub fn is_as_large(&self) -> bool {
        self.still(|look| matches!(self.item, FileItem::File { size, .. } if size == look.len()))
    }

    fn still(&self, is_so: impl FnOnce(&Metadata) -> bool) -> bool {
        let Some(Source::Disk(path)) = &self.source else { return true };
        fs::symlink_metadata(path).is_ok_and(|look| look.is_file() && is_so(&look))
    }
}

fn changed(look: &Metadata) -> u64 {
    u64::try_from(look.mtime()).unwrap_or(0)
}

fn file(look: &Metadata) -> FileItem {
    FileItem::File { size: look.len(), runs: look.permissions().mode() & 0o111 != 0 }
}

/// What a person knows a file by.
pub fn shown(path: &Path) -> String {
    path.file_name().unwrap_or(path.as_os_str()).to_string_lossy().into_owned()
}

// Two names a Mac's disk takes as one: it tells them apart without case.
fn key(name: &str) -> String {
    name.to_lowercase()
}

struct Walking<'a, Stops> {
    walk: Walk,
    // Where each thing copied is, and its name as it goes.
    places: &'a [(PathBuf, String)],
    stops: Stops,
    // Why it ended, when it isn't for an item that can't go.
    ended: Option<Unsendable>,
}

impl<Stops: Fn() -> bool> Walking<'_, Stops> {
    fn add(&mut self, place: &Path, path: &[String]) -> Option<()> {
        if (self.stops)() {
            self.ended = Some(Unsendable::Stopped);
            return None;
        }
        if path.len() > WIRE_PATH_MAX || !path.last().is_some_and(|name| is_allowed_path_part(name)) {
            return None;
        }
        let look = fs::symlink_metadata(place).ok()?;
        if look.is_file() {
            self.put(path, &look, file(&look), Some(Source::Disk(place.to_owned())))?;
            self.walk.bytes = self.walk.bytes.saturating_add(look.len());
        } else if look.is_dir() {
            self.put(path, &look, FileItem::Folder, None)?;
            self.list(place, path)?;
        } else if look.is_symlink()
            && let Some((up, target)) = self.target(place, path)
        {
            self.put(path, &look, FileItem::Link { up, path: target }, None)?;
        }
        Some(())
    }

    fn list(&mut self, folder: &Path, path: &[String]) -> Option<()> {
        let mut names = Vec::new();
        for entry in fs::read_dir(folder).ok()? {
            names.push(entry.ok()?.file_name().into_string().ok()?);
        }
        names.sort_unstable();
        let mut taken = HashSet::new();
        for name in names {
            let sent = fitted(&name);
            let before = self.walk.items.len();
            self.add(&folder.join(&name), &[path, std::slice::from_ref(&sent)].concat())?;
            // Only what goes takes a name.
            if self.walk.items.len() > before && !taken.insert(key(&sent)) {
                return None;
            }
        }
        Some(())
    }

    fn put(&mut self, path: &[String], look: &Metadata, item: FileItem, source: Option<Source>) -> Option<()> {
        if self.walk.items.len() == FILE_OFFER_MAX_ITEMS as usize {
            self.ended = Some(Unsendable::TooMany);
            return None;
        }
        self.walk.items.push(Item { path: path.to_vec(), changed: changed(look), item, source });
        Some(())
    }

    // Where a link that goes as `path` points among what goes: how many folders up from its own, and the way down from
    // there. It is read as it is written, and nothing on the way is followed.
    fn target(&self, link: &Path, path: &[String]) -> Option<(u8, Vec<String>)> {
        let real = plain(&link.parent()?.join(fs::read_link(link).ok()?))?;
        let (root, inner) =
            self.places.iter().find_map(|(place, root)| Some((root, real.strip_prefix(place).ok()?)))?;
        let mut target = vec![root.clone()];
        for part in inner {
            target.push(fitted(part.to_str()?));
        }
        let is_nameable = target.len() <= WIRE_PATH_MAX && target.iter().all(|part| is_allowed_path_part(part));
        is_nameable.then(|| steps(&path[..path.len() - 1], &target))
    }
}

// A whole path without its `.` and `..`: none when it goes above the root.
fn plain(path: &Path) -> Option<PathBuf> {
    let mut plain = PathBuf::new();
    for part in path.components() {
        match part {
            Component::CurDir => {}
            Component::ParentDir => {
                if !plain.pop() {
                    return None;
                }
            }
            part => plain.push(part),
        }
    }
    Some(plain)
}

// The way from a folder to a target, both inside what goes. It is never empty: a link to a folder it is in climbs one
// more, and names it.
fn steps(folder: &[String], target: &[String]) -> (u8, Vec<String>) {
    let shared = folder.iter().zip(target).take_while(|(one, other)| one == other).count().min(target.len() - 1);
    // No path has more folders than a byte counts.
    ((folder.len() - shared) as u8, target[shared..].to_vec())
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::Saved;
    use super::*;
    use std::cell::Cell;
    use std::os::unix::fs::symlink;
    use std::os::unix::net::UnixListener;

    fn walk(copied: &[PathBuf]) -> Result<Walk, Unsendable> {
        Walk::new(copied, || false)
    }

    // Each item's path, and for a link where it points.
    fn listed(walk: &Walk) -> Vec<String> {
        let show = |item: &Item| match &item.item {
            FileItem::Link { up, path } => format!("{} -> {up} {}", item.path.join("/"), path.join("/")),
            _ => item.path.join("/"),
        };
        walk.items.iter().map(show).collect()
    }

    #[test]
    fn a_folder_goes_before_what_is_in_it_in_the_order_of_names() {
        let saved = Saved::new();
        let work = saved.0.join("Work");
        fs::create_dir_all(work.join("b")).unwrap();
        for (name, text) in [("c", "123"), ("a", "12"), ("b/d", "1")] {
            fs::write(work.join(name), text).unwrap();
        }
        // Neither sent nor counted.
        let _socket = UnixListener::bind(work.join("socket")).unwrap();
        let walk = walk(&[work]).unwrap();
        assert_eq!(listed(&walk), ["Work", "Work/a", "Work/b", "Work/b/d", "Work/c"]);
        assert_eq!((walk.bytes, walk.roots), (6, vec!["Work".to_owned()]));
    }

    #[test]
    fn a_drag_is_offered_as_up_to_64_files_and_folders_each_by_a_name_of_its_own() {
        let saved = Saved::new();
        let at = |name: &str| saved.0.join(name);
        fs::create_dir_all(at("in/a")).unwrap();
        fs::write(at("a"), "").unwrap();
        symlink(at("in"), at("link")).unwrap();
        let _socket = UnixListener::bind(at("socket")).unwrap();
        let item = |kind, name: &str| DragItem { kind, name: name.to_owned() };
        let items = [
            item(DragItemKind::File, "a"),
            item(DragItemKind::Folder, "a 2"),
            item(DragItemKind::Folder, "in"),
        ];
        assert_eq!(drag_items(&[at("a"), at("in/a"), at("link")]).as_deref(), Some(&items[..]));
        for files in [vec![], vec![at("a"), at("socket")], vec![at("gone")], vec![at("a"); 65]] {
            assert_eq!(drag_items(&files), None);
        }
        assert_eq!(drag_items(&vec![at("a"); 64]).unwrap().len(), 64);
    }

    #[test]
    fn a_link_goes_only_when_what_it_points_at_does() {
        let saved = Saved::new();
        let work = saved.0.join("Work");
        fs::create_dir_all(work.join("in")).unwrap();
        fs::write(work.join("a"), "").unwrap();
        let whole = work.join("a");
        for (link, target) in [
            ("in/near", Path::new("../a")),
            ("in/out", Path::new("../../secret")),
            ("in/parent", Path::new("..")),
            ("whole", &whole),
            ("outside", Path::new("/etc/passwd")),
        ] {
            symlink(target, work.join(link)).unwrap();
        }
        assert_eq!(
            listed(&walk(&[work]).unwrap()),
            ["Work", "Work/a", "Work/in", "Work/in/near -> 1 a", "Work/in/parent -> 2 Work", "Work/whole -> 0 a"]
        );
    }

    #[test]
    fn two_things_of_one_name_get_a_number_and_a_copied_link_is_followed() {
        let saved = Saved::new();
        for folder in ["one", "two"] {
            fs::create_dir(saved.0.join(folder)).unwrap();
        }
        fs::write(saved.0.join("one/Report.pdf"), "1").unwrap();
        fs::write(saved.0.join("two/report.pdf"), "22").unwrap();
        symlink("two/report.pdf", saved.0.join("link")).unwrap();
        let walk = walk(&[saved.0.join("one/Report.pdf"), saved.0.join("link")]).unwrap();
        assert_eq!(walk.roots, ["Report.pdf", "report 2.pdf"]);
        assert_eq!(walk.items[1].item, FileItem::File { size: 2, runs: false });
    }

    #[test]
    fn what_cant_all_go_doesnt_go() {
        let saved = Saved::new();
        let unreadable = |name: &str| Some(Unsendable::Unreadable(name.to_owned()));
        assert_eq!(walk(&[saved.0.join("gone")]).err(), unreadable("gone"));
        assert_eq!(walk(&[]).err(), Some(Unsendable::TooMany));
        // A Mac's disk takes the two as one.
        let work = saved.0.join("Work");
        fs::create_dir(&work).unwrap();
        fs::write(work.join("readme"), "").unwrap();
        fs::write(work.join("README"), "").unwrap();
        assert_eq!(walk(std::slice::from_ref(&work)).err(), unreadable("Work"));
        fs::remove_file(work.join("README")).unwrap();
        symlink("/etc/passwd", work.join("README")).unwrap();
        assert!(walk(std::slice::from_ref(&work)).is_ok());

        let looked = Cell::new(0);
        let stops = || looked.replace(looked.get() + 1) == 1;
        assert_eq!(Walk::new(&[work], stops).err(), Some(Unsendable::Stopped));
        assert_eq!(looked.get(), 2);
    }

    #[test]
    fn a_name_too_long_to_send_keeps_its_extension() {
        let saved = Saved::new();
        // What text can't hold is dropped first, and it is cut at a letter.
        let name = format!("\u{200B}{}.pdf", "é".repeat(124));
        fs::write(saved.0.join(&name), "").unwrap();
        assert_eq!(walk(&[saved.0.join(&name)]).unwrap().roots, [format!("{}.pdf", "é".repeat(124))]);
        assert_eq!(fitted(&format!("{}.pdf", "é".repeat(200))), format!("{}.pdf", "é".repeat(125)));
    }
}
