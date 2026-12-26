/// The status colour on General: where it shows, drawn in the one chosen, and the colours to choose from.
public struct StatusColorState: Equatable, Sendable {
  /// One of the colours.
  public struct Choice: Equatable, Sendable {
    /// The colour.
    public var color: StatusColor
    /// "Purple", under its tile; "macOS" for the one macOS chooses.
    public var name: String
    /// The same under the pointer and for VoiceOver, where the one macOS chooses is "Same as macOS".
    public var title: String

    /// Creates the choice.
    public init(color: StatusColor, name: String, title: String) {
      self.color = color
      self.name = name
      self.title = title
    }
  }

  /// "Status Color", over the card, and what VoiceOver calls the colours together.
  public var title: String
  /// Where the colour shows.
  public var places: StatusColorPlacesState
  /// The colours, in their order.
  public var choices: [Choice]
  /// The one chosen.
  public var chosen: StatusColor

  /// Creates the state.
  public init(title: String, places: StatusColorPlacesState, choices: [Choice], chosen: StatusColor) {
    self.title = title
    self.places = places
    self.choices = choices
    self.chosen = chosen
  }
}
