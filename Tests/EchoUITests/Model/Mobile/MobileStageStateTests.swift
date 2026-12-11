import Testing

@testable import EchoUI

struct MobileStageStateTests {
  @Test("a Mac's page and Add a Mac are pages of lists, and a visit is not")
  func listPages() {
    #expect(MobileStageState.mac(PreviewStates.sharingPage, naming: nil, away: nil).isListPage)
    #expect(MobileStageState.add(PreviewStates.addMacFound).isListPage)
    #expect(MobileStageState.ground.isListPage)
    #expect(!MobileStageState.picture.isListPage)
    #expect(!MobileStageState.connecting(PreviewStates.connecting).isListPage)
    #expect(!MobileStageState.message(PreviewStates.ended).isListPage)
  }
}
