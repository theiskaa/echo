/// Picture, in the Mac's Settings: how the other Mac's screen shows here, with its stats switch and Save Energy.
public struct PicturePageState: Equatable, Sendable {
  /// The stats as they show over a picture, with made-up measures, drawn over the switch.
  public var stats: [StatsLine]
  /// The switch that shows the stats over the picture.
  public var showStats: SwitchRowState
  /// "Energy", over Save Energy.
  public var energyTitle: String
  /// Save Energy, with what it does under its name.
  public var saveEnergy: SwitchRowState
  /// The most frames a second without it, before the arrow beside its switch: "60".
  public var usualFrames: String
  /// The most with it, in Low Power Mode or Low Data Mode, after the arrow: "30 a second".
  public var savedFrames: String
  /// Under it: what Echo does with Save Energy off.
  public var saveEnergyNote: String

  /// Creates the page.
  public init(
    stats: [StatsLine],
    showStats: SwitchRowState,
    energyTitle: String,
    saveEnergy: SwitchRowState,
    usualFrames: String,
    savedFrames: String,
    saveEnergyNote: String
  ) {
    self.stats = stats
    self.showStats = showStats
    self.energyTitle = energyTitle
    self.saveEnergy = saveEnergy
    self.usualFrames = usualFrames
    self.savedFrames = savedFrames
    self.saveEnergyNote = saveEnergyNote
  }
}
