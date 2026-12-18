import CoreGraphics
import Foundation

/// One of the panel's last rows, as a menu's item: the row the keyboard and the pointer light, its words, its shortcut
/// as written and its key, and what choosing it sends, by a click or by Return.
public struct PanelMenuEntry: Equatable, Sendable, Identifiable {
  /// The row it lights.
  public let row: PanelRow
  /// Its words.
  public let title: String
  /// Its shortcut, as written; empty for none.
  public let keys: String
  /// Its key, with ⌘; nil for none.
  public let shortcut: Character?
  /// What choosing it sends.
  public let event: PanelEvent

  /// The row it lights, which is the panel's only one of its kind.
  public var id: PanelRow {
    row
  }

  /// Creates the entry.
  ///
  /// - Parameters:
  ///   - row: The row it lights.
  ///   - title: Its words.
  ///   - keys: Its shortcut, as written; none unless given.
  ///   - shortcut: Its key, with ⌘; none unless given.
  ///   - event: What choosing it sends.
  public init(row: PanelRow, title: String, keys: String = "", shortcut: Character? = nil, event: PanelEvent) {
    self.row = row
    self.title = title
    self.keys = keys
    self.shortcut = shortcut
    self.event = event
  }
}
