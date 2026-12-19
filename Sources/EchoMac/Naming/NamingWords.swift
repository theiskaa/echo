import Foundation

/// The word that renames a Mac in place from its row. The editor's own, and those that open it, are
/// ``MacEditorWords``.
enum NamingWords {
  static let rename = String(localized: "Rename", comment: "A Mac's row, right-click: change its name in place")
}
