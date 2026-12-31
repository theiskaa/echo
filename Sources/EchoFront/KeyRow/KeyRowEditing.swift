import EchoModel

/// What each change in Customize Keys does to the person's keys, on the row or at full screen's sides. Pure.
package enum KeyRowEditing {
  /// The choice after a change.
  ///
  /// - Parameters:
  ///   - event: What the person did.
  ///   - choice: The choice now.
  ///   - place: Where the keys stand.
  /// - Returns: The choice after it.
  package static func apply(
    _ event: KeyRowEditorEvent,
    to choice: KeyRowChoice,
    at place: KeysPlace = .row
  ) -> KeyRowChoice {
    var row = choice.row(at: place)
    switch event {
    case .move(let key, let part, let before):
      guard KeyRowCatalog.isPlaceable(key), key != before,
        row.part(of: key) == part || canTake(part, key, in: row)
      else {
        return choice
      }
      remove(key, from: &row)
      let next = before.flatMap { row[part].firstIndex(of: $0) }
      row[part].insert(key, at: next ?? row[part].endIndex)
    case .step(let key, let by):
      guard let step = step(key, by: by, in: row, at: place) else {
        return choice
      }
      row[step.part].swapAt(step.from, step.to)
    case .remove(let key):
      guard canRemove(key, in: row) else {
        return choice
      }
      remove(key, from: &row)
    case .arrows(let isOn):
      row.arrows = isOn
    case .reset:
      var choice = choice
      switch place {
      case .row: (choice.arrangement, choice.commands) = (nil, nil)
      case .sides: choice.sides = nil
      }
      return choice
    case .command(let command, let isOn):
      var shown = Set(choice.panelCommands)
      if isOn {
        shown.insert(command)
      } else {
        shown.remove(command)
      }
      let commands = KeyRowCommands.catalog.filter(shown.contains)
      var choice = choice
      choice.commands = commands == KeyRowCommands.standard ? nil : commands
      return choice
    case .newShortcut, .editShortcut:
      return choice
    }
    return arranged(row, in: choice, at: place)
  }

  /// Where a step takes a key in its part.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - by: How many places down its part; up it where negative.
  ///   - row: The row now.
  ///   - place: Where the keys stand.
  /// - Returns: Its part, and its place there before and after; nil past either end, past Actions with full screen's
  ///   tools, which stands first there, and for a key in no part.
  package static func step(
    _ key: KeyRowKey,
    by: Int,
    in row: KeyRowArrangement,
    at place: KeysPlace = .row
  ) -> (part: KeyRowPart, from: Int, to: Int)? {
    guard let part = row.part(of: key), let from = row[part].firstIndex(of: key),
      row[part].indices.contains(from + by)
    else {
      return nil
    }
    let isPinned = place == .sides && part == .left && by != .zero
    guard !isPinned || key != .palette && row[part][from + by] != .palette else {
      return nil
    }
    return (part, from, from + by)
  }

  /// Whether a part takes a key from elsewhere: the left card always takes Actions, and two more at most.
  ///
  /// - Parameters:
  ///   - part: The part.
  ///   - key: The key; nil for any but Actions.
  ///   - row: The row now.
  /// - Returns: Whether it does.
  package static func canTake(_ part: KeyRowPart, _ key: KeyRowKey? = nil, in row: KeyRowArrangement) -> Bool {
    part != .left || key == .palette || row.left.count { $0 != .palette } < KeyRowCatalog.leftMost
  }

  /// Whether a key can be taken off its part: any but Actions on the left, which is always on the row; taken off
  /// another part, it goes back there.
  ///
  /// - Returns: Whether it can; false for a key in no part.
  package static func canRemove(_ key: KeyRowKey, in row: KeyRowArrangement) -> Bool {
    row.part(of: key)
      .map { key != .palette || $0 != .left } ?? false
  }

  /// The choice with a shortcut kept: a new one goes to the end of the middle, or of full screen's keys, an edited one
  /// stays where it stands.
  ///
  /// - Parameters:
  ///   - shortcut: The shortcut.
  ///   - choice: The choice now.
  ///   - place: Where the keys a new one joins stand.
  /// - Returns: The choice after it.
  package static func save(
    _ shortcut: RowShortcut,
    in choice: KeyRowChoice,
    at place: KeysPlace = .row
  ) -> KeyRowChoice {
    var choice = choice
    if let index = choice.shortcuts.firstIndex(where: { $0.id == shortcut.id }) {
      choice.shortcuts[index] = shortcut
      return choice
    }
    choice.shortcuts.append(shortcut)
    var row = choice.row(at: place)
    row.middle.append(.shortcut(shortcut.id))
    return arranged(row, in: choice, at: place)
  }

  /// The choice with a shortcut deleted, off the row and full screen's sides too.
  ///
  /// - Parameters:
  ///   - id: The shortcut's id.
  ///   - choice: The choice now.
  /// - Returns: The choice after it.
  package static func delete(_ id: String, in choice: KeyRowChoice) -> KeyRowChoice {
    var choice = choice
    choice.shortcuts.removeAll { $0.id == id }
    return KeysPlace.allCases.reduce(choice) { choice, place in
      var row = choice.row(at: place)
      remove(.shortcut(id), from: &row)
      return arranged(row, in: choice, at: place)
    }
  }

  // The choice with these keys there, or with none of the person's own where they are the ones there anyway.
  private static func arranged(
    _ row: KeyRowArrangement,
    in choice: KeyRowChoice,
    at place: KeysPlace
  ) -> KeyRowChoice {
    var choice = choice
    switch place {
    case .row:
      let mended = choice.mended(row)
      choice.arrangement = mended == KeyRowCatalog.standard ? nil : mended
    case .sides:
      let mended = choice.mendedAtSides(row)
      choice.sides = mended == choice.rowAtSides ? nil : mended
    }
    return choice
  }

  private static func remove(_ key: KeyRowKey, from row: inout KeyRowArrangement) {
    for part in KeyRowPart.allCases {
      row[part].removeAll { $0 == key }
    }
  }
}
