import SwiftUI

/// Customize Keys, where the person arranges the keys row: the row as it lays out now, with one line saying whether its
/// middle scrolls at that width; the left card's keys, the middle's and More's, each to remove, move to another part or
/// drag into a new order; the right card's keys, which stay, and the switch for the arrows; the keys in no part, in the
/// catalog's groups, to add; and Reset to Default with its question.
public struct KeyRowEditorState: Equatable, Sendable {
  /// One part the person places keys in, with its keys.
  public struct Part: Equatable, Sendable {
    /// Which part.
    public var part: KeyRowPart
    /// "Left", "Middle", "More".
    public var title: String
    /// Under its keys: what the part is.
    public var footnote: String
    /// Its keys, in order.
    public var rows: [Row]

    /// Creates a part.
    public init(part: KeyRowPart, title: String, footnote: String, rows: [Row]) {
      self.part = part
      self.title = title
      self.footnote = footnote
      self.rows = rows
    }
  }

  /// A key in a part, or one to add.
  public struct Row: Equatable, Sendable, Identifiable {
    /// The key.
    public var key: KeyRowKey
    /// Its face, as on the row.
    public var cap: KeyRowCap
    /// Its name, beside its face.
    public var name: String
    /// What VoiceOver reads: its name and its part, "Shift, Middle".
    public var spoken: String
    /// Whether it can be taken off the row.
    public var removable: Bool
    /// Where it can be moved or added to, each enabled while that part takes it.
    public var places: [Place]
    /// "Edit Shortcut…" on the person's own shortcuts; nil on other keys.
    public var edit: String?

    /// The row's identity: its key.
    public var id: KeyRowKey {
      key
    }

    /// Creates a row.
    public init(
      key: KeyRowKey,
      cap: KeyRowCap,
      name: String,
      spoken: String,
      removable: Bool,
      places: [Place],
      edit: String? = nil
    ) {
      self.key = key
      self.cap = cap
      self.name = name
      self.spoken = spoken
      self.removable = removable
      self.places = places
      self.edit = edit
    }
  }

  /// A part a key can go to, as its menu offers it.
  public struct Place: Equatable, Sendable {
    /// "Move to More", "Add to Left".
    public var title: String
    /// The part.
    public var part: KeyRowPart
    /// Whether it takes the key now: the left card takes two at most.
    public var isEnabled: Bool

    /// Creates a place.
    public init(title: String, part: KeyRowPart, isEnabled: Bool) {
      self.title = title
      self.part = part
      self.isEnabled = isEnabled
    }
  }

  /// A group of keys to add.
  public struct Group: Equatable, Sendable {
    /// "Keys", "Modifiers", "Your Shortcuts".
    public var title: String
    /// Its keys in no part.
    public var rows: [Row]
    /// "New Shortcut…" at the end of the person's own; nil on other groups.
    public var new: String?

    /// Creates a group.
    public init(title: String, rows: [Row], new: String? = nil) {
      self.title = title
      self.rows = rows
      self.new = new
    }
  }

  /// "Customize Keys".
  public var title: String
  /// The row as it lays out, its touches off.
  public var preview: KeyRowState
  /// The window's width the row lays out at; nil to use the page's own.
  public var previewWidth: CGFloat?
  /// "At this width, the middle scrolls."
  public var scrolls: String
  /// "At this width, every key fits."
  public var fits: String
  /// The left card, the middle and More.
  public var parts: [Part]
  /// "Right".
  public var rightTitle: String
  /// The right card's keys, which stay: their faces and names.
  public var right: [Row]
  /// The switch that shows or hides the arrows.
  public var arrows: SwitchRowState
  /// "Always in view."
  public var rightFootnote: String
  /// "Add Keys".
  public var addTitle: String
  /// The keys in no part, by group.
  public var groups: [Group]
  /// The words of the row's menu and VoiceOver's actions: "Move", "Remove", "Move Up", "Move Down", "Add".
  public var words: Words
  /// "Reset to Default", and its question.
  public var reset: Reset

  /// The words the rows share.
  public struct Words: Equatable, Sendable {
    /// "Move".
    public var move: String
    /// "Remove".
    public var remove: String
    /// "Move Up".
    public var moveUp: String
    /// "Move Down".
    public var moveDown: String
    /// "Add".
    public var add: String

    /// Creates the words.
    public init(move: String, remove: String, moveUp: String, moveDown: String, add: String) {
      self.move = move
      self.remove = remove
      self.moveUp = moveUp
      self.moveDown = moveDown
      self.add = add
    }
  }

  /// Reset to Default and the question it asks first.
  public struct Reset: Equatable, Sendable {
    /// "Reset to Default".
    public var title: String
    /// "Reset the keys row?"
    public var question: String
    /// What it does.
    public var message: String
    /// "Reset".
    public var confirm: String
    /// "Cancel".
    public var cancel: String

    /// Creates the words.
    public init(title: String, question: String, message: String, confirm: String, cancel: String) {
      self.title = title
      self.question = question
      self.message = message
      self.confirm = confirm
      self.cancel = cancel
    }
  }

  /// Creates the page.
  public init(
    title: String,
    preview: KeyRowState,
    previewWidth: CGFloat?,
    scrolls: String,
    fits: String,
    parts: [Part],
    rightTitle: String,
    right: [Row],
    arrows: SwitchRowState,
    rightFootnote: String,
    addTitle: String,
    groups: [Group],
    words: Words,
    reset: Reset
  ) {
    self.title = title
    self.preview = preview
    self.previewWidth = previewWidth
    self.scrolls = scrolls
    self.fits = fits
    self.parts = parts
    self.rightTitle = rightTitle
    self.right = right
    self.arrows = arrows
    self.rightFootnote = rightFootnote
    self.addTitle = addTitle
    self.groups = groups
    self.words = words
    self.reset = reset
  }
}
