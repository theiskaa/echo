/// Where the status colour shows, as General draws each in small: the words in and under the four.
public struct StatusColorPlacesState: Equatable, Sendable {
  /// "Menu bar", under Echo's mark on the colour.
  public var menuBar: String
  /// "A device you control", under a picture with the colour round it.
  public var controlled: String
  /// "Watch", in the switch between watching and controlling.
  public var watch: String
  /// "Control", chosen in that switch, on the colour.
  public var control: String
  /// "Watch or control", under the switch.
  public var mode: String
  /// "iPhone", the device in the row of who is using this Mac.
  public var device: String
  /// That device's symbol, on the colour.
  public var deviceSymbol: String
  /// "Who is using this Mac", under the row.
  public var inUse: String
  /// All four in one sentence, which VoiceOver reads for the drawings.
  public var spoken: String

  /// Creates the words.
  public init(
    menuBar: String,
    controlled: String,
    watch: String,
    control: String,
    mode: String,
    device: String,
    deviceSymbol: String,
    inUse: String,
    spoken: String
  ) {
    self.menuBar = menuBar
    self.controlled = controlled
    self.watch = watch
    self.control = control
    self.mode = mode
    self.device = device
    self.deviceSymbol = deviceSymbol
    self.inUse = inUse
    self.spoken = spoken
  }
}
