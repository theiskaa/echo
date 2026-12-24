import EchoModel

/// What a visit shows of what the device saves: the mark beside its state, a leaf for the person's own modes and a
/// thermometer for heat, the card the mark opens, with a line for each step that holds and Save Energy's switch where
/// a mode is the reason, the note at the picture's foot, and the stats card's line. A Mac shows the stats card's
/// line alone.
extension ViewerPresenter {
  // A leaf reads as saving without naming a battery, which Low Data Mode has nothing to do with, and iOS shows Low
  // Power Mode's own battery in its status bar. A thermometer says the picture is slower for the device's sake.
  private static let leaf = "leaf.fill"
  private static let thermometerWarm = "thermometer.medium"
  private static let thermometerHot = "thermometer.high"

  /// The mark beside the visit's state; nil while the device saves nothing a person can feel.
  ///
  /// - Parameters:
  ///   - saving: What the device saves.
  ///   - here: The device, which a reason that names it says.
  /// - Returns: The mark.
  static func savingMark(_ saving: SavingShown, here: Here) -> SavingMarkState? {
    guard let reason = saving.reason else {
      return nil
    }
    let (symbol, tone) = figure(reason)
    return SavingMarkState(
      symbol: symbol,
      tone: tone,
      label: ViewerWords.savingLabel,
      value: ViewerWords.savingReason(reason, here: here),
      hint: tone == .heat ? ViewerWords.savingHeatHint : ViewerWords.savingHint
    )
  }

  /// The card the mark opens; nil while there is no mark.
  ///
  /// - Parameters:
  ///   - saving: What the device saves.
  ///   - name: The other Mac's name, as a sentence holds it.
  ///   - here: The device.
  /// - Returns: The card.
  static func savingCard(_ saving: SavingShown, name: String, here: Here) -> SavingCardState? {
    guard let reason = saving.reason else {
      return nil
    }
    let (symbol, tone) = figure(reason)
    let title = ViewerWords.savingReason(reason, here: here)
    switch tone {
    case .heat:
      return SavingCardState(
        symbol: symbol,
        tone: tone,
        title: title,
        lines: [heatLine(saving, name: name)],
        close: ViewerWords.savingClose
      )
    case .chosen:
      return SavingCardState(
        symbol: symbol,
        tone: tone,
        title: title,
        lines: savingLines(saving, name: name, here: here),
        saveEnergy: SwitchRowState(title: SettingLabelWords.saveEnergy, detail: nil, isOn: saving.saveEnergy),
        footnote: ViewerWords.saveEnergyAlso,
        close: ViewerWords.savingClose
      )
    }
  }

  // How slow the picture is, and that it lasts until the device cools, unless a mode keeps it as slow after that.
  private static func heatLine(_ saving: SavingShown, name: String) -> String {
    saving.cap == saving.cooledCap
      ? ViewerWords.savingCap(name, cap: saving.cap)
      : ViewerWords.savingHeat(name, cap: saving.cap)
  }

  // Each step that holds for a mode the person chose.
  private static func savingLines(_ saving: SavingShown, name: String, here: Here) -> [String] {
    var lines: [String] = []
    if saving.cap != .sixty {
      lines.append(ViewerWords.savingCap(name, cap: saving.cap))
    }
    if saving.sleepsSooner {
      lines.append(ViewerWords.savingScreen(name, here: here))
    }
    return lines
  }

  /// The stats card's line that says why the device saves, or that it saves nothing.
  ///
  /// - Parameters:
  ///   - saving: What the device saves.
  ///   - here: The device.
  /// - Returns: The line.
  static func savingLine(_ saving: SavingShown, here: Here) -> StatsLine {
    StatsLine(
      label: ViewerWords.saving,
      value: saving.reason.map { ViewerWords.savingReason($0, here: here) } ?? ViewerWords.none
    )
  }

  // The mark's symbol and its ink: quiet for a mode the person chose, orange for heat.
  private static func figure(_ reason: SavingReason) -> (String, SavingMarkState.Tone) {
    switch reason {
    case .lowPowerMode, .lowDataMode: (leaf, .chosen)
    case .warm: (thermometerWarm, .heat)
    case .hot: (thermometerHot, .heat)
    }
  }
}
