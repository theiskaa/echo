extension KeyRowEditorState {
  /// A key being dragged, and whether it is over the row's keys.
  public struct Drag: Equatable, Sendable {
    /// The key.
    public let key: KeyRowKey
    /// The title of the group under Add it was lifted from; nil for a key of the row.
    public let group: String?
    /// Whether the finger is off the row's keys, where letting go takes the key off the row.
    public let isOut: Bool
    /// Whether it was let go there.
    public var isLetGo = false

    /// The key while it is one from Add, whose place there it left.
    public var fromAdd: KeyRowKey? {
      group == nil ? nil : key
    }

    /// Whether it is a key of the row off the row's keys, which leaves the row if it is let go.
    public var isLeaving: Bool {
      group == nil && isOut
    }

    /// Creates a drag.
    public init(key: KeyRowKey, group: String?, isOut: Bool) {
      self.key = key
      self.group = group
      self.isOut = isOut
    }
  }

  /// What a dragged key can be over: another key, or the empty place at a part's end.
  public enum Slot: Equatable, Sendable, Identifiable {
    /// A key.
    case key(Row)
    /// A key let go off the row that never leaves it. iOS keeps the key it dragged out of sight until it has settled,
    /// 0.8 s later, so until then its place shows it by this other name.
    case kept(Row)
    /// The empty place of a part.
    case empty(KeyRowPart)

    /// Which of them it is.
    public enum ID: Hashable, Sendable {
      /// A key.
      case key(KeyRowKey)
      /// A key let go off the row that never leaves it.
      case kept(KeyRowKey)
      /// The empty place of a part.
      case empty(KeyRowPart)
    }

    /// Its identity: its key, or its part.
    public var id: ID {
      switch self {
      case .key(let row): row.id
      case .kept(let row): .kept(row.key)
      case .empty(let part): .empty(part)
      }
    }
  }

  /// What a dragged key stands on, as the system's own reordering knows the page.
  public enum Shelf: Hashable, Sendable {
    /// A part.
    case part(KeyRowPart)
    /// A part while the finger is off the row's keys. The system keeps the last place it opened until the key is over
    /// another, and closes it once its shelf goes by another name.
    case closed(KeyRowPart)
    /// Under Add, the group with this title.
    case group(String)
  }

  /// A key being dragged, by the group it stands in.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - isOut: Whether the finger is off the row's keys.
  /// - Returns: The drag.
  public func lifted(_ key: KeyRowKey, isOut: Bool) -> Drag {
    let group = groups.first { group in
      group.rows.contains { $0.key == key }
    }
    return Drag(key: key, group: group?.title, isOut: isOut)
  }

  /// The shelf a part is while a key is dragged, or none.
  ///
  /// - Parameters:
  ///   - part: The part.
  ///   - drag: The key being dragged; nil while none is.
  /// - Returns: The shelf.
  public func shelf(_ part: KeyRowPart, during drag: Drag?) -> Shelf {
    drag?.isOut == true ? .closed(part) : .part(part)
  }

  /// Whether a part's keys make room for the key dragged: one of its own, or one it takes. While none is dragged they
  /// do, so each can be lifted.
  ///
  /// - Parameters:
  ///   - part: The part.
  ///   - drag: The key being dragged; nil while none is.
  /// - Returns: Whether they do.
  public func makesRoom(_ part: Part, for drag: Drag?) -> Bool {
    guard let drag else {
      return true
    }
    let dragged = (parts.flatMap(\.rows) + groups.flatMap(\.rows))
      .first { $0.key == drag.key }
    return part.rows.contains { $0.key == drag.key }
      || dragged?.places.contains { $0.part == part.part && $0.isEnabled } == true
  }

  /// Whether a part's keys shake while the finger holds the key dragged: the ones that make room for it.
  ///
  /// - Parameters:
  ///   - part: The part.
  ///   - drag: The key being dragged; nil while none is.
  /// - Returns: Whether they do.
  public func shakes(_ part: Part, during drag: Drag?) -> Bool {
    drag != nil && makesRoom(part, for: drag)
  }

  /// Whether a group's keys under Add make room for the key dragged: only the ones it was lifted from. A key let go off
  /// the row goes to its own group wherever that is, so no other opens a place for it.
  ///
  /// - Parameters:
  ///   - group: The group.
  ///   - drag: The key being dragged; nil while none is.
  /// - Returns: Whether they do.
  public func makesRoom(_ group: Group, for drag: Drag?) -> Bool {
    drag == nil || drag?.group == group.title
  }
}

extension KeyRowEditorState.Part {
  /// Its keys, and the empty place after them while it takes another.
  ///
  /// - Parameter drag: The key being dragged; nil while none is.
  /// - Returns: The slots.
  public func slots(during drag: KeyRowEditorState.Drag?) -> [KeyRowEditorState.Slot] {
    let kept = drag?.isLetGo == true ? drag?.key : nil
    return rows.map { $0.key == kept && !$0.removable ? .kept($0) : .key($0) } + (takesMore ? [.empty(part)] : [])
  }
}

extension KeyRowEditorState.Drag {
  /// What a key let go does: over the row's keys it stands in the part that made room for it, and off them it leaves
  /// the row.
  ///
  /// - Parameters:
  ///   - key: The key: the one lifted, or one another finger tapped meanwhile, which the system carries along.
  ///   - shelf: Where a place last opened for it.
  ///   - next: What it stands before there; nil for the end.
  /// - Returns: What to do.
  public func letGo(
    _ key: KeyRowKey,
    on shelf: KeyRowEditorState.Shelf,
    before next: KeyRowEditorState.Slot.ID?
  ) -> KeyRowEditorEvent {
    guard case .part(let part) = shelf, !isOut else {
      return .remove(key)
    }
    let before: KeyRowKey? = if case .key(let next) = next { next } else { nil }
    return .move(key, to: part, before: before)
  }
}
