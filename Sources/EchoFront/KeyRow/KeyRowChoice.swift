import EchoModel
import EchoWire
import Foundation

/// The keys row as the person arranged it, their own shortcuts and the Mac's commands they show while ⌘ is held, kept
/// as one JSON value whose fields each read on their own; the standard row until the person changes it. Pure.
package struct KeyRowChoice: Equatable, Sendable {
  /// The version the row is kept at: 1, the row with the trackpad's keys.
  package static let version = 1

  /// The row as the person arranged it, made whole (``mended(_:)``); nil while they never changed it.
  package internal(set) var arrangement: KeyRowArrangement?
  /// The person's own shortcuts, in the order they made them.
  package var shortcuts: [RowShortcut] = []
  /// The Mac's commands the panel shows while ⌘ is held, as the person chose them; nil while they never changed them.
  package var commands: [MacCommand]?

  /// The Mac's commands the panel shows: theirs, or the standard ones.
  package var panelCommands: [MacCommand] {
    commands ?? KeyRowCommands.standard
  }

  /// The row as it stands: theirs, or the standard one.
  package var row: KeyRowArrangement {
    arrangement ?? KeyRowCatalog.standard
  }

  /// A shortcut by its id.
  ///
  /// - Returns: The shortcut; nil for none kept by it.
  package func shortcut(_ id: String) -> RowShortcut? {
    shortcuts.first { $0.id == id }
  }

  /// The choice as kept, or the standard row with no shortcut where nothing is kept or it doesn't read.
  ///
  /// - Parameter data: The kept value.
  package init(data: Data?) {
    guard let data, let kept = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      return
    }
    var ids: Set<String> = []
    shortcuts = (kept[Field.shortcuts] as? [[String: Any]] ?? [])
      .compactMap(Self.shortcut)
      .filter { ids.insert($0.id).inserted }
    // Commands this Echo doesn't know are dropped; the rest show in the panel's own order.
    commands = (kept[Field.commands] as? [Any])
      .map { listed in
        let names = Set(listed.compactMap { $0 as? String })
        return KeyRowCommands.catalog.filter { names.contains($0.rawValue) }
      }
    // A list with no names in it is another shape, which reads as no list.
    let names = { (field: String) -> [String]? in
      let listed = kept[field] as? [Any]
      let names = listed?.compactMap { $0 as? String }
      return names?.isEmpty == true && listed?.isEmpty == false ? nil : names
    }
    let left = names(Field.left)
    let middle = names(Field.middle)
    let more = names(Field.more)
    let arrows = kept[Field.arrows] as? Bool
    guard left != nil || middle != nil || more != nil || arrows != nil else {
      return
    }
    let standard = KeyRowCatalog.standard
    let row = KeyRowArrangement(
      left: left.map(keys) ?? standard.left,
      middle: middle.map(keys) ?? standard.middle,
      more: more.map(keys) ?? standard.more,
      arrows: arrows ?? standard.arrows
    )
    arrangement = mended(row)
  }

  /// Creates a choice.
  ///
  /// - Parameters:
  ///   - arrangement: The row as the person arranged it, made whole (``mended(_:)``); nil for the standard row.
  ///   - shortcuts: Their own shortcuts.
  ///   - commands: The Mac's commands the panel shows; nil for the standard ones.
  package init(arrangement: KeyRowArrangement? = nil, shortcuts: [RowShortcut] = [], commands: [MacCommand]? = nil) {
    self.shortcuts = shortcuts
    self.commands = commands
    self.arrangement = arrangement.map(mended)
  }

  /// The value kept: the version, the row's fields where the person changed it, and the shortcuts where there are any.
  package var data: Data? {
    var kept: [String: Any] = [Field.version: Self.version]
    if let arrangement {
      kept[Field.left] = arrangement.left.compactMap(KeyRowCatalog.name)
      kept[Field.middle] = arrangement.middle.compactMap(KeyRowCatalog.name)
      kept[Field.more] = arrangement.more.compactMap(KeyRowCatalog.name)
      kept[Field.arrows] = arrangement.arrows
    }
    if !shortcuts.isEmpty {
      kept[Field.shortcuts] = shortcuts.map(Self.kept)
    }
    if let commands {
      kept[Field.commands] = commands.map(\.rawValue)
    }
    return try? JSONSerialization.data(withJSONObject: kept, options: .sortedKeys)
  }

  /// The row made whole: keys that can't stand where they are dropped, each key once, the person's shortcuts only while
  /// kept, and keys this Echo no longer places dropped; Actions always on it, first on the left where no part holds it,
  /// so the way to the command palette is under the thumb on every device; and two more at most on the left.
  ///
  /// - Returns: The row.
  package func mended(_ row: KeyRowArrangement) -> KeyRowArrangement {
    var seen: Set<KeyRowKey> = []
    let ids = Set(shortcuts.map(\.id))
    let keep = { (key: KeyRowKey) -> Bool in
      if case .shortcut(let id) = key, !ids.contains(id) {
        return false
      }
      return KeyRowCatalog.isPlaceable(key) && seen.insert(key).inserted
    }
    var mended = row
    mended.left = row.left.filter(keep)
    mended.middle = row.middle.filter(keep)
    mended.more = row.more.filter(keep)
    let past = mended.left.filter { $0 != .palette }
      .dropFirst(KeyRowCatalog.leftMost)
    mended.left.removeAll(where: past.contains)
    mended.middle.insert(contentsOf: past, at: .zero)
    if !mended.placed.contains(.palette) {
      mended.left.insert(.palette, at: .zero)
    }
    return mended
  }

  private enum Field {
    static let version = "version"
    static let left = "left"
    static let middle = "middle"
    static let more = "more"
    static let arrows = "arrows"
    static let shortcuts = "shortcuts"
    static let commands = "commands"
    static let id = "id"
    static let name = "name"
    static let modifiers = "modifiers"
    static let key = "key"
    static let named = "named"
  }

  private func keys(_ names: [String]) -> [KeyRowKey] {
    names.compactMap(KeyRowCatalog.key(named:))
  }

  // A kept shortcut, or nil for one that doesn't read or whose key a shortcut can't hold.
  private static func shortcut(_ kept: [String: Any]) -> RowShortcut? {
    guard let id = kept[Field.id] as? String, !id.isEmpty,
      let key = (kept[Field.key] as? [String: Any])?[Field.named] as? String,
      let named = KeyRowCatalog.key(named: key)
    else {
      return nil
    }
    let listed = (kept[Field.modifiers] as? [Any])?
      .compactMap { $0 as? String }
    let names = Set(listed ?? [])
    let modifiers = RowShortcutRules.modifiers.filter { names.contains(KeyRowCatalog.name($0.key) ?? "") }
      .reduce(into: Modifiers()) { $0.insert($1.modifier) }
    let shortcut = RowShortcut(id: id, name: kept[Field.name] as? String ?? "", modifiers: modifiers, key: named)
    return RowShortcutRules.isValid(shortcut) ? shortcut : nil
  }

  private static func kept(_ shortcut: RowShortcut) -> [String: Any] {
    [
      Field.id: shortcut.id,
      Field.name: shortcut.name,
      Field.modifiers: RowShortcutRules.modifiers.filter { shortcut.modifiers.contains($0.modifier) }
        .compactMap { KeyRowCatalog.name($0.key) },
      Field.key: [Field.named: KeyRowCatalog.name(shortcut.key) ?? ""],
    ]
  }
}
