/// The form for a shortcut of the person's own on the keys row: its keys first, the four modifiers each a key to tap
/// on or off and the last key from a menu, with what to do under them or what the shortcut does on the Mac without
/// asking; then its name, and what it is called with none; and Save and, editing one, Delete.
public struct ShortcutEditorState: Equatable, Sendable {
  /// A modifier of the shortcut, as a key to tap.
  public struct Modifier: Equatable, Sendable {
    /// Its glyph, on its key: "⌃".
    public var glyph: String
    /// Its name, which VoiceOver reads: "Control".
    public var name: String
    /// Whether the shortcut holds it.
    public var isOn: Bool
    /// "On" or "Off", which VoiceOver reads after its name.
    public var value: String

    /// Creates a modifier.
    public init(glyph: String, name: String, isOn: Bool, value: String) {
      self.glyph = glyph
      self.name = name
      self.isOn = isOn
      self.value = value
    }
  }

  /// "New Shortcut" or "Edit Shortcut".
  public var title: String
  /// "Keys".
  public var keysTitle: String
  /// The four modifiers, in macOS's order.
  public var modifiers: [Modifier]
  /// The menu of the last key: "Key", every key a shortcut holds after "None", and the one picked.
  public var key: MenuRowState
  /// What the last key's own key shows: the key as a shortcut writes it, "F4", or "Key" before one is picked.
  public var keyFace: String
  /// Under the keys: what to do, or what the shortcut does on the Mac without asking.
  public var keysFootnote: String
  /// "Name".
  public var nameTitle: String
  /// The name as typed.
  public var name: String
  /// Under the name: what the shortcut is called with none.
  public var nameFootnote: String
  /// "Save".
  public var save: String
  /// Whether it can be kept.
  public var canSave: Bool
  /// Whether it is no longer as it opened, so the sheet it is in isn't pulled down over what the person made of it.
  public var isChanged: Bool
  /// "Delete Shortcut", editing one; nil for a new one.
  public var delete: String?
  /// What Delete asks first, while the shortcut stands on the row; nil where it goes at once.
  public var deleteQuestion: QuestionState?

  /// Creates the form's state.
  public init(
    title: String,
    keysTitle: String,
    modifiers: [Modifier],
    key: MenuRowState,
    keyFace: String,
    keysFootnote: String,
    nameTitle: String,
    name: String,
    nameFootnote: String,
    save: String,
    canSave: Bool,
    isChanged: Bool,
    delete: String?,
    deleteQuestion: QuestionState?
  ) {
    self.title = title
    self.keysTitle = keysTitle
    self.modifiers = modifiers
    self.key = key
    self.keyFace = keyFace
    self.keysFootnote = keysFootnote
    self.nameTitle = nameTitle
    self.name = name
    self.nameFootnote = nameFootnote
    self.save = save
    self.canSave = canSave
    self.isChanged = isChanged
    self.delete = delete
    self.deleteQuestion = deleteQuestion
  }
}
