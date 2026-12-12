import Testing

@testable import EchoMobile

struct GestureListPresenterTests {
  @Test("Help › Gestures names the trackpad's swipe key and ⌥Tab only as the person's keyboard choices have them")
  func keyboardNotes() {
    let standard = GestureListPresenter.state(KeyboardChoice()).notes
    #expect(standard.contains(GestureWords.trackpadSwipes("⌃")))
    #expect(standard.contains(GestureWords.switchApps))
    let option = GestureListPresenter.state(KeyboardChoice(swipeKey: .option)).notes
    #expect(option.contains(GestureWords.trackpadSwipes("⌥")))
    let neither = GestureListPresenter.state(KeyboardChoice(remaps: false, swipeKey: .off)).notes
    #expect(neither == [GestureWords.notOnGlass, GestureWords.shortcuts, GestureWords.zoom])
  }
}
