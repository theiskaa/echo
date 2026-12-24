import EchoLink
import Foundation

/// The words for a paste that sent nothing, as what was copied here couldn't go: why, saying the device whose copy it
/// is. `mac` is the other Mac's name.
extension ViewerWords {
  /// Why a paste sent nothing: on a Mac in the note over the picture, in the other Mac's name; on an iPhone or iPad
  /// under a title that says nothing was pasted (``notPasted``).
  ///
  /// - Parameters:
  ///   - miss: Why.
  ///   - here: This device.
  ///   - mac: The other Mac's name, which a Mac's words say.
  /// - Returns: The words.
  package static func pasteMissed(_ miss: PasteMiss, here: Here, mac: String) -> String {
    switch here {
    case .mac: pasteMissed(miss, on: mac)
    case .iPad, .iPhone: pasteMissed(miss, holding: here.named)
    }
  }

  /// What a note or a tip about a paste that sent nothing says first.
  package static let notPasted = String(
    localized: "Not pasted",
    comment: "Viewer: the title when a paste sent nothing on an iPhone or iPad, over why"
  )

  /// Why a paste sent nothing in one line, where no title says it did: a Mac's words as they are, and an iPhone's or
  /// iPad's after the title's.
  ///
  /// - Parameters:
  ///   - miss: Why.
  ///   - here: This device.
  ///   - mac: The other Mac's name, which a Mac's words say.
  /// - Returns: The words.
  package static func pasteMissedLine(_ miss: PasteMiss, here: Here, mac: String) -> String {
    let why = pasteMissed(miss, here: here, mac: mac)
    switch here {
    case .mac:
      return why
    case .iPad, .iPhone:
      return String(
        localized: "Not pasted. \(why)",
        comment: "Viewer: a note when a paste sent nothing on an iPhone or iPad; what follows is why, a sentence"
      )
    }
  }

  // On an iPhone or iPad, under a title that says nothing was pasted; the device is named as "this iPad".
  private static func pasteMissed(_ miss: PasteMiss, holding device: String) -> String {
    switch miss {
    case .nothing:
      String(
        localized: "Nothing is copied on \(device).",
        comment: "Under \"Not pasted\": no text is copied; the device is named as \"this iPad\""
      )
    case .notText:
      String(
        localized: "Echo can't send this kind of copy.",
        comment: "Under \"Not pasted\": the copy is no text, files or picture"
      )
    case .marked:
      String(
        localized: "The app you copied from keeps this private, so Echo doesn't send it.",
        comment: "Under \"Not pasted\": the copy is a password, or its app marked it private"
      )
    case .several:
      String(
        localized: "You copied several things. Copy one at a time.",
        comment: "Under \"Not pasted\": several items are copied at once"
      )
    case .unreadable:
      String(
        localized: "Echo couldn't read your copy. Allow Paste from Other Apps in Settings › Echo.",
        comment: "Under \"Not pasted\": reading the copy wasn't allowed"
      )
    case .tooLong:
      String(
        localized: "Your copy is too long to send. Copy a smaller part.",
        comment: "Under \"Not pasted\": the copied text is over the limit"
      )
    case .changed:
      String(
        localized: "Your copy changed while Echo read it. Paste again.",
        comment: "Under \"Not pasted\": something new was copied during the read"
      )
    case .notReady:
      String(
        localized: "Your copy wasn't ready yet. Paste again in a moment.",
        comment: "Under \"Not pasted\": its app didn't hand the files over in time"
      )
    case .notCopied:
      String(
        localized: "Echo couldn't keep your copy on \(device). Paste again.",
        comment: "Under \"Not pasted\": Echo couldn't copy the files; the device is named as \"this iPad\""
      )
    }
  }

  // On a Mac, where a ⌘V pasted nothing on the other Mac.
  private static func pasteMissed(_ miss: PasteMiss, on mac: String) -> String {
    switch miss {
    case .nothing:
      String(
        localized: "Nothing copied on this Mac to paste.",
        comment: "Viewer: a note when ⌘V pasted nothing, as no text is copied on this Mac"
      )
    case .notText:
      String(
        localized: "Echo can't send this kind of copy, so nothing was pasted on \(mac).",
        comment: "Viewer: a note when ⌘V pasted nothing, as what is copied is neither text, files nor a picture"
      )
    case .marked:
      String(
        localized: "Your copy is private, so nothing was pasted on \(mac).",
        comment: "Viewer: a note when ⌘V pasted nothing, as the copy is a password or its app marked it private"
      )
    case .several:
      String(
        localized: "Your copy holds several things, so nothing was pasted on \(mac). Copy one at a time.",
        comment: "Viewer: a note when ⌘V pasted nothing, as several things are copied at once"
      )
    case .unreadable:
      String(
        localized: "Echo couldn't read your copy, so nothing was pasted on \(mac).",
        comment: "Viewer: a note when ⌘V pasted nothing, as the copy couldn't be read"
      )
    case .tooLong:
      String(
        localized: "Your copy is too long to send, so nothing was pasted on \(mac). Copy a smaller part.",
        comment: "Viewer: a note when ⌘V pasted nothing, as the copied text is over the limit"
      )
    case .changed:
      String(
        localized: "Your copy changed while Echo read it, so nothing was pasted on \(mac). Paste again.",
        comment: "Viewer: a note when ⌘V pasted nothing, as something new was copied during the read"
      )
    case .notReady:
      String(
        localized: "Your copy wasn't ready yet, so nothing was pasted on \(mac). Paste again in a moment.",
        comment: "Viewer: a note when ⌘V pasted nothing, as the app didn't hand the copied files over in time"
      )
    case .notCopied:
      String(
        localized: "Echo couldn't keep your copy here, so nothing was pasted on \(mac). Paste again.",
        comment: "Viewer: a note when ⌘V pasted nothing, as Echo couldn't copy the files"
      )
    }
  }
}
