import Foundation

/// The viewer's words for files or a picture copied on the other Mac and brought here. `name` is the other Mac's name,
/// `file` the first item's, `size` how many bytes, as Finder says it, and `here` the device they come to, which each
/// sentence names as its own.
extension ViewerWords {
  static let bring = String(
    localized: "Bring",
    comment: "Viewer: fetches files copied on the other Mac that didn't come by themselves"
  )
  static let pictureTooBigToBring = String(
    localized: "That picture is too big to bring here.",
    comment: "Viewer: a picture copied on the other Mac is larger than one is held"
  )

  static func shown(here: Here) -> String {
    switch here {
    case .mac:
      String(localized: "Shown in Finder", comment: "Viewer: brought files are shown in Finder")
    case .iPad, .iPhone:
      String(localized: "In Files", comment: "Viewer: brought files are in the Files app on this iPhone or iPad")
    }
  }

  static func gettingFrom(_ file: String, items: UInt32, picture: Bool, from name: String) -> String {
    if picture {
      return String(
        localized: "Getting a picture from \(name)…",
        comment: "Viewer: a picture copied on the other Mac coming here"
      )
    }
    return items == 1
      ? String(
        localized: "Getting \(file) from \(name)…",
        comment: "Viewer: a file copied on the other Mac coming here"
      )
      : String(
        localized: "Getting \(items) items from \(name)…",
        comment: "Viewer: files copied on the other Mac coming here"
      )
  }

  static let notNow = String(
    localized: "Not Now",
    comment: "Viewer: on an iPhone or iPad, puts away the card asking to bring what was copied on the other Mac"
  )

  /// The name of the button that puts away a copy waiting for Bring: Not Now on an iPhone or iPad, which asks before
  /// each copy made as it holds the other Mac; Cancel on a Mac.
  static func putAway(here: Here) -> String {
    switch here {
    case .mac: cancelTransfer
    case .iPad, .iPhone: notNow
    }
  }

  static let pictureCopied = String(
    localized: "Picture copied",
    comment: "Viewer on iOS: a picture copied on the Mac waits for Bring; its size and the Mac's name are under it"
  )

  static func copied(_ file: String, items: UInt32) -> String {
    items == 1
      ? String(
        localized: "\(file) copied",
        comment: "Viewer on iOS: a file copied on the Mac waits for Bring; its size and the Mac's name are under it"
      )
      : String(
        localized: "\(items) items copied",
        comment: "Viewer on iOS: files copied on the Mac wait for Bring; their size and the Mac's name are under it"
      )
  }

  static func bringHere(_ file: String, items: UInt32) -> String {
    items == 1
      ? String(
        localized: "Bring \(file) here?",
        comment: "Viewer: a file copied on the other Mac is too large to come by itself, and waits for Bring"
      )
      : String(
        localized: "Bring \(items) items here?",
        comment: "Viewer: files copied on the other Mac are too large to come by themselves, and wait for Bring"
      )
  }

  static func offeredSize(_ size: String, on name: String) -> String {
    String(
      localized: "\(size) on \(name)",
      comment: "Viewer: under a copy waiting for Bring, how large it is and which Mac it is on"
    )
  }

  static func placed(_ file: String, items: UInt32, in folder: String) -> String {
    items == 1
      ? String(
        localized: "\(file) is in \(folder).",
        comment: "Viewer: a file dragged out of the picture was put where it was dropped"
      )
      : String(
        localized: "\(items) items are in \(folder).",
        comment: "Viewer: files dragged out of the picture were put where they were dropped"
      )
  }

  static func placedSome(_ placed: Int, of asked: Int, in folder: String) -> String {
    placed == 1
      ? String(
        localized: "1 of \(asked) items is in \(folder).",
        comment: "Viewer: only one of the files dragged out of the picture could be put where they were dropped"
      )
      : String(
        localized: "\(placed) of \(asked) items are in \(folder).",
        comment: "Viewer: only some of the files dragged out of the picture could be put where they were dropped"
      )
  }

