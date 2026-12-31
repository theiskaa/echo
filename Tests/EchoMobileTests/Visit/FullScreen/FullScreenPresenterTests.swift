import Testing

@testable import EchoMobile
@testable import EchoUI

struct FullScreenPresenterTests {
  private static let places = FullScreenChoice.sides
  private static let keys = KeyRowState(caps: [], left: [], middle: [], right: [])
  private static let talk = TalkState(placeholder: "", hint: "", type: "", typeAndReturn: "", discard: "", fix: "")

  @Test(
    "the tools stand under the way out at the side the person chose, their keys across, and both come together",
    arguments: places
  )
  func sides(tools: StageStand.Side) throws {
    for isOut in [false, true] {
      let state = try #require(FullScreenPresenter.state(facts(tools, isOut: isOut), keys: Self.keys, watches: false))
      #expect(state[tools] == FullScreenSidesState.Side(.tools, isOut: isOut))
      #expect(state[tools.across] == FullScreenSidesState.Side(.keys, isOut: isOut))
      #expect(state[tools]?.exits == true && state[tools.across]?.exits == false)
    }
  }

  @Test("while the person only watches, the tools' side brings Take Control, or with none to take the way out alone")
  func watching() {
    for (watches, content) in [(true, FullScreenSidesState.Content.ways), (false, .exit)] {
      let state = FullScreenPresenter.state(facts(), keys: nil, watches: watches)
      #expect(state?.trailing?.content == content && state?.trailing?.exits == true && state?.leading == nil)
    }
  }

  @Test("a talk's card stands alone where the person left it, with no side, handle or tip, and no finger slides any in")
  func talking() throws {
    var keys = Self.keys
    keys.talk = Self.talk
    keys.tip = TalkPresenter.readyTip
    for place in [TalkPlace(), TalkPlace(x: 1, y: 0, width: 360, height: 180)] {
      var facts = facts(isOut: true)
      facts.choice.talk = place
      let state = try #require(FullScreenPresenter.state(facts, keys: keys, watches: false))
      #expect(state.talk?.place == place && !state.isOut && state.handle == nil && state.note == nil)
      #expect(FullScreenPresenter.swipe(facts, talks: true) == nil)
    }
  }

  @Test("the note that says how it works waits while the person talks or has the keys' card, panel or tip open")
  func teachingWaits() {
    var facts = facts(isOut: true)
    facts.screen.enter(teaches: true)
    let how = FullScreenPresenter.state(facts, keys: Self.keys, watches: false)?.note
    #expect(how?.act == .fullScreen(.understood))
    let opens: [(inout KeyRowState) -> Void] = [
      { $0.talk = Self.talk },
      { $0.windows = PreviewStates.windowCard },
      { $0.panel = PreviewStates.keyRowCommands.panel },
      { $0.tip = TalkPresenter.readyTip },
    ]
    for open in opens {
      var keys = Self.keys
      open(&keys)
      #expect(keys.isOpen && FullScreenPresenter.state(facts, keys: keys, watches: false)?.note != how)
    }
  }

  @Test("one handle stands, at the side the person chose, or none where they hid it")
  func handle() {
    for place in FullScreenHandlePlace.allCases {
      var facts = facts()
      facts.choice.handle = place
      for keys in [nil, Self.keys] {
        #expect(FullScreenPresenter.state(facts, keys: keys, watches: true)?.handle?.side == place.side)
      }
    }
  }

  @Test("a finger at a side brings both while they are away and sends them out again, but not over Echo's keyboard")
  func swipes() {
    #expect(FullScreenPresenter.swipe(nil, talks: false) == nil)
    #expect(FullScreenPresenter.swipe(facts(), talks: false) == .brings)
    #expect(FullScreenPresenter.swipe(facts(isOut: true), talks: false) == .sendsAway)
    var typing = facts()
    typing.screen.types(true)
    #expect(FullScreenPresenter.swipe(typing, talks: false) == nil)
    let state = FullScreenPresenter.state(typing, keys: Self.keys, watches: false)
    #expect(state?.trailing == FullScreenSidesState.Side(.exit, isOut: true) && state?.leading == nil)
  }

  private func facts(_ tools: StageStand.Side = .trailing, isOut: Bool = false) -> FullScreenFacts {
    var screen = FullScreen()
    screen.enter(teaches: false)
    screen.slid(isOut: isOut)
    var choice = FullScreenChoice()
    choice.tools = tools
    return FullScreenFacts(screen: screen, choice: choice)
  }
}
