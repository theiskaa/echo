import Testing

@testable import EchoUI

struct MobileStageStateTests {
  @Test("the welcome, a Mac's page and Add a Device are pages of lists, and a visit is not")
  func listPages() {
    #expect(MobileStageState.welcome.isListPage)
    #expect(MobileStageState.mac(PreviewStates.mobilePage).isListPage)
    #expect(MobileStageState.add(PreviewStates.addMacFound).isListPage)
    #expect(MobileStageState.ground.isListPage)
    #expect(!MobileStageState.picture.isListPage)
    #expect(!MobileStageState.connecting(PreviewStates.connecting).isListPage)
    #expect(!MobileStageState.message(PreviewStates.ended).isListPage)
  }

  @Test("connecting and a message are one note, which says what each says; no other page is a note")
  func oneNote() {
    #expect(MobileStageState.connecting(PreviewStates.connecting).note == PreviewStates.connecting)
    #expect(MobileStageState.message(PreviewStates.cantReach).note == PreviewStates.cantReach)
    #expect(MobileStageState.mac(PreviewStates.mobilePage).note == nil)
    #expect(MobileStageState.add(PreviewStates.addMacFound).note == nil)
    #expect(MobileStageState.picture.note == nil)
    #expect(MobileStageState.ground.note == nil)
    #expect(MobileStageState.welcome.note == nil)
  }
}
