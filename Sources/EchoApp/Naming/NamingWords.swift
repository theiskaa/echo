import Foundation

/// The words that open the editor of a Mac's name and icon from its row, or rename it in place. The editor's own,
/// and Settings' Edit…, are ``MacEditorWords``.
enum NamingWords {
  static let rename = String(localized: "Rename", comment: "A Mac's row, right-click: change its name in place")
  static let editLook = String(
    localized: "Edit Name and Icon…",
    comment: "A Mac's row, right-click, and the pencil on its page: open the name and icon editor"
  )
}
