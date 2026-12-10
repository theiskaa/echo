/// Picture: how the other Mac's screen shows here. Each front end gives the rows it has: the Mac its stats switch, and
/// a device that saves while it shows a Mac its Save Energy.
public struct PicturePageState: Equatable, Sendable {
  /// "While you watch", over the stats switch; nil where the page has none.
  public var title: String?
  /// The switch that shows the stats over the picture; nil where the page has none.
  public var showStats: SwitchRowState?
  /// Save Energy, with where it stands under its name; nil on a Mac, which saves nothing.
  public var saveEnergy: SwitchRowState?
  /// Under Save Energy: what it does.
  public var saveEnergyNote: String?

  /// Creates the page.
  public init(
    title: String?,
    showStats: SwitchRowState?,
    saveEnergy: SwitchRowState? = nil,
    saveEnergyNote: String? = nil
  ) {
    self.title = title
    self.showStats = showStats
    self.saveEnergy = saveEnergy
    self.saveEnergyNote = saveEnergyNote
  }
}
