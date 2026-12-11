/// The form for one of the person's own shortcuts on the keys row, new or edited: its name, the four modifiers in
/// macOS's order, its key from a menu, how it will show on its key, a line where it acts without asking, and Save,
/// Cancel and, editing, Delete with its question.
public struct ShortcutEditorState: Equatable, Sendable {
  /// "New Shortcut" or "Edit Shortcut".
  public var title: String
  /// The name field: "Name", what is typed, and "Leave empty to name it after its keys."
  public var nameTitle: String
  /// The name typed.
  public var name: String
  /// Under the name.
  public var nameFootnote: String
  /// "Keys", over the modifiers and the key.
  public var keysTitle: String
  /// The four modifiers, each a switch with its symbol and name.
  public var modifiers: [SwitchRowState]
  /// The key's menu.
  public var key: MenuRowState
  /// How it will show, one cap for each modifier and one for its key: "⌘", "←"; none until it has a key.
  public var shown: [String]
  /// What VoiceOver reads for those caps: "Command Left Arrow".
  public var spoken: String
  /// What it does on the Mac without asking, under its keys; nil for a shortcut that asks or does no harm.
  public var warning: String?
  /// "Save", on while it has a key.
  public var save: String
  /// Whether Save applies.
  public var canSave: Bool
  /// "Cancel".
  public var cancel: String
  /// "Delete Shortcut" while editing one; nil for a new one.
  public var delete: String?
  /// The question Delete asks first while the shortcut stands on the row or in the tray; nil where it doesn't ask.
  public var deleteQuestion: Question?

  /// A question asked before something is undone.
  public struct Question: Equatable, Sendable {
    /// "Delete this shortcut?"
    public var title: String
    /// "It also leaves the keys row."
    public var message: String
    /// "Delete".
    public var confirm: String
    /// "Cancel".
    public var cancel: String

    /// Creates the question.
    public init(title: String, message: String, confirm: String, cancel: String) {
      self.title = title
      self.message = message
      self.confirm = confirm
      self.cancel = cancel
    }
  }

  /// Creates the form.
  public init(
    title: String,
    nameTitle: String,
    name: String,
    nameFootnote: String,
    keysTitle: String,
    modifiers: [SwitchRowState],
    key: MenuRowState,
    shown: [String],
    spoken: String,
    warning: String?,
    save: String,
    canSave: Bool,
    cancel: String,
    delete: String?,
    deleteQuestion: Question?
  ) {
    self.title = title
    self.nameTitle = nameTitle
    self.name = name
    self.nameFootnote = nameFootnote
    self.keysTitle = keysTitle
    self.modifiers = modifiers
    self.key = key
    self.shown = shown
    self.spoken = spoken
    self.warning = warning
    self.save = save
    self.canSave = canSave
    self.cancel = cancel
    self.delete = delete
    self.deleteQuestion = deleteQuestion
  }
}
