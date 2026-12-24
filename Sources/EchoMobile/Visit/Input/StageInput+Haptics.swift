import EchoUI

extension StageInput {
  /// What the person feels of a touch on the keys row: a light tap as a finger lands on a key, once for its touch, so
  /// a scrolling middle's press at the lift plays nothing more; none as VoiceOver or Switch Control presses one. The
  /// joystick's landing plays nothing, as its first arrow ticks a moment later (``HapticMoment/arrowStep``); its knob
  /// reaching the rim plays a firm tap once for each arrow it leans to in the touch, however the finger rests on it.
  ///
  /// - Parameter event: What happened, after the row took it.
  func feel(_ event: KeyRowEvent) {
    switch event {
    case .press(.arrows), .landed(.arrows):
      haptics.ready([.arrowStep, .joystickRim(.arrows)])
    case .press(let key), .landed(let key):
      haptics.feel(.keyDown(key))
    case .lift(let key), .cancel(let key):
      haptics.ended(.key(key))
    case .slide(let translation):
      if ArrowSlide.atRim(translation), let arrow = beat.lit {
        haptics.feel(.joystickRim(arrow))
      }
    case .activate, .middleStart, .laidOut, .nudged, .closeTip, .openSystemSettings, .pasteMacCopy, .moved,
      .commandsLaidOut,
      .command, .showCommands, .closeCommands, .closeAllKeys, .favorite, .touchedDimmed:
      break
    }
  }

  /// What the person feels of the row's latches as they change: a firmer tap as a modifier locks, Switch Apps' ⌘ too;
  /// a light tap as ⌘ held opens the panel of the Mac's commands, and a picker's tick each time its finger comes over
  /// another command.
  ///
  /// - Parameter shown: What the row draws from now, before it is kept.
  func feel(_ shown: KeyRowDisplay) {
    if shown.latches.contains(where: { $0.value == .locked && row.latches[$0.key] != .locked }) {
      haptics.feel(.latchLocked)
    }
    if shown.commands != nil, row.commands == nil {
      haptics.feel(.commandsShown)
    }
    if let under = shown.under, under != row.under {
      haptics.feel(.commandUnder)
    }
  }
}
