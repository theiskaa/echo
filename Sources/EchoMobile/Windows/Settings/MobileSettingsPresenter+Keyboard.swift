import EchoFront
import EchoUI
import Foundation

/// Keyboard in Settings on iOS, one page for every device: the way to Customize Keys, and Customize Keys itself with
/// the form for a shortcut of the person's own while one is open; Show Keys, Automatically or Always, and the switch
/// for the keys' haptics where the device plays them; the two steppers for how held keys repeat, on the keys row and on
/// a keyboard, each with the value it stands at; and the hardware keyboard's control shortcut and switches, ⌥Tab and
/// ⌥Space and ⌘. as Esc. Its words name the device's own system.
extension MobileSettingsPresenter {
  /// Settings' Keyboard.
  ///
  /// - Parameters:
  ///   - keys: The person's choices, and whether the device plays haptics.
  ///   - shortcut: The control shortcut's card.
  ///   - locale: The region whose numbers the steppers' values are written in.
  /// - Returns: What it draws.
  static func keyboard(
    _ keys: MobileKeysChoice,
    shortcut: ShortcutCardState,
    locale: Locale
  ) -> MobileKeyboardSettingsState {
    let delay = KeyRepeatPace.step(of: keys.keyboard.pace.delay, in: KeyRepeatPace.delays)
    let rate = KeyRepeatPace.step(of: keys.keyboard.pace.interval, in: KeyRepeatPace.intervals)
    let perSecond = MobileSettingsWords.repeatRateValue(
      perSecond: .seconds(1) / KeyRepeatPace.intervals[rate],
      locale: locale
    )
    let preview = KeyRowPresenter.state(
      KeyRowPresses.Shown(),
      row: keys.row.row,
      shortcuts: keys.row.shortcuts,
      isEnabled: true,
      mode: keys.mode
    )
    return MobileKeyboardSettingsState(
      keys: MobileSettingsWords.keys,
      customize: KeyRowEditorWords.title,
      editor: KeyRowEditorPresenter.state(keys.row, preview: preview, previewWidth: keys.rowWidth),
      shortcutForm: keys.shortcut.map { ShortcutEditorPresenter.state($0, choice: keys.row, mac: keys.mac) },
      showKeys: MenuRowState(
        title: MobileSettingsWords.showKeys,
        choices: showsKeysChoices.map { $0 ? MobileSettingsWords.always : MobileSettingsWords.automatically },
        chosen: showsKeysChoices.firstIndex(of: keys.showsKeys) ?? .zero
      ),
      haptics: keys.playsHaptics ? haptics(keys.haptics) : nil,
      keysFootnote: MobileSettingsWords.keysFootnote,
      keyRepeat: MobileSettingsWords.keyRepeat,
      repeatDelay: StepperRowState(
        title: MobileSettingsWords.repeatDelay,
        steps: KeyRepeatPace.delays.count,
        step: delay,
        value: MobileSettingsWords.repeatDelayValue(KeyRepeatPace.delays[delay], locale: locale),
        spoken: MobileSettingsWords.repeatDelaySpoken(KeyRepeatPace.delays[delay], locale: locale)
      ),
      repeatRate: StepperRowState(
        title: MobileSettingsWords.repeatRate,
        steps: KeyRepeatPace.intervals.count,
        step: rate,
        value: perSecond,
        spoken: perSecond
      ),
      repeatFootnote: MobileSettingsWords.repeatFootnote,
      hardwareKeyboard: MobileSettingsWords.hardwareKeyboard,
      shortcut: shortcut,
      remaps: SwitchRowState(title: MobileSettingsWords.remaps, detail: nil, isOn: keys.keyboard.remaps),
      periodEscapes: SwitchRowState(
        title: MobileSettingsWords.periodEscapes,
        detail: nil,
        isOn: keys.keyboard.periodEscapes
      ),
      hardwareFootnote: MobileSettingsWords.hardwareFootnote
    )
  }

  // Show Keys' choices, in their order: Automatically, then Always.
  private static let showsKeysChoices = [false, true]

  /// Whether Show Keys' choice at `place` shows the keys row always.
  ///
  /// - Parameter place: The choice's place in the menu.
  /// - Returns: Whether it is Always.
  static func showsKeys(_ place: Int) -> Bool {
    showsKeysChoices.indices.contains(place) && showsKeysChoices[place]
  }

  /// The pace with the delay at the stepper's `step`.
  ///
  /// - Parameters:
  ///   - pace: The pace now.
  ///   - step: The step, from the shortest.
  /// - Returns: The pace.
  static func pace(_ pace: KeyRepeatPace, delay step: Int) -> KeyRepeatPace {
    var pace = pace
    pace.delay = KeyRepeatPace.delays[min(max(step, .zero), KeyRepeatPace.delays.count - 1)]
    return pace
  }

  /// The pace with the interval at the stepper's `step`.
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
}
