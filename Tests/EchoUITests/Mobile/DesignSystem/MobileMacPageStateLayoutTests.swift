import CoreGraphics
import Testing

@testable import EchoUI

struct MobileMacPageStateLayoutTests {
  // A phone's room held sideways, inside its safe area.
  private static let sideways: CGFloat = 750

  // A Mac's page with nothing but the Mac and its button.
  private var bare: MobileMacPageState {
    var page = PreviewStates.mobilePage
    page.facts = nil
    page.links = nil
    return page
  }

  private func beside(_ page: MobileMacPageState) -> Bool {
    page.standsBeside(lowRoom: true, width: Self.sideways, largeText: false)
  }

  @Test("in a low room a Mac's page stands the Mac beside its steps, this device's name, the way to it, or its facts")
  func besideInALowRoom() {
    var steps = bare
    steps.steps = PreviewStates.mobileNotSharingPage.steps
    var away = bare
    away.away = PreviewStates.awayNote
    var facts = bare
    facts.facts = PreviewStates.mobilePage.facts
    var links = bare
    links.links = PreviewStates.mobilePage.links
    #expect(!PreviewStates.mobileNotSharingPage.steps.isEmpty)
    #expect(PreviewStates.mobilePage.facts != nil)
    #expect(PreviewStates.mobilePage.links != nil)
    #expect(beside(steps))
    #expect(beside(PreviewStates.mobileUnpairedPage))
    #expect(beside(away))
    #expect(beside(facts))
    #expect(beside(links))
  }

  @Test("with only the Mac and its button, the page stands one over the other")
  func bareStandsStacked() {
    #expect(!beside(bare))
  }

  @Test(
    "in a tall room, a room narrower than a phone's held sideways, or at a large text size, one stands over the other"
  )
  func stackedOtherwise() {
    let page = PreviewStates.mobilePage
    #expect(!page.standsBeside(lowRoom: false, width: Self.sideways, largeText: false))
    #expect(!page.standsBeside(lowRoom: true, width: HomeLayout.emptyWideRoom - 1, largeText: false))
    #expect(page.standsBeside(lowRoom: true, width: HomeLayout.emptyWideRoom, largeText: false))
    #expect(!page.standsBeside(lowRoom: true, width: Self.sideways, largeText: true))
  }

  @Test("the button stands with this device's name until it first pairs, and under the Mac once it has")
  func buttonWithTheName() {
    #expect(PreviewStates.mobileUnpairedPage.actsInWideColumn)
    #expect(!PreviewStates.mobilePage.actsInWideColumn)
  }

  @Test("the card that warns of a different key stands first in the wide column, whose height a phone's foot leaves")
  func otherKeyInTheWideColumn() {
    var page = PreviewStates.mobilePage
    page.otherKey = PreviewStates.otherKeyNote
    #expect(page.actsInWideColumn)
    page.facts = nil
    page.links = nil
    #expect(beside(page))
  }
}
