import EchoWire
import Foundation

/// The viewer's words for files dropped on the picture, and files or a picture pasted there. `name` is the other Mac's
/// name, `file` the first item's.
extension ViewerWords {
  static let takeControlToDrop = String(
    localized: "Take control to drop files there.",
    comment: "Viewer: files dragged over the picture while only watching"
  )
  static let cancelTransfer = String(localized: "Cancel", comment: "Viewer: stops the files going to the other Mac")
  static let waitingForConnection = String(
    localized: "Waiting for the connection…",
    comment: "Viewer: files going either way wait, where they stood, for the dropped connection to come back"
  )
  static let cancelled = String(
    localized: "Cancelled.",
    comment: "Viewer: the person cancelled files going to the other Mac or coming from it"
  )
  static let tooMany = String(
    localized: "That’s more than \(FileOffer.mostItems.formatted()) items. Nothing was sent.",
    comment: "Viewer: too many files dropped at once"
  )

  static func dropHere(_ name: String) -> String {
    String(localized: "Drop to send to \(name)", comment: "Viewer: files dragged over the picture")
  }

  /// What a sentence calls files: one by its name, where it has one, and more by how many they are.
  ///
  /// - Parameters:
  ///   - count: How many there are.
  ///   - name: The first one's name; nil where the app that promised it gives none.
  /// - Returns: The name, or how many.
  package static func items(_ count: Int, named name: String? = nil) -> String {
    guard count == 1 else {
      return String(
        localized: "\(count) items",
        comment: "Files card: several files, in a sentence saying what became of them"
      )
    }
    return name
      ?? String(localized: "1 item", comment: "Files card: a file with no name, in a sentence saying what became of it")
  }

  static func getting(_ file: String) -> String {
    String(localized: "Getting \(file)…", comment: "Viewer: an app is still handing over files dropped from it")
  }

  /// What goes to the other Mac: named on the Mac, and not on iOS, where the bar names it right above the card.
  static func sending(_ file: String, count: Int, to name: String, here: Here = .mac) -> String {
    switch here {
    case .mac:
      count == 1
        ? String(localized: "Sending \(file) to \(name)…", comment: "Viewer: one item going to another Mac")
        : String(localized: "Sending \(count) items to \(name)…", comment: "Viewer: items going to another Mac")
    case .iPad, .iPhone:
      count == 1
        ? String(localized: "Sending \(file)", comment: "Viewer on iOS: one item going to the Mac the bar names")
        : String(localized: "Sending \(count) items", comment: "Viewer on iOS: items going to the Mac the bar names")
    }
  }

  static func moreAfter(_ count: Int, here: Here = .mac) -> String {
    switch here {
    case .mac:
      String(localized: "and \(count) more after it", comment: "Viewer: drops waiting behind the one going")
    case .iPad, .iPhone:
      String(localized: "\(count) more after it", comment: "Viewer on iOS: drops waiting behind the one going")
    }
  }

  static func dropped(_ file: String, count: Int, on name: String) -> String {
    count == 1
      ? String(localized: "\(file) was dropped on \(name).", comment: "Viewer: the item landed where it was let go")
      : String(localized: "\(count) items were dropped on \(name).", comment: "Viewer: the items landed where let go")
  }

  static func saved(_ file: String, count: Int, on name: String) -> String {
    count == 1
      ? String(
        localized: "\(file) is in that folder on \(name).",
        comment: "Viewer: the item was saved in the Finder window or desktop it was let go on"
      )
      : String(
        localized: "\(count) items are in that folder on \(name).",
        comment: "Viewer: the items were saved in the Finder window or desktop they were let go on"
      )
  }

  static func keptThere(_ file: String, count: Int, on name: String) -> String {
    count == 1
      ? String(
        localized: "\(file) is in Downloads/Echo on \(name).",
        comment: "Viewer: the item sent or pasted was saved in the Echo folder in the other Mac's Downloads, as chosen"
      )
      : String(
        localized: "\(count) items are in Downloads/Echo on \(name).",
        comment: "Viewer: the items sent or pasted were saved in the Echo folder in the other Mac's Downloads"
      )
  }

  static let keptShown = String(
    localized: "What Finder shows couldn’t be saved in Downloads/Echo. Move it to keep it: it goes in a week.",
    comment: """
      Viewer: of the items sent to be kept, those shown in Finder on the other Mac couldn’t be saved in Downloads/Echo \
      and are removed from Echo’s folder after a week; any others were saved
      """
  )

  static func updateToKeep(_ name: String) -> String {
    String(
      localized: "To save sent files in Downloads/Echo, update Echo on \(name).",
      comment: """
        Viewer: under where sent or pasted files went; the person chose to save them in Downloads/Echo, but the other \
        Mac’s Echo is older, so they were placed where the person works there
        """
    )
  }

  static func notKept(_ name: String) -> String {
    String(
      localized: "Nothing was sent. To save sent files in Downloads/Echo, update Echo on \(name).",
      comment: """
        Viewer: files sent to be saved in Downloads/Echo never went, as the other Mac’s Echo is older and would have \
        placed them where the person works there instead
        """
    )
  }

  static func shown(on name: String) -> String {
    String(
      localized: "Shown in Finder on \(name)",
      comment: "Viewer: what was under the drop didn't take the items; Finder shows them where they wait"
    )
  }

