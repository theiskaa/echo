import EchoFront
import EchoUI

/// Full screen as the window draws it and the stage's fingers have it. Pure.
///
/// - While the person controls the Mac, the side they chose has Actions and the keys' tools under the way out, and the
///   other their keys. Both come and go together.
/// - While they talk to type, one card stands alone, with what they say and the talk's keys.
/// - While the card of the Mac's windows is open, the keys' side stands with it.
/// - While they watch, the tools' side alone brings Take Control under the way out.
/// - With Echo's keyboard up, which has the keys on it, only the way out stands, over it.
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
    let (screen, choice) = (facts.screen, facts.choice)
    let talks = keys?.talk != nil
    var state = FullScreenSidesState(exit: ViewerWords.exitFullScreen, rests: choice.goes == .rest || screen.greets)
    guard !screen.typing else {
      state[choice.tools] = FullScreenSidesState.Side(.exit, isOut: true)
      return state
    }
    state[choice.tools] = FullScreenSidesState.Side(
      keys != nil ? .tools : watches ? .ways : .exit,
      isOut: screen.isOut && !talks
    )
    if let keys {
      let isOut = screen.isOut || keys.windows != nil
      state[choice.tools.across] = FullScreenSidesState.Side(.keys, isOut: isOut && !talks)
    }
    if talks {
      state.talk = FullScreenSidesState.Talk(
        place: choice.talk,
        move: choice.talk.isHigh ? FullScreenWords.talkToBottom : FullScreenWords.talkToTop,
        size: FullScreenWords.talkSize
      )
    } else {
      state.handle = choice.handle.side.map { FullScreenSidesState.Handle(side: $0, name: FullScreenWords.bring) }
    }
    state.note = note(facts, keys: keys, state: state)
    return state
  }

  /// What a finger slid at a side does.
  ///
  /// - Parameters:
  ///   - facts: Full screen as it stands; nil while it is off.
  ///   - talks: Whether the person talks to type, whose card stands alone until the talk ends.
  /// - Returns: What it does; nil where a finger there is the Mac's.
  static func swipe(_ facts: FullScreenFacts?, talks: Bool) -> FullScreenSwipe? {
    guard let screen = facts?.screen, screen.isOn, !screen.typing, !talks else {
      return nil
    }
    return screen.isOut ? .sendsAway : .brings
  }

  // How it works, the first time, once nothing the keys open stands where it would; else a tip about the keys, while
  // they don't stand to say it beside them.
  private static func note(
    _ facts: FullScreenFacts,
    keys: KeyRowState?,
    state: FullScreenSidesState
  ) -> FullScreenSidesState.Note? {
    guard !facts.screen.teaches || keys?.isOpen == true else {
      let card = FullScreenWords.how(handle: facts.choice.handle != .hidden, stays: facts.screen.stays)
      return FullScreenSidesState.Note(card, act: .fullScreen(.understood), close: .fullScreen(.understood))
    }
    let shown = state[facts.choice.tools.across]
    guard state.talk == nil, shown?.isOut != true, let tip = keys?.rowTip else {
      return nil
    }
    return FullScreenSidesState.Note(tip.note, act: .keys(tip.action), close: .keys(.closeTip))
  }
}
