import EchoModel
import EchoWire
import Foundation

/// The keys row as the person arranged it, and the keys at full screen's sides, their own shortcuts and the Mac's
/// commands they show while ⌘ is held, kept as one JSON value whose fields each read on their own; the standard row
/// until the person changes it, and the row's own keys at the sides until they change those. Pure.
package struct KeyRowChoice: Equatable, Sendable {
  /// The version the row is kept at: 1, the row with the trackpad's keys.
  package static let version = 1

  /// The row as the person arranged it, made whole (``mended(_:)``); nil while they never changed it.
  package internal(set) var arrangement: KeyRowArrangement?
  /// Full screen's sides as the person arranged them, made whole; nil while they have the row's keys.
  package internal(set) var sides: KeyRowArrangement?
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

  /// The keys as they stand somewhere: the row's, or full screen's sides', theirs or as the row has them
  /// (``rowAtSides``).
  ///
  /// - Parameter place: Where.
  /// - Returns: The keys.
  package func row(at place: KeysPlace) -> KeyRowArrangement {
    switch place {
    case .row: row
    case .sides: sides ?? rowAtSides
    }
  }

  /// The row's keys at full screen's sides: Actions with the tools, and the left card's other keys over the middle's at
  /// the keys' side. The favorites More swaps in are the row's in both places, so none are listed here.
  var rowAtSides: KeyRowArrangement {
    let row = row
    let actions = row.left.filter { $0 == .palette }
    let placed = row.left + row.middle
    let keys = placed.filter { !actions.contains($0) }
    return mended(KeyRowArrangement(left: actions, middle: keys, more: [], arrows: row.arrows))
  }

  /// The keys at full screen's sides made whole (``mended(_:)``), Actions first with the tools, where it stands however
  /// the others are arranged.
  ///
  /// - Parameter sides: The keys.
  /// - Returns: The keys, whole.
  func mendedAtSides(_ sides: KeyRowArrangement) -> KeyRowArrangement {
    var sides = mended(sides)
    if let actions = sides.left.firstIndex(of: .palette) {
      sides.left.insert(sides.left.remove(at: actions), at: .zero)
    }
    return sides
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
    arrangement = Self.row(kept, else: KeyRowCatalog.standard)
      .map(mended)
    sides = (kept[Field.sides] as? [String: Any])
      .flatMap { Self.row($0, else: rowAtSides) }
      .map(mendedAtSides)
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
      kept.merge(Self.kept(arrangement)) { $1 }
    }
    kept[Field.sides] = sides.map(Self.kept)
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
    static let sides = "sides"
    static let shortcuts = "shortcuts"
    static let commands = "commands"
    static let id = "id"
    static let name = "name"
    static let modifiers = "modifiers"
    static let key = "key"
    static let named = "named"
  }

  // Keys as they were kept, each list that doesn't read as `standard` has it; nil where nothing of them reads.
  private static func row(_ kept: [String: Any], else standard: KeyRowArrangement) -> KeyRowArrangement? {
    // A list with no names in it is another shape, which reads as no list.
    let keys = { (field: String) -> [KeyRowKey]? in
      let listed = kept[field] as? [Any]
      let names = listed?.compactMap { $0 as? String }
      return names?.isEmpty == true && listed?.isEmpty == false ? nil : names?.compactMap(KeyRowCatalog.key(named:))
    }
    let (left, middle, more) = (keys(Field.left), keys(Field.middle), keys(Field.more))
    let arrows = kept[Field.arrows] as? Bool
    guard left != nil || middle != nil || more != nil || arrows != nil else {
      return nil
    }
    return KeyRowArrangement(
      left: left ?? standard.left,
      middle: middle ?? standard.middle,
      more: more ?? standard.more,
      arrows: arrows ?? standard.arrows
    )
  }

  private static func kept(_ row: KeyRowArrangement) -> [String: Any] {
    [
      Field.left: row.left.compactMap(KeyRowCatalog.name),
      Field.middle: row.middle.compactMap(KeyRowCatalog.name),
      Field.more: row.more.compactMap(KeyRowCatalog.name),
      Field.arrows: row.arrows,
    ]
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
