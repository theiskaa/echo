import EchoLink
import Foundation

/// The words for a paste that sent nothing, as what was copied here couldn't go: why, saying the device whose copy it
/// is. `mac` is the other Mac's name.
extension ViewerWords {
  /// Why a paste sent nothing: on a Mac in the note over the picture, in the other Mac's name; on an iPhone or iPad in
  /// the keys row's tip, or the note where the row isn't seen.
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

  // On an iPhone or iPad, where the tip or the note names the device: "this iPad".
  private static func pasteMissed(_ miss: PasteMiss, holding device: String) -> String {
    switch miss {
    case .nothing:
      return String(
        localized: "Nothing copied on \(device) to paste.",
        comment: "Keys row: the tip when Paste sent nothing, as no text is copied; the device is named as \"this iPad\""
      )
    case .notText:
      return String(
        localized: "Echo can't send this kind of copy from \(device).",
        comment: """
          Keys row: the tip when Paste sent nothing, as the copy is no text, files or picture; the device is named as \
          "this iPad"
          """
      )
    case .marked:
      return String(
        localized: "Its app marked the copy on \(device) private, so Echo doesn't send it.",
        comment: """
          Keys row: the tip when Paste sent nothing, as the copy is a password or marked private; the device is named \
          as "this iPad"
          """
      )
    case .several:
      return String(
        localized: "The copy on \(device) holds several things. Copy one at a time.",
        comment: """
          Keys row: the tip when Paste sent nothing, as several items are copied at once; the device is named as \
          "this iPad"
          """
      )
    case .unreadable:
      return String(
        localized: "Echo couldn't read your copy. Allow Paste from Other Apps in Settings › Echo.",
        comment: "Keys row: the tip when Paste sent nothing, as reading the copy wasn't allowed"
      )
    case .tooLong:
      return String(
        localized: "The copy on \(device) is too long to send. Copy a smaller part.",
        comment: """
          Keys row: the tip when Paste sent nothing, as the copied text is over the limit; the device is named as \
          "this iPad"
          """
      )
    case .changed:
      return String(
        localized: "The copy on \(device) changed while Echo read it. Paste again.",
        comment: """
          Keys row: the tip when Paste sent nothing, as something new was copied during the read; the device is named \
          as "this iPad"
          """
      )
    case .notReady:
      return String(
        localized: "Your copy wasn't ready on \(device) yet, so nothing was pasted. Paste again in a moment.",
        comment: """
          Keys row: the tip when Paste sent nothing, as its app didn't hand the files over in time; the device is named \
          as "this iPad"
          """
      )
    case .notCopied:
      return String(
        localized: "Echo couldn't keep your copy on \(device), so nothing was pasted. Paste again.",
        comment: """
          Keys row: the tip when Paste sent nothing, as Echo couldn't copy the files there; the device is named as \
          "this iPad"
          """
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
