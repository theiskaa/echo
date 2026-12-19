import EchoFront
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
    let always = [GestureWords.notOnGlass, GestureWords.shortcuts, GestureWords.zoom, GestureWords.keys("⌘/")]
    #expect(neither == always)
  }

  @Test("Help › Gestures says where keys go with the control shortcut the person chose")
  func keysNote() {
    let shortcut = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    let notes = GestureListPresenter.state(KeyboardChoice(shortcut: shortcut)).notes
    #expect(notes.contains(GestureWords.keys("⌃⌘`")))
  }

  @Test("Help › Gestures lists both drags, the hold's and the tap's, with the moment a lift leaves to come back")
  func bothDrags() {
    let lines = GestureListPresenter.state(KeyboardChoice()).lines
    let words = lines.map(\.words)
    #expect(words.contains(GestureWords.hold))
    #expect(words.contains(GestureWords.tapDrag))
    #expect(GestureWords.tapDrag.contains("Lift and touch again within a moment"))
  }

  @Test("Help › Gestures says the picture is the pad on iPhone and a sideways iPad, and places on an upright one")
  func pictureByDevice() {
    let lines = GestureListPresenter.state(KeyboardChoice()).lines
    let words = lines.map(\.words)
    #expect(words.contains(GestureWords.trackpad))
    #expect(GestureWords.trackpad.contains("On iPhone, and on iPad held sideways, the picture works like the pad"))
    #expect(GestureWords.trackpad.contains("on an upright iPad, a touch on the picture puts the pointer there"))
  }
}