  static func keepShown(_ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "\(file) couldn’t go there. Move it to keep it: it goes in a week.",
        comment: "Viewer: an item shown in Finder on the other Mac is removed from Echo's folder after a week"
      )
      : String(
        localized: "What Finder shows couldn’t go there. Move it to keep it: it goes in a week.",
        comment: """
          Viewer: of the items let go, those shown in Finder on the other Mac couldn’t go there and are removed from \
          Echo’s folder after a week; any others did
          """
      )
  }

  static func noRoom(_ name: String, for size: String) -> String {
    String(localized: "\(name) has no room for \(size). Nothing was sent.", comment: "Viewer: the other Mac is full")
  }

  static func lockedThere(_ name: String) -> String {
    String(
      localized: "\(name) is locked. Unlock it there, then drop again.",
      comment: "Viewer: files dropped while the other Mac is locked"
    )
  }

  static func cantTakeFiles(_ name: String) -> String {
    String(
      localized: "\(name) can’t take files right now. Nothing was sent.",
      comment: "Viewer: the other Mac couldn't make a place for the files"
    )
  }

  static func displayChanged(_ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "Another display came on screen, so \(file) wasn’t sent. Send it again.",
        comment: "Viewer: files dropped or picked didn't go, as the person switched displays before they went"
      )
      : String(
        localized: "Another display came on screen, so \(count) items weren’t sent. Send them again.",
        comment: "Viewer: several files dropped or picked didn't go, as the person switched displays before they went"
      )
  }

  static func linkDropped(_ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "The connection dropped. \(file) wasn’t sent.",
        comment: "Viewer: the link ended while files were going"
      )
      : String(
        localized: "The connection dropped. \(count) items weren’t sent.",
        comment: "Viewer: the link ended while several files were going"
      )
  }

  static func unanswered(_ name: String, _ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "\(name) didn’t say what became of \(file). It may be there.",
        comment: "Viewer: every file went, but the other Mac never said whether it was placed or pasted"
      )
      : String(
        localized: "\(name) didn’t say what became of \(count) items. They may be there.",
        comment: "Viewer: all of several files went, but the other Mac never said whether they were placed or pasted"
      )
  }

  static func notOpened(_ name: String, _ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "\(name) didn’t answer in time. \(file) wasn’t sent.",
        comment: "Viewer: the other Mac didn't let the files start"
      )
      : String(
        localized: "\(name) didn’t answer in time. \(count) items weren’t sent.",
        comment: "Viewer: the other Mac didn't let several files start"
      )
  }

  static func couldntRead(_ file: String, here: Here = .mac) -> String {
    switch here {
    case .mac:
      String(localized: "This Mac couldn’t read \(file).", comment: "Viewer: a dropped file can’t be read here")
    case .iPad:
      String(localized: "This iPad couldn’t read \(file).", comment: "Viewer on an iPad: a dropped file can’t be read")
    case .iPhone:
      String(
        localized: "This iPhone couldn’t read \(file).",
        comment: "Viewer on an iPhone: a dropped file can't be read"
      )
    }
  }

  static func couldntWrite(_ name: String, _ file: String) -> String {
    String(
      localized: "\(name) couldn’t save \(file).",
      comment: "Viewer: the other Mac couldn't write the one item sent"
    )
  }

  static func couldntWriteAll(_ name: String) -> String {
    String(
      localized: "\(name) couldn’t save all of the files.",
      comment: "Viewer: the other Mac couldn't write some or all of several items sent, and didn't say which"
    )
  }

  static func couldntPaste(_ name: String, _ file: String, count: Int, picture: Bool) -> String {
    if picture {
      return String(
        localized: "\(name) couldn’t paste the picture.",
        comment: "Viewer: a picture pasted on the other Mac couldn't be put on its clipboard"
      )
    }
    return count == 1
      ? String(
        localized: "\(name) couldn’t paste \(file).",
        comment: "Viewer: the one item pasted on the other Mac couldn't be written or put on its clipboard"
      )
      : String(
        localized: "\(name) couldn’t paste the files.",
        comment: "Viewer: items pasted on the other Mac couldn't all be written or put on its clipboard"
      )
  }

  static func notSent(_ file: String, _ name: String) -> String {
    String(
      localized: "\(file) couldn’t be sent to \(name). Nothing was left there.",
      comment: "Viewer: the transfer broke a rule and was thrown away"
    )
  }

  static func missed(_ count: Int) -> String {
    count == 1
      ? String(
        localized: "1 item the app didn’t hand over wasn’t sent.",
        comment: "Viewer: an app that promised a dropped file never handed it over"
      )
      : String(
        localized: "\(count) items the app didn’t hand over weren’t sent.",
        comment: "Viewer: an app that promised dropped files never handed them over"
      )
  }

  static func linksLeftOut(_ count: Int) -> String {
    count == 1
      ? String(
        localized: "1 link that points outside the folder wasn’t sent.",
        comment: "Viewer: a link in a dropped folder pointed outside it"
      )
      : String(
        localized: "\(count) links that point outside the folder weren’t sent.",
        comment: "Viewer: links in a dropped folder pointed outside it"
      )
  }

  package static let pastedPicture = String(
    localized: "Picture.png",
    comment: "Viewer: the name a picture copied here goes by while it is sent to the other Mac"
  )

  static func pastedThere(_ name: String) -> String {
    String(
      localized: "Pasted on \(name).",
      comment: "Viewer: files or a picture pasted reached the other Mac, which pasted them where its focus was"
    )
  }

  static func pictureTooBig(_ name: String) -> String {
    String(
      localized: "That picture is too big to paste on \(name).",
      comment: "Viewer: a copied picture is over what the other Mac takes on its clipboard"
    )
  }
}
