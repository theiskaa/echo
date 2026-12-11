import EchoUI
import EchoWire
import Foundation

/// The keys row as the person arranged it and their own shortcuts, kept as one JSON value. Until the person changes
/// the row, its fields aren't kept and it is the standard row, which a later version may change for everyone who never
/// changed theirs. Keys are kept by name, never by place or code. Each field reads on its own, so one a newer Echo
/// wrote in another shape costs only that field; a name this Echo doesn't know is dropped, a key or a shortcut kept
/// twice is kept where it first stands, a key in no part it can stand in is dropped, a third key on the left leads the
/// middle, a shortcut's key whose shortcut is gone is dropped, and Pointing, the only way by touch to switch how
/// fingers point, comes back at the middle's end. A row kept by an older version gains the keys later versions added
/// to the standard row, at More's end. Pure.
nonisolated struct KeyRowChoice: Equatable, Sendable {
  /// The version the row is kept at: 1, the row with the trackpad's keys.
  static let version = 1
  /// The keys each later version added to the standard row, by the version that added them; none yet.
  static let added: [(version: Int, keys: [KeyRowKey])] = []

  /// The row as the person arranged it; nil while they never changed it.
  var arrangement: KeyRowArrangement?
  /// The person's own shortcuts, in the order they made them.
  var shortcuts: [RowShortcut] = []

  /// The row as it stands: theirs, or the standard one.
  var row: KeyRowArrangement {
    arrangement ?? KeyRowCatalog.standard
  }

  /// A shortcut by its id.
  ///
  /// - Returns: The shortcut; nil for none kept by it.
  func shortcut(_ id: String) -> RowShortcut? {
    shortcuts.first { $0.id == id }
  }

  /// The choice as kept, or the standard row with no shortcut where nothing is kept or it doesn't read.
  ///
  /// - Parameters:
  ///   - data: The kept value.
  ///   - added: The keys each later version added to the standard row.
  init(data: Data?, added: [(version: Int, keys: [KeyRowKey])] = Self.added) {
    guard let data, let kept = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      return
    }
    var ids: Set<String> = []
    shortcuts = (kept[Field.shortcuts] as? [[String: Any]] ?? [])
      .compactMap(Self.shortcut)
      .filter { ids.insert($0.id).inserted }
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
    var row = KeyRowArrangement(
      left: left.map(keys) ?? standard.left,
      middle: middle.map(keys) ?? standard.middle,
      more: more.map(keys) ?? standard.more,
      arrows: arrows ?? standard.arrows
    )
    let version = kept[Field.version] as? Int ?? .zero
    for later in added where later.version > version {
      row.more += later.keys
    }
    arrangement = mended(row)
  }

  /// Creates a choice.
  ///
  /// - Parameters:
  ///   - arrangement: The row as the person arranged it; nil for the standard row.
  ///   - shortcuts: Their own shortcuts.
  init(arrangement: KeyRowArrangement? = nil, shortcuts: [RowShortcut] = []) {
    self.arrangement = arrangement
    self.shortcuts = shortcuts
  }

  /// The value kept: the version, the row's fields where the person changed it, and the shortcuts where there are any.
  var data: Data? {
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
    return try? JSONSerialization.data(withJSONObject: kept, options: .sortedKeys)
  }

  /// The row made whole: keys that can't stand where they are dropped, each key once, two at most on the left, the
  /// person's shortcuts only while kept, and Pointing on the row.
  ///
  /// - Returns: The row.
  func mended(_ row: KeyRowArrangement) -> KeyRowArrangement {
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
    if mended.left.count > KeyRowCatalog.leftMost {
      mended.middle.insert(contentsOf: mended.left.dropFirst(KeyRowCatalog.leftMost), at: .zero)
      mended.left = Array(mended.left.prefix(KeyRowCatalog.leftMost))
    }
    if !seen.contains(.mode) {
      mended.middle.append(.mode)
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
    static let id = "id"
    static let name = "name"
    static let modifiers = "modifiers"
    static let key = "key"
    static let named = "named"
  }

  // The modifiers by the names they are kept by.
  private static let modifierNames: [(name: String, modifier: Modifiers)] = [
    ("control", .control), ("option", .option), ("shift", .shift), ("command", .command),
  ]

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
    let modifiers = modifierNames.filter { names.contains($0.name) }
      .reduce(into: Modifiers()) { $0.insert($1.modifier) }
    let shortcut = RowShortcut(id: id, name: kept[Field.name] as? String ?? "", modifiers: modifiers, key: named)
    return RowShortcutRules.isValid(shortcut) ? shortcut : nil
  }

  private static func kept(_ shortcut: RowShortcut) -> [String: Any] {
    [
      Field.id: shortcut.id,
      Field.name: shortcut.name,
      Field.modifiers: modifierNames.filter { shortcut.modifiers.contains($0.modifier) }
        .map(\.name),
      Field.key: [Field.named: KeyRowCatalog.name(shortcut.key) ?? ""],
    ]
  }
}
