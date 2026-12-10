import Foundation

/// The words that open the editor of a Mac's name and icon, or rename it in place. The editor's own are
/// ``MacEditorWords``.
enum NamingWords {
  static let rename = String(localized: "Rename", comment: "A Mac's row, right-click: change its name in place")
  static let editLook = String(
    localized: "Edit Name and Icon…",
    comment: "A Mac's row, right-click, and the pencil on its page: open the name and icon editor"
  )
  static let edit = String(
    localized: "Edit…",
    comment: "Settings › Sharing, this Mac's panel: opens the name and icon editor"
  )
}
