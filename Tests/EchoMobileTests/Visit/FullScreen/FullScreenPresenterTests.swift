import EchoUI
import Testing

@testable import EchoMobile

struct FullScreenPresenterTests {
  // Every pair of choices the person can make.
  private static let choices = FullScreenBrings.allCases.flatMap { leading in
    FullScreenBrings.allCases.filter { $0 != leading }
      .map { FullScreenChoice(leading: leading, trailing: $0) }
  }

  private static let keys = KeyRowState(caps: [], left: [], middle: [], right: [])
  private static let talk = TalkState(placeholder: "", hint: "", type: "", typeAndReturn: "", discard: "", fix: "")

  @Test("whatever each side brings, something a finger brings in has the way out", arguments: choices)
  func wayOut(choice: FullScreenChoice) {
    for keys in [nil, Self.keys] {
      let facts = facts(choice)
      let swipes = FullScreenPresenter.swipes(facts, controls: keys != nil, talks: false)
      let reached = [StageStand.Side.leading, .trailing].contains { side in
        switch swipes[side] {
        case nil: false
        case .slides: FullScreenPresenter.state(facts, keys: keys, watches: true)?[side]?.exits == true
        case .acts: exitsOnce(choice[side], choice) && exitsAnyway(side, choice)
        }
      }
      #expect(reached)
    }
  }

  // Whether the way out is in reach though what a side does as a finger comes in never came, as a keyboard that takes
  // no room or a talk that may not hear: on it, or on the other side.
  private func exitsAnyway(_ side: StageStand.Side, _ choice: FullScreenChoice) -> Bool {
    var facts = facts(choice)
    facts.screen.slid(side, isOut: true)
    let state = FullScreenPresenter.state(facts, keys: Self.keys, watches: false)
    let slides = choice.side(of: .tools) ?? choice.side(of: .keys)
    return state?[side]?.exits == true || slides.flatMap { state?[$0]?.exits } == true
  }

  @Test("while the person only watches, the sides bring Take Control, or with none to take the way out alone")
  func watching() {
    let watched = FullScreenPresenter.state(facts(FullScreenChoice()), keys: nil, watches: true)
    #expect(watched?.leading?.content == .ways && watched?.trailing?.content == .ways)
    let kept = FullScreenPresenter.state(facts(FullScreenChoice()), keys: nil, watches: false)
    #expect(kept?.leading?.content == .exit && kept?.trailing?.content == .exit)
  }

  @Test("a talk's keys stand until it ends, and no finger slides them out")
  func talking() throws {
    var keys = Self.keys
    keys.talk = Self.talk
    let facts = facts(FullScreenChoice())
    let state = try #require(FullScreenPresenter.state(facts, keys: keys, watches: false))
    #expect(state.trailing?.isOut == true && state.leading == nil)
    #expect(FullScreenPresenter.swipes(facts, controls: true, talks: true) == FullScreenSwipes())
  }

  @Test("a handle stands wherever a finger brings something in, unless the person hides them", arguments: choices)
  func handles(choice: FullScreenChoice) {
    var hidden = choice
    hidden.handles = false
    for keys in [nil, Self.keys] {
      let swipes = FullScreenPresenter.swipes(facts(choice), controls: keys != nil, talks: false)
      let handles = FullScreenPresenter.state(facts(choice), keys: keys, watches: true)?.handles
      for side in [StageStand.Side.leading, .trailing] {
        #expect((handles?[side] != nil) == (swipes[side] != nil))
      }
      #expect(FullScreenPresenter.state(facts(hidden), keys: keys, watches: true)?.handles.isEmpty == true)
    }
  }

  // Whether what a side does as a finger comes in, its keyboard up or its talk begun, brings the way out with it.
  private func exitsOnce(_ brings: FullScreenBrings, _ choice: FullScreenChoice) -> Bool {
    var (facts, keys) = (facts(choice), Self.keys)
    if brings == .keyboard {
      facts.screen.types(true)
    } else {
      keys.talk = Self.talk
    }
    let state = FullScreenPresenter.state(facts, keys: keys, watches: false)
    return [state?.leading, state?.trailing]
      .compactMap(\.self)
      .contains { $0.isOut && $0.exits }
  }

  private func facts(_ choice: FullScreenChoice) -> FullScreenFacts {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.clear()
    return FullScreenFacts(screen: screen, choice: choice)
  }
}
