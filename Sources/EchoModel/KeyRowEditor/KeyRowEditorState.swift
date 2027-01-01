import Foundation

/// Customize Keys, where the person arranges the keys row: the keys themselves, in the parts they stand in, the left
/// card's, the middle's and the favorites, each to drag to a new place or another part, or out of the row; the right
/// card's keys, which stay, and the switch for the arrows; the keys in no part, in the catalog's groups, to add, and
/// the way to a shortcut of the person's own; the Mac's commands the panel shows while ⌘ is held, each on it or not;
/// and Reset to Default with its question. For full screen the parts are its two sides (``KeysPlace/sides``).
public struct KeyRowEditorState: Equatable, Sendable {
  /// One part the person places keys in, with its keys.
  public struct Part: Equatable, Sendable {
    /// Which part.
    public var part: KeyRowPart
    /// "Left", "Middle", "Favorites".
    public var title: String
    /// Under its title, what the part is: "Always there".
    public var footnote: String
    /// Its keys, in order.
    public var rows: [Row]
    /// Under them, the keys of its card that stay: at the tools' side of full screen More, the arrows unless hidden,
    /// and the keyboard's key.
    public var stays: [Row]
    /// Whether it takes another key now, so an empty place shows at its end: the left card takes two at most beside
    /// Actions.
    public var takesMore: Bool

    /// Creates a part.
    public init(
      part: KeyRowPart,
      title: String,
      footnote: String,
      rows: [Row],
      stays: [Row] = [],
      takesMore: Bool = true
    ) {
      self.part = part
      self.title = title
      self.footnote = footnote
      self.rows = rows
      self.stays = stays
      self.takesMore = takesMore
    }
  }

  /// A key in a part, or one to add.
  public struct Row: Equatable, Sendable, Identifiable {
    /// The key.
    public var key: KeyRowKey
    /// Its face and name, as on the row.
    public var cap: KeyRowCap
    /// What VoiceOver reads: its name, its part and its place there, "Shift, Middle, 3 of 9".
    public var spoken: String
    /// Whether it can go a place up its part.
    public var movesUp: Bool
    /// Whether it can go a place down its part.
    public var movesDown: Bool
    /// Whether it can be taken off its part.
    public var removable: Bool
    /// Where it can be moved or added to, each enabled while that part takes it.
    public var places: [Place]
    /// "Edit Shortcut…" on the person's own shortcuts, which edits the shortcut of its key; nil on other keys.
    public var edit: String?

    /// The row's identity: its key.
    public var id: Slot.ID {
      .key(key)
    }

    /// Whether a tap has a menu to open: not on a key that stays on its part with nothing of its own to edit, as the
    /// microphone's.
    public var hasMenu: Bool {
      removable || edit != nil || places.contains(where: \.isEnabled)
    }

    /// What a drag of the key carries, which names it to the place it is let go on.
    public var dragged: String {
      "\(Self.draggedPrefix)\(key)"
    }

    // Before the key's own words, so text dragged from elsewhere is never taken for a key.
    static let draggedPrefix = "echo-key:"

    /// Creates a row.
    public init(
      key: KeyRowKey,
      cap: KeyRowCap,
      spoken: String,
      movesUp: Bool = false,
      movesDown: Bool = false,
      removable: Bool,
      places: [Place],
      edit: String? = nil
    ) {
      self.key = key
      self.cap = cap
      self.spoken = spoken
      self.movesUp = movesUp
      self.movesDown = movesDown
      self.removable = removable
      self.places = places
      self.edit = edit
    }
  }

  /// A part a key can go to, as its menu offers it.
  public struct Place: Equatable, Sendable {
    /// "Move to Favorites", "Add to Left".
    public var title: String
    /// The part.
    public var part: KeyRowPart
    /// Whether it takes the key now: the left card takes two at most beside Actions.
    public var isEnabled: Bool

    /// Creates a place.
    public init(title: String, part: KeyRowPart, isEnabled: Bool) {
      self.title = title
      self.part = part
      self.isEnabled = isEnabled
    }
  }

