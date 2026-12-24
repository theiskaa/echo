import Foundation

/// The words the banner and the menu bar panel say of the Mac using this one: since when, and in the banner, which has
/// no other place for it, what this Mac can't give it.
enum SharingWords {
  static let needsScreenRecording = String(
    localized: "Echo needs Screen Recording to share this Mac.",
    comment: "Banner: Screen Recording is off for Echo on this Mac, so the Mac connected sees no picture"
  )

  static func needsAccessibility(_ name: String) -> String {
    String(
      localized: "Echo needs \(name) to let it control this Mac.",
      comment: """
        Banner: a Mac allowed to control this one only watches, as Accessibility is off for Echo here; the name is the \
        one System Settings has for it
        """
    )
  }

  static func connected(since time: String) -> String {
    String(
      localized: "Connected · since \(time)",
      comment: "Banner and panel: a Mac connected that sees no picture, and since when"
    )
  }

  static func watchingOnly(since time: String) -> String {
    String(
      localized: "Watching only · since \(time)",
      comment:
        "Banner and panel: a Mac allowed to control that only watches, as Accessibility is off here, and since when"
    )
  }
}
