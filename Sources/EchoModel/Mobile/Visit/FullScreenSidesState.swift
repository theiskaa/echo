/// A visit's picture in full screen on iOS, where the Mac fills the glass and only one small handle stands on it: what
/// each side brings as both come in, whether it stands there now, the way out, and the card that stands alone while the
/// person talks to type.
public struct FullScreenSidesState: Equatable, Sendable {
  /// What a side brings.
  public enum Content: Equatable, Sendable {
    /// Under the way out, Actions, the microphone, More, the arrows and the on-screen keyboard's key.
    case tools
    /// The person's keys, under the button of the Mac's windows where the Mac names them.
    case keys
    /// Under the way out, Actions and Take Control, while the person watches a Mac they may control.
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
    /// Whether the round button that leaves full screen stands over it: over all but the person's keys.
    public var exits: Bool {
      content != .keys
    }

    /// Creates the side.
    ///
    /// - Parameters:
    ///   - content: What it brings.
    ///   - isOut: Whether that stands there now.
    public init(_ content: Content, isOut: Bool = false) {
      self.content = content
      self.isOut = isOut
    }
  }

  /// The handle that brings both sides.
  public struct Handle: Equatable, Sendable {
    /// The side it stands at.
    public var side: StageStand.Side
    /// What it does, for assistive technologies.
    public var name: String

    /// Creates the handle.
    ///
    /// - Parameters:
    ///   - side: The side it stands at.
    ///   - name: What it does.
    public init(side: StageStand.Side, name: String) {
      self.side = side
      self.name = name
    }
  }

  /// The card of what the person says while they talk to type.
  public struct Talk: Equatable, Sendable {
    /// Where it stands, and how large.
    public var place: TalkPlace
    /// What moves it to the other end of the screen, for assistive technologies.
    public var move: String
    /// What its grip changes, for assistive technologies.
    public var size: String

    /// Creates the card.
    ///
    /// - Parameters:
    ///   - place: Where it stands, and how large.
    ///   - move: What moves it to the other end of the screen.
    ///   - size: What its grip changes.
    public init(place: TalkPlace, move: String, size: String) {
      self.place = place
      self.move = move
      self.size = size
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
  /// The leading side; nil where nothing stands there.
  public var leading: Side?
  /// The trailing side; nil where nothing stands there.
  public var trailing: Side?
  /// The handle that brings both sides; nil for none.
  public var handle: Handle?
  /// The card of what the person says; nil while they don't talk to type.
  public var talk: Talk?
  /// How it works, the first time, or a tip about the keys while they don't stand beside it; nil for nothing.
  public var note: Note?
  /// Whether the sides go away by themselves once nothing on them is used for a while.
  public var rests: Bool

  /// Creates the state.
  ///
  /// - Parameters:
  ///   - exit: The round button's name.
  ///   - leading: The leading side; nil where nothing stands there.
  ///   - trailing: The trailing side; nil where nothing stands there.
  ///   - handle: The handle that brings both sides; nil for none.
  ///   - talk: The card of what the person says; nil while they don't talk to type.
  ///   - note: What is said in the picture's middle; nil for nothing.
  ///   - rests: Whether the sides go away by themselves.
  public init(
    exit: String,
    leading: Side? = nil,
    trailing: Side? = nil,
    handle: Handle? = nil,
    talk: Talk? = nil,
    note: Note? = nil,
    rests: Bool = false
  ) {
    self.exit = exit
    self.leading = leading
    self.trailing = trailing
    self.handle = handle
    self.talk = talk
    self.note = note
    self.rests = rests
  }

  /// A side.
  ///
  /// - Parameter side: Which.
  public subscript(side: StageStand.Side) -> Side? {
    get {
      switch side {
      case .leading: leading
      case .trailing: trailing
      }
    }
    set {
      switch side {
      case .leading: leading = newValue
      case .trailing: trailing = newValue
      }
    }
  }

  /// Whether a side stands over the picture now.
  public var isOut: Bool {
    leading?.isOut == true || trailing?.isOut == true
  }
}
