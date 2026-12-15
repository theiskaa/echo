import EchoFront
import EchoUI

/// Picture in Settings on iOS: Save Energy, a switch with where it stands under its name, Automatically while it is on,
/// as Echo then saves whenever Low Power Mode or Low Data Mode is, and Off; and under its group, what it does. The
/// page is the Mac's, which has a switch for the stats in its place.
extension MobileSettingsPresenter {
  /// Settings' Picture.
  ///
  /// - Parameters:
  ///   - saveEnergy: Whether Echo saves in Low Power Mode and Low Data Mode.
  ///   - sleepsSooner: Whether the device's screen sleeps sooner in Low Power Mode, which the note says only then.
  ///   - here: The device, which the note names.
  /// - Returns: What it draws.
  static func picture(saveEnergy: Bool, sleepsSooner: Bool, here: Here) -> PicturePageState {
    PicturePagePresenter.page(
      stats: nil,
      saveEnergy: (
        SwitchRowState(
          title: MobileSettingsWords.saveEnergy,
          detail: saveEnergyWord(saveEnergy),
          isOn: saveEnergy,
          symbol: SettingsRowSymbols.saveEnergy
        ),
        MobileSettingsWords.saveEnergyNote(
          frames: Int(SavingRule.modeCap.rawValue),
          sleepsSooner: sleepsSooner,
          here: here
        )
      )
    )
  }

  /// Where Save Energy stands, in a word: Automatically, or Off.
  ///
  /// - Parameter saveEnergy: Whether it is on.
  /// - Returns: The word.
  static func saveEnergyWord(_ saveEnergy: Bool) -> String {
    saveEnergy ? MobileSettingsWords.saveEnergyAutomatically : MobileSettingsWords.saveEnergyOff
  }
}
