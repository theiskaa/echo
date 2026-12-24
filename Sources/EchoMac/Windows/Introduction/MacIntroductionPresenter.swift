import EchoFront
import EchoUI

/// The introduction's pages on the Mac. This Mac is shared here when the person chose so, whether or not sharing runs:
/// it stops and starts by itself while this Mac can't listen, and the pages mustn't change with it.
enum MacIntroductionPresenter {
  /// The page, or the Mac being paired from it, with the code sheet over it.
  ///
  /// - Parameters:
  ///   - facts: What the introduction alone draws from.
  ///   - window: What the main window draws from.
  /// - Returns: What the introduction draws.
  static func state(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    let pairing = window.visit.flatMap { IntroductionPresenter.pairing($0, on: facts.step) }
    var state =
      pairing.map { MacIntroductionState(frame: $0.frame, body: .pairing($0.message)) } ?? page(facts, in: window)
    state.code = SettingsPresenter.pairCode(
      facts.pairCode,
      sharing: window.panel.isSharing,
      problem: facts.problem,
      reopening: !window.panel.canShare
        ? UpdateWords.reopening : window.reopening ? SettingsWords.reopening : nil,
      request: facts.request,
      choice: facts.choice,
      left: facts.left
    )
    state.showsCode = facts.pairCode?.isShown == true
    return state
  }

  // Which step a page is, for the marks at the window's foot; nil for the welcome, which is none. The first after it is
  // at place 1 of the whole list. They are the same whatever this Mac is for: one that only sees others has a
  // permission to turn on too.
  private static func steps(at step: IntroductionStep) -> IntroductionSteps? {
    let steps = IntroductionProgress.mac.dropFirst()
    return steps.firstIndex(of: step)
      .map { place in
        let spoken = MacIntroductionWords.step(place, of: steps.count)
        return IntroductionSteps(present: place, count: steps.count, spoken: spoken)
      }
  }

  /// Whether something went wrong that can be put right on the page, as sharing that couldn't start: no page says it is
  /// ready over that, nor makes going on the thing to do. Echo reopening for it is no end of it yet.
  ///
  /// - Parameter facts: What the introduction alone draws from.
  /// - Returns: Whether something did.
  static func isHeld(_ facts: MacIntroductionFacts) -> Bool {
    SettingsPresenter.shareProblem(facts.problem)?.action != nil
  }

  private static func page(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    var state =
      switch facts.step {
      // The last is iOS's, never among the Mac's pages.
      case .welcome, .find:
        MacIntroductionState(frame: IntroductionPresenter.welcome(line: MacIntroductionWords.welcomeLine))
      case .use: use(facts, in: window)
      case .allow: allow(facts, in: window)
      case .add: add(facts, in: window)
      }
    state.frame.steps = steps(at: facts.step)
    return state
  }

  // While an update hands sharing over a choice would be dropped, so neither can be made, and Continue waits.
  private static func use(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    let canChoose = window.panel.canShare
    return MacIntroductionState(
      frame: IntroductionPresenter.page(
        .use,
        title: MacIntroductionWords.useTitle,
        line: MacIntroductionWords.useLine,
        note: canChoose ? nil : UpdateWords.reopening,
        main: canChoose ? IntroductionPresenter.onward(IntroductionWords.next, ready: true) : nil
      ),
      body: .uses(
        shares: facts.use,
        isEnabled: canChoose,
        share: MacUseState(
          symbol: "macbook.and.iphone",
          line: IntroductionLine(title: SettingLabelWords.shareThisMac, detail: MacIntroductionWords.shareDetail)
        ),
        see: MacUseState(
          symbol: "eye",
          line: IntroductionLine(title: MacIntroductionWords.see, detail: MacIntroductionWords.seeDetail)
        )
      )
    )
  }
}