  static func copiedFrom(_ name: String, here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: "Copied from \(name). Press ⌘V to paste.",
        comment: "Viewer: what was copied on the other Mac is on this Mac's clipboard"
      )
    case .iPad, .iPhone:
      String(
        localized: "Copied from \(name) to \(here.named)'s clipboard.",
        comment: "Viewer: what was copied on the other Mac is on this device's clipboard; the second name is its"
      )
    }
  }

  static let share = String(
    localized: "Share…",
    comment: "Viewer: opens the system's share sheet with the files brought here and saved"
  )

  static func inFiles(_ folder: String) -> String {
    String(
      localized: "Files › Echo › \(folder)",
      comment: "Viewer: where files brought to an iPhone or iPad are saved, as Files shows it; the name is the Mac's"
    )
  }

  static func savedInFiles(_ saved: Int, of asked: Int) -> String {
    if saved == asked {
      return String(
        localized: "Saved in Files.",
        comment: "Viewer: files brought to an iPhone or iPad were saved in Files, in a folder that moved meanwhile"
      )
    }
    return saved == 1
      ? String(
        localized: "1 of \(asked) items was saved in Files.",
        comment: "Viewer: only one of the files brought to an iPhone or iPad was saved, in a folder moved meanwhile"
      )
      : String(
        localized: "\(saved) of \(asked) items were saved in Files.",
        comment: "Viewer: only some of the files brought to an iPhone or iPad were saved, in a folder moved meanwhile"
      )
  }

  static func clipboardAway(from name: String, here: Here) -> String {
    String(
      localized: "The picture from \(name) wasn't put on \(here.named)'s clipboard while Echo was away.",
      comment: "Viewer: a picture from the other Mac came while this device's clipboard couldn't be written"
    )
  }

  static func copiedHereMeanwhile(_ file: String, items: UInt32) -> String {
    items == 1
      ? String(
        localized: "You copied something else here, so \(file) isn't on the clipboard.",
        comment: "Viewer: brought files were shown in Finder, as something was copied on this Mac while they came"
      )
      : String(
        localized: "You copied something else here, so the \(items) items aren't on the clipboard.",
        comment: "Viewer: several brought files were shown in Finder, as something was copied here while they came"
      )
  }

  static func noRoomHere(for size: String, here: Here) -> String {
    String(
      localized: "\(here.namedFirst) has no room for \(size). Nothing was brought.",
      comment: "Viewer: brought files don't fit here; the first name is this device's, as \"This Mac\""
    )
  }

  static func lockedThereCopy(_ name: String) -> String {
    String(
      localized: "\(name) is locked. Unlock it there, then copy again.",
      comment: "Viewer: files fetched while the other Mac is locked"
    )
  }

  static func copyReplaced(_ name: String) -> String {
    String(
      localized: "That copy on \(name) was replaced. Copy it again there.",
      comment: "Viewer: something newer was copied on the other Mac before Bring"
    )
  }

  static func droppedNotBrought(_ file: String, items: UInt32) -> String {
    items == 1
      ? String(
        localized: "The connection dropped. \(file) wasn't brought.",
        comment: "Viewer: the link ended while files came"
      )
      : String(
        localized: "The connection dropped. \(items) items weren't brought.",
        comment: "Viewer: the link ended while several files came"
      )
  }

  static func didntAnswer(_ name: String, _ file: String, items: UInt32) -> String {
    items == 1
      ? String(
        localized: "\(name) didn't answer in time. \(file) wasn't brought.",
        comment: "Viewer: the other Mac didn't start sending files in time"
      )
      : String(
        localized: "\(name) didn't answer in time. \(items) items weren't brought.",
        comment: "Viewer: the other Mac didn't start sending several files in time"
      )
  }

  static func couldntReadThere(_ name: String, _ file: String) -> String {
    String(
      localized: "\(name) couldn't read \(file).",
      comment: "Viewer: the other Mac couldn't read files copied there"
    )
  }

  static func couldntReadOneThere(_ name: String) -> String {
    String(
      localized: "\(name) couldn't read one of the files.",
      comment: "Viewer: the other Mac couldn't read one of several files copied there"
    )
  }

  static func couldntSave(_ file: String, here: Here) -> String {
    String(
      localized: "\(here.namedFirst) couldn't save \(file).",
      comment: "Viewer: brought files couldn't be written here; the first name is this device's, as \"This Mac\""
    )
  }

  static func couldntSaveAll(here: Here) -> String {
    String(
      localized: "\(here.namedFirst) couldn't save all of the files.",
      comment: """
        Viewer: some or all of several brought files couldn't be written here, and which isn't known; the name is this \
        device's, as "This Mac"
        """
    )
  }

  static func notBrought(_ file: String, _ name: String) -> String {
    String(
      localized: "\(file) couldn't be brought from \(name). Nothing was kept.",
      comment: "Viewer: the other Mac sent what it hadn't offered"
    )
  }

  static func filesUnreadable(_ name: String) -> String {
    String(
      localized:
        "\(name) couldn't read the files copied there. Check Files & Folders for Echo there, in Privacy & Security.",
      comment: "Viewer: files copied on the other Mac couldn't be read there"
    )
  }
}
