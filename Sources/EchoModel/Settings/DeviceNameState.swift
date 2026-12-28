/// This device's name at the top of Settings on iOS, which is changed where it stands: the device's icon, the name as a
/// field, and what a cleared name goes back to.
public struct DeviceNameState: Equatable, Sendable {
  /// The device's icon, as an SF Symbol.
  public var symbol: String
  /// The name the Macs see, or, while it is changed, the name as typed, which may be empty.
  public var name: String
  /// The device's own name, which shows in the empty field and is its name again once the field is left so: "iPhone".
  public var own: String
  /// "Name", which VoiceOver reads for the field.
  public var label: String
  /// Whether the name is being changed, so the field has the keyboard.
  public var isEditing: Bool
  /// "Clear", which VoiceOver reads for the button that empties the field.
  public var clear: String
  /// Under it: "Your other devices see this name. Clear it to go back to iPhone."
  public var footnote: String

  /// Whether the button that empties the field shows: while the name is changed and has something in it.
  public var showsClear: Bool {
    isEditing && !name.isEmpty
  }

  /// Creates the name's state.
  public init(
    symbol: String,
    name: String,
    own: String,
    label: String,
    isEditing: Bool,
    clear: String,
    footnote: String
  ) {
    self.symbol = symbol
    self.name = name
    self.own = own
    self.label = label
    self.isEditing = isEditing
    self.clear = clear
    self.footnote = footnote
  }
}
