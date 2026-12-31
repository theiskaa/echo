import EchoUI
import Testing

@testable import EchoMobile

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
    for edge in TalkEdge.allCases {
      var facts = facts(isOut: true)
      facts.choice.talk = edge
      let state = try #require(FullScreenPresenter.state(facts, keys: keys, watches: false))
      #expect(state.talk?.edge == edge && !state.isOut && state.handle == nil && state.note == nil)
      #expect(FullScreenPresenter.swipe(facts, talks: true) == nil)
    }
  }

  @Test("the talk's card says how to send the words until the person has a few times")
  func talkTells() {
    var keys = Self.keys
    keys.talk = Self.talk
    var facts = facts()
    for _ in 0..<FullScreenChoice.talksTold {
      #expect(FullScreenPresenter.state(facts, keys: keys, watches: false)?.talk?.tells == true)
      facts.choice.sentTalk()
    }
    #expect(FullScreenPresenter.state(facts, keys: keys, watches: false)?.talk?.tells == false)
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
