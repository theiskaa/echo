import EchoFront
import EchoUI

/// Full screen as the window draws it and the stage's fingers have it. While the person controls the Mac each side
/// brings what they chose; while they talk to type, the side of the tools stands with the talk's keys alone; and the
/// side of the keys stands while the card of the Mac's windows is open on it. While they watch, either side brings
/// Take Control, and with Echo's keyboard up, which has the keys on it, only the way out stands, over it. The way out
/// stands over the tools, or over whatever comes where no side has those; and where neither side brings anything that
/// stands, it comes in alone with the finger that does what a side is for, as a keyboard or a talk may not come. Pure.
nonisolated enum FullScreenPresenter {
  /// What the window draws.
  ///
  /// - Parameters:
  ///   - facts: Full screen as it stands; nil while it is off.
  ///   - keys: The keys; nil while none show, as while the person watches.
  ///   - watches: Whether the person watches a Mac they may control.
  /// - Returns: Its state; nil while it is off.
  static func state(_ facts: FullScreenFacts?, keys: KeyRowState?, watches: Bool) -> FullScreenSidesState? {
    guard let facts, facts.screen.isOn else {
      return nil
    }
    var state = FullScreenSidesState(
      exit: ViewerWords.exitFullScreen,
      rests: facts.choice.goes == .rest || facts.screen.greets
    )
    guard !facts.screen.typing else {
      state.trailing = FullScreenSidesState.Side(.exit, isOut: true, exits: true)
      return state
    }
    state.leading = side(.leading, facts, keys: keys, watches: watches)
    state.trailing = side(.trailing, facts, keys: keys, watches: watches)
    state.handles = handles(facts, keys: keys, watches: watches)
    state.note = note(facts, keys: keys, state: state)
    return state
  }

  /// What a finger slid in from each side does.
  ///
  /// - Parameters:
  ///   - facts: Full screen as it stands; nil while it is off.
  ///   - controls: Whether the person controls the Mac.
  ///   - talks: Whether they talk to type, whose keys then stand until the talk ends.
  /// - Returns: What each side takes.
  static func swipes(_ facts: FullScreenFacts?, controls: Bool, talks: Bool) -> FullScreenSwipes {
    guard let facts, facts.screen.isOn, !talks else {
      return FullScreenSwipes()
    }
    var swipes = FullScreenSwipes()
    for side in [StageStand.Side.leading, .trailing] {
      let slides = FullScreenSwipes.Side.slides(isOut: isOut(side, facts))
      swipes[side] =
        switch facts.choice[side] {
        case .nothing: nil
        case .tools, .keys: facts.screen.typing ? nil : slides
        case .keyboard: controls ? .acts : slides
        case .talk: facts.screen.typing ? nil : controls ? .acts : slides
        }
    }
    return swipes
  }

  private static func side(
    _ side: StageStand.Side,
    _ facts: FullScreenFacts,
    keys: KeyRowState?,
    watches: Bool
  ) -> FullScreenSidesState.Side? {
    let choice = facts.choice
    guard let keys else {
      return choice[side] == .nothing
        ? nil
        : FullScreenSidesState.Side(watches ? .ways : .exit, isOut: isOut(side, facts), exits: true)
    }
    guard keys.talk == nil else {
      let talks = choice.side(of: .tools) ?? choice.side(of: .talk) ?? .trailing
      return side == talks ? FullScreenSidesState.Side(.tools, isOut: true, exits: true) : nil
    }
    let exits = choice.side(of: .tools) == nil
    if keys.windows != nil, side == choice.side(of: .keys) ?? besideTools(choice) {
      return FullScreenSidesState.Side(.keys, isOut: true, exits: exits)
    }
    return switch choice[side] {
    case .tools: FullScreenSidesState.Side(.tools, isOut: isOut(side, facts), exits: true)
    case .keys: FullScreenSidesState.Side(.keys, isOut: isOut(side, facts), exits: exits)
    case .keyboard, .talk:
      exits && choice.side(of: .keys) == nil
        ? FullScreenSidesState.Side(.exit, isOut: isOut(side, facts), exits: true) : nil
    case .nothing: nil
    }
  }

  // What the handle at each side a finger slides in from brings, by name.
  private static func handles(
    _ facts: FullScreenFacts,
    keys: KeyRowState?,
    watches: Bool
  ) -> [StageStand.Side: String] {
    guard facts.choice.handles else {
      return [:]
    }
    let swipes = swipes(facts, controls: keys != nil, talks: keys?.talk != nil)
    var handles: [StageStand.Side: String] = [:]
    for side in [StageStand.Side.leading, .trailing] where swipes[side] != nil {
      handles[side] =
        keys != nil
        ? FullScreenSettingsWords.name(facts.choice[side])
        : watches ? MenuBarWords.takeControl : ViewerWords.exitFullScreen
    }
    return handles
  }

  // The side the keys take where neither brings them: the one the tools don't.
  private static func besideTools(_ choice: FullScreenChoice) -> StageStand.Side {
    choice.side(of: .tools) == .leading ? .trailing : .leading
  }

  private static func isOut(_ side: StageStand.Side, _ facts: FullScreenFacts) -> Bool {
    facts.screen.teaches || facts.screen.out.contains(side)
  }

  // How it works, the first time; else a tip about the keys, while they don't stand to say it beside them.
  private static func note(
    _ facts: FullScreenFacts,
    keys: KeyRowState?,
    state: FullScreenSidesState
  ) -> FullScreenSidesState.Note? {
    guard !facts.screen.teaches else {
      let card = FullScreenWords.how(facts.choice, controls: keys != nil, stays: facts.screen.stays)
      return FullScreenSidesState.Note(card, act: .fullScreen(.understood), close: .fullScreen(.understood))
    }
    let shown = [state.leading, state.trailing].contains { $0?.content == .keys && $0?.isOut == true }
    guard !shown, let tip = keys?.rowTip else {
      return nil
    }
    return FullScreenSidesState.Note(tip.note, act: .keys(tip.action), close: .keys(.closeTip))
  }
}