  /// One of the Mac's commands, on the panel shown while ⌘ is held or not.
  public struct Command: Equatable, Sendable, Identifiable {
    /// Its words, keys and symbol, as the panel shows them.
    public var item: CommandPanelState.Item
    /// Whether the panel shows it.
    public var isOn: Bool

    /// The command's identity: its command.
    public var id: MacCommand {
      item.command
    }

    /// Creates a command.
    public init(item: CommandPanelState.Item, isOn: Bool) {
      self.item = item
      self.isOn = isOn
    }
  }

  /// A group of keys to add.
  public struct Group: Equatable, Sendable {
    /// "Keys", "Modifiers", "Your Shortcuts".
    public var title: String
    /// Its keys in no part.
    public var rows: [Row]

    /// Creates a group.
    public init(title: String, rows: [Row]) {
      self.title = title
      self.rows = rows
    }
  }

  /// "Customize Keys".
  public var title: String
  /// "Your keys", over the parts.
  public var yourKeys: String
  /// The left card, the middle and the favorites, or full screen's left and right.
  public var parts: [Part]
  /// Whether the parts stand beside each other, as full screen's two sides do.
  public var sideBySide: Bool
  /// "Right".
  public var rightTitle: String
  /// The row's right card's keys, which stay in view: More, the arrows unless hidden, and the keyboard's key; none for
  /// full screen, where they are the tools' side's.
  public var right: [Row]
  /// "Always there", under the right card's title.
  public var rightFootnote: String
  /// The switch that shows or hides the arrows.
  public var arrows: SwitchRowState
  /// Under the parts: "Drag a key to move it, or out to remove it. Tap for more."
  public var dragHint: String
  /// "Hold ⌘ for Commands".
  public var commandsTitle: String
  /// Each of the Mac's commands, in the panel's order, on it or not.
  public var commands: [Command]
  /// Under the commands: how the panel opens.
  public var commandsFootnote: String
  /// "Add", over the keys in no part.
  public var addTitle: String
  /// The keys in no part, by group; a group with none is left out.
  public var groups: [Group]
  /// "New Shortcut…", which opens the form for a shortcut of the person's own.
  public var newShortcut: String
  /// The words of a key's menu and VoiceOver's actions: "Remove", "Move Up", "Move Down".
  public var words: Words
  /// "Reset to Default".
  public var reset: String
  /// What Reset to Default asks first.
  public var resetQuestion: QuestionState

  /// The words the rows share.
  public struct Words: Equatable, Sendable {
    /// "Remove".
    public var remove: String
    /// "Move Up".
    public var moveUp: String
    /// "Move Down".
    public var moveDown: String

    /// Creates the words.
    public init(remove: String, moveUp: String, moveDown: String) {
      self.remove = remove
      self.moveUp = moveUp
      self.moveDown = moveDown
    }
  }

  /// Creates the page.
  public init(
    title: String,
    yourKeys: String,
    parts: [Part],
    sideBySide: Bool = false,
    rightTitle: String = "",
    right: [Row] = [],
    rightFootnote: String = "",
    arrows: SwitchRowState,
    dragHint: String,
    addTitle: String,
    groups: [Group],
    newShortcut: String,
    words: Words,
    reset: String,
    resetQuestion: QuestionState,
    commandsTitle: String = "",
    commands: [Command] = [],
    commandsFootnote: String = ""
  ) {
    self.title = title
    self.yourKeys = yourKeys
    self.parts = parts
    self.sideBySide = sideBySide
    self.rightTitle = rightTitle
    self.right = right
    self.rightFootnote = rightFootnote
    self.arrows = arrows
    self.dragHint = dragHint
    self.addTitle = addTitle
    self.groups = groups
    self.newShortcut = newShortcut
    self.words = words
    self.reset = reset
    self.resetQuestion = resetQuestion
    self.commandsTitle = commandsTitle
    self.commands = commands
    self.commandsFootnote = commandsFootnote
  }
}
