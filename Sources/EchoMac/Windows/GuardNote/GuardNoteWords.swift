import Foundation

/// The words of the note that Echo's windows can't be used from another device, and of the one in place of a picture
/// that is hidden from it.
enum GuardNoteWords {
  static let title = String(
    localized: "Echo can't be used from another device",
    comment: "Note on the shared Mac: the device using it clicked one of Echo's windows, which it can't use"
  )

  static func detail(_ name: String) -> String {
    String(
      localized: "Use Echo's windows on \(name) itself.",
      comment: "Note on the shared Mac, under its title: where Echo's windows can be used; the name is this Mac's"
    )
  }

  static func hidden(_ name: String) -> String {
    String(
      localized: "Hidden from another device. Use Echo on \(name) itself to show it.",
      comment: "Note on the shared Mac, in place of the picture of another Mac it shows; the name is this Mac's"
    )
  }
}
