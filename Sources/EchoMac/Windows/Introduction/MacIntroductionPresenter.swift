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

  /// Where a page stands among those of a Mac used so, which the marks at the window's foot show.
  ///
  /// - Parameters:
  ///   - step: The page.
  ///   - shares: Whether this Mac is shared: only then are its permissions a step.
  /// - Returns: Which step it is; nil for a page that is none, as the welcome.
  static func steps(at step: IntroductionStep, shares: Bool) -> IntroductionSteps? {
    let steps: [IntroductionStep] = shares ? [.use, .allow, .add] : [.use, .add]
    return steps.firstIndex(of: step)
      .map { place in
        IntroductionSteps(
          present: place + 1,
          count: steps.count,
          spoken: MacIntroductionWords.step(place + 1, of: steps.count)
        )
      }
  }

  private static func page(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    var state =
      switch facts.step {
      // The last two are iOS's, never among the Mac's pages.
      case .welcome, .onMac, .find: welcome
      case .use: use(facts, in: window)
      case .allow: allow(facts, in: window)
      case .add: add(facts, in: window)
      }
    // The page that asks what this Mac is for goes by what is picked there now.
    state.frame.steps = steps(at: facts.step, shares: facts.step == .use ? facts.use : facts.shares)
    return state
  }

  private static var welcome: MacIntroductionState {
    var frame = IntroductionPresenter.welcome(line: MacIntroductionWords.welcomeLine)
    frame.title = MacIntroductionWords.welcome
    frame.quiet?.title = IntroductionWords.notNow
    return MacIntroductionState(frame: frame)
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
        share: IntroductionLine(
          title: SettingLabelWords.shareThisMac,
          detail: MacIntroductionWords.shareDetail
        ),
        see: IntroductionLine(title: MacIntroductionWords.see, detail: MacIntroductionWords.seeDetail)
      )
    )
  }
}
