/// A visit's picture in full screen on iOS, where the Mac fills the glass and only a handle at each side stands on it:
/// what a finger slid in from either side brings, whether it stands there now, and the way out.
public struct FullScreenSidesState: Equatable, Sendable {
  /// What a side brings.
  public enum Content: Equatable, Sendable {
    /// Actions, the microphone, More, the arrows and the on-screen keyboard's key.
    case tools
    /// The person's keys, under the button of the Mac's windows where the Mac names them.
    case keys
    /// Actions and Take Control, while the person watches a Mac they may control.
    case ways
    /// Nothing but the way out.
    case exit
  }

  /// One side.
  public struct Side: Equatable, Sendable {
    /// What it brings.
    public var content: Content
    /// Whether that stands there now.
    public var isOut: Bool
    /// Whether the round button that leaves full screen stands over it.
    public var exits: Bool

    /// Creates the side.
    ///
    /// - Parameters:
    ///   - content: What it brings.
    ///   - isOut: Whether that stands there now.
    ///   - exits: Whether the button that leaves full screen stands over it.
    public init(_ content: Content, isOut: Bool = false, exits: Bool = false) {
      self.content = content
      self.isOut = isOut
      self.exits = exits
    }
  }

  /// What is said in the picture's middle, and what its button and its ✕ do.
  public struct Note: Equatable, Sendable {
    /// The words.
    public var card: NoteCardState
    /// What its button does.
    public var act: MobileEvent
    /// What its ✕ does.
    public var close: MobileEvent

    /// Creates the note.
    ///
    /// - Parameters:
    ///   - card: The words.
    ///   - act: What its button does.
    ///   - close: What its ✕ does.
    public init(_ card: NoteCardState, act: MobileEvent, close: MobileEvent) {
      self.card = card
      self.act = act
      self.close = close
    }
  }

  /// "Exit Full Screen", the round button's name.
  public var exit: String
  /// The leading side; nil where a finger there is the Mac's.
  public var leading: Side?
  /// The trailing side; nil where a finger there is the Mac's.
  public var trailing: Side?
  /// The name of what the handle at each side brings; none for a side without one.
  public var handles: [StageStand.Side: String]
  /// How it works, the first time, or a tip about the keys while they don't stand beside it; nil for nothing.
  public var note: Note?
  /// Whether the sides go away by themselves once nothing on them is used for a while.
  public var rests: Bool

  /// Creates the state.
  ///
  /// - Parameters:
  ///   - exit: The round button's name.
  ///   - leading: The leading side; nil where a finger there is the Mac's.
  ///   - trailing: The trailing side; nil where a finger there is the Mac's.
  ///   - handles: The name of what the handle at each side brings; none for a side without one.
  ///   - note: What is said in the picture's middle; nil for nothing.
  ///   - rests: Whether the sides go away by themselves.
  public init(
    exit: String,
    leading: Side? = nil,
    trailing: Side? = nil,
    handles: [StageStand.Side: String] = [:],
    note: Note? = nil,
    rests: Bool = false
  ) {
    self.exit = exit
    self.leading = leading
    self.trailing = trailing
    self.handles = handles
    self.note = note
    self.rests = rests
  }

  /// A side.
  ///
  /// - Parameter side: Which.
  public subscript(side: StageStand.Side) -> Side? {
    switch side {
    case .leading: leading
    case .trailing: trailing
    }
  }
}
