import EchoFront
import EchoUI

/// The keyboard's part of the iPad's Settings, one page for the iPad and the phone: Show Keys, Automatically or Always,
/// and the switch for the keys' haptics where the device plays them; the two sliders for how held keys repeat, on the
/// keys row and on a keyboard; and the hardware keyboard's switches, ⌥Tab and ⌥Space and ⌘. as Esc. Its words name
/// the device's own system.
extension MobileSettingsPresenter {
  /// Settings' keyboard part.
  ///
  /// - Parameters:
  ///   - keys: The person's choices, and whether the device plays haptics.
  ///   - here: The device, whose system the footnotes name.
  /// - Returns: What it draws.
  static func keyboard(_ keys: MobileKeysChoice, here: Here) -> MobileKeyboardSettingsState {
    let delay = KeyRepeatPace.step(of: keys.keyboard.pace.delay, in: KeyRepeatPace.delays)
    let rate = KeyRepeatPace.step(of: keys.keyboard.pace.interval, in: KeyRepeatPace.intervals)
    return MobileKeyboardSettingsState(
      keys: MobileSettingsWords.keys,
      showKeys: MenuRowState(
        title: MobileSettingsWords.showKeys,
        choices: [MobileSettingsWords.automatically, MobileSettingsWords.always],
        chosen: keys.showsKeys ? alwaysShowsKeys : .zero
      ),
      haptics: keys.playsHaptics ? haptics(keys.haptics) : nil,
      keysFootnote: MobileSettingsWords.keysFootnote,
      keyRepeat: MobileSettingsWords.keyRepeat,
      repeatDelay: SliderRowState(
        title: MobileSettingsWords.repeatDelay,
        steps: KeyRepeatPace.delays.count,
        step: delay,
        least: MobileSettingsWords.long,
        most: MobileSettingsWords.short,
        value: MobileSettingsWords.repeatDelayValue(KeyRepeatPace.delays[delay])
      ),
      repeatRate: SliderRowState(
        title: MobileSettingsWords.repeatRate,
        steps: KeyRepeatPace.intervals.count,
        step: rate,
        least: MobileSettingsWords.slow,
        most: MobileSettingsWords.fast,
        value: MobileSettingsWords.repeatRateValue(perSecond: perSecond(KeyRepeatPace.intervals[rate]))
      ),
      repeatFootnote: MobileSettingsWords.repeatFootnote(here: here),
      hardwareKeyboard: MobileSettingsWords.hardwareKeyboard,
      remaps: SwitchRowState(
        title: MobileSettingsWords.remaps,
        detail: nil,
        isOn: keys.keyboard.remaps,
        symbol: "keyboard"
      ),
      periodEscapes: SwitchRowState(
        title: MobileSettingsWords.periodEscapes,
        detail: nil,
        isOn: keys.keyboard.periodEscapes,
        symbol: "escape"
      ),
      hardwareFootnote: MobileSettingsWords.hardwareFootnote(here: here)
    )
  }

  // Show Keys' choices, in their order: Automatically, then Always.
  private static var alwaysShowsKeys: Int {
    1
  }

  /// Whether Show Keys' choice at `place` shows the keys row always.
  ///
  /// - Parameter place: The choice's place in the menu.
  /// - Returns: Whether it is Always.
  static func showsKeys(_ place: Int) -> Bool {
    place == alwaysShowsKeys
  }

  /// The pace with the delay at the slider's `step`.
  ///
  /// - Parameters:
  ///   - pace: The pace now.
  ///   - step: The step, from the longest.
  /// - Returns: The pace.
  static func pace(_ pace: KeyRepeatPace, delay step: Int) -> KeyRepeatPace {
    var pace = pace
    pace.delay = KeyRepeatPace.delays[min(max(step, .zero), KeyRepeatPace.delays.count - 1)]
    return pace
  }

  /// The pace with the interval at the slider's `step`.
  ///
  /// - Parameters:
  ///   - pace: The pace now.
  ///   - step: The step, from the slowest.
  /// - Returns: The pace.
  static func pace(_ pace: KeyRepeatPace, rate step: Int) -> KeyRepeatPace {
    var pace = pace
    pace.interval = KeyRepeatPace.intervals[min(max(step, .zero), KeyRepeatPace.intervals.count - 1)]
    return pace
  }

  // The switch for the keys' haptics.
  private static func haptics(_ isOn: Bool) -> SwitchRowState {
    SwitchRowState(title: MobileSettingsWords.haptics, detail: MobileSettingsWords.hapticsDetail, isOn: isOn)
  }

  // How many repeats a second an interval makes, whole.
  private static func perSecond(_ interval: Duration) -> Int {
    let perSecond = Duration.seconds(1) / interval
    return Int(perSecond.rounded())
  }
}
