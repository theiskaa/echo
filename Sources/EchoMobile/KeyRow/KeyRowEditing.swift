import EchoUI
import Foundation

/// What each change in Customize Keys does to the person's row: a key moved to another part or added goes to its end,
/// the left card taking two at most; keys dragged or stepped move within their part; a key removed goes back to Add
/// Keys, but Pointing, which stays; and Reset puts the standard row back, the person's shortcuts kept. A change that
/// leaves the row as it was changes nothing, so a row never changed stays the standard one. Pure.
nonisolated enum KeyRowEditing {
  /// The choice after a change.
  ///
  /// - Parameters:
  ///   - event: What the person did.
  ///   - choice: The choice now.
  /// - Returns: The choice after it.
  static func apply(_ event: KeyRowEditorEvent, to choice: KeyRowChoice) -> KeyRowChoice {
    var row = choice.row
    switch event {
    case .place(let key, let part):
      guard KeyRowCatalog.isPlaceable(key), row.part(of: key) != part, canTake(part, in: row) else {
        return choice
      }
      remove(key, from: &row)
      row[part].append(key)
    case .reorder(let part, let from, let to):
      row[part].move(fromOffsets: from, toOffset: to)
    case .step(let key, let by):
      guard let part = row.part(of: key), let index = row[part].firstIndex(of: key) else {
        return choice
      }
      let place = index + by
      guard row[part].indices.contains(place) else {
        return choice
      }
      row[part].swapAt(index, place)
    case .remove(let key):
      guard KeyRowCatalog.isRemovable(key) else {
        return choice
      }
      remove(key, from: &row)
    case .arrows(let isOn):
      row.arrows = isOn
    case .reset:
      return KeyRowChoice(shortcuts: choice.shortcuts)
    case .newShortcut, .editShortcut:
      return choice
    }
    return arranged(row, in: choice)
  }

  /// Whether a part takes one more key: the left card takes two at most.
  ///
  /// - Returns: Whether it does.
  static func canTake(_ part: KeyRowPart, in row: KeyRowArrangement) -> Bool {
    part != .left || row.left.count < KeyRowCatalog.leftMost
  }

  /// The choice with a shortcut kept: a new one goes to the middle's end, an edited one stays where it stands.
  ///
  /// - Parameters:
  ///   - shortcut: The shortcut.
  ///   - choice: The choice now.
  /// - Returns: The choice after it.
  static func save(_ shortcut: RowShortcut, in choice: KeyRowChoice) -> KeyRowChoice {
    var choice = choice
    if let index = choice.shortcuts.firstIndex(where: { $0.id == shortcut.id }) {
      choice.shortcuts[index] = shortcut
      return choice
    }
    choice.shortcuts.append(shortcut)
    var row = choice.row
    row.middle.append(.shortcut(shortcut.id))
    return arranged(row, in: choice)
  }

  /// The choice with a shortcut deleted, off the row too.
  ///
  /// - Parameters:
  ///   - id: The shortcut's id.
  ///   - choice: The choice now.
  /// - Returns: The choice after it.
  static func delete(_ id: String, in choice: KeyRowChoice) -> KeyRowChoice {
    var choice = choice
    choice.shortcuts.removeAll { $0.id == id }
    var row = choice.row
    remove(.shortcut(id), from: &row)
    return arranged(row, in: choice)
  }

  // The choice with this row, or the standard one where the row is the standard one.
  private static func arranged(_ row: KeyRowArrangement, in choice: KeyRowChoice) -> KeyRowChoice {
    var choice = choice
    let mended = choice.mended(row)
    choice.arrangement = mended == KeyRowCatalog.standard ? nil : mended
    return choice
  }

  private static func remove(_ key: KeyRowKey, from row: inout KeyRowArrangement) {
    for part in KeyRowPart.allCases {
      row[part].removeAll { $0 == key }
    }
  }
}
