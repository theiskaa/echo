import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct GestureListPresenterTests {
  private func list(
    _ keyboard: KeyboardChoice = KeyboardChoice(),
    inUse: TouchMode = .trackpad,
    here: Here = .iPhone
  ) -> GestureListState {
    GestureListPresenter.state(keyboard, inUse: inUse, here: here)
  }

  @Test("Help › Gestures names the trackpad's swipe key and ⌥Tab only as the person's keyboard choices have them")
  func keyboardNotes() {
    let standard = list().trackpad.notes
    #expect(standard.contains(GestureWords.trackpadSwipes("⌃")))
    #expect(standard.contains(GestureWords.switchApps))
    let option = list(KeyboardChoice(swipeKey: .option)).touch.notes
    #expect(option.contains(GestureWords.trackpadSwipes("⌥")))
    let neither = list(KeyboardChoice(remaps: false, swipeKey: .off))
    let always = [
      GestureWords.talk, GestureWords.talkSize, GestureWords.find, GestureWords.notOnGlass, GestureWords.shortcuts,
      GestureWords.zoom, GestureWords.keys("⌘/"),
    ]
    #expect(neither.touch.notes == [GestureWords.twoFingerRightClick] + always)
    let pad = [GestureWords.padPicture(.iPhone), GestureWords.cornerRightClick, GestureWords.tapDrag]
    #expect(neither.trackpad.notes == pad + always)
  }

  @Test("Help › Gestures says where keys go with the control shortcut the person chose, under either way of pointing")
  func keysNote() {
    let shortcut = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    let list = list(KeyboardChoice(shortcut: shortcut))
    #expect(list.trackpad.notes.contains(GestureWords.keys("⌃⌘`")))
    #expect(list.touch.notes.contains(GestureWords.keys("⌃⌘`")))
  }

  @Test("each way of pointing lists its own gestures alone, and only Trackpad's has the way to the lesson")
  func eachWayItsOwn() throws {
    let list = list()
    #expect(list.trackpad.groups.map(\.title) == ["On the pad", "On the screen", "In full screen"])
    #expect(list.touch.groups.map(\.title) == ["With one finger", "With more fingers", "In full screen"])
    let pad = try #require(list.trackpad.groups.first).rows
    let finger = try #require(list.touch.groups.first).rows
    #expect(pad.first == GestureGroupState.Row(want: "Move", fingers: "Slide"))
    #expect(pad.contains(.init(want: "Right Click", fingers: "Tap with two fingers")))
    #expect(pad.contains(.init(want: "Scroll", fingers: "Slide two fingers")))
    #expect(!finger.contains { $0.want == "Move" })
    #expect(finger.contains(.init(want: "Right Click", fingers: "Touch and hold, then lift")))
    #expect(finger.contains(.init(want: "Scroll", fingers: "Slide")))
    #expect(list.trackpad.lesson?.again == "Play the Trackpad Lesson")
    #expect(list.touch.lesson == nil)
  }

  @Test("two fingers move a zoomed picture only in Touch's gestures, where they scroll nothing")
  func movingThePicture() throws {
    let list = list()
    let moves = GestureGroupState.Row(want: "Move a Zoomed Picture", fingers: "Slide two fingers")
    let more = try #require(list.touch.groups[1...].first).rows
    let screen = try #require(list.trackpad.groups[1...].first).rows
    #expect(more.first == moves)
    #expect(list.trackpad.groups.allSatisfy { !$0.rows.contains(moves) })
    #expect(Array(more.dropFirst()) == screen)
  }

  @Test("either way of pointing has the same gestures of two and three fingers, each with what the fingers do")
  func moreFingers() throws {
    let rows = try #require(list().trackpad.groups[1...].first).rows
    let said = rows.map { "\($0.want): \($0.fingers)" }
    #expect(
      said == [
        "Zoom: Pinch",
        "Look Up a Word: Tap with three fingers",
        "Switch Desktops: Three fingers sideways",
        "Mission Control: Three fingers up",
        "App’s Windows: Three fingers down",
        "Notification Center: Two fingers from the picture’s right edge",
      ]
    )
  }

  @Test("full screen's gestures say how both sides come, by the handle too while one stands, and how they go away")
  func fullScreen() throws {
    var choice = FullScreenChoice()
    choice.handle = .hidden
    choice.goes = .slide
    let list = GestureListPresenter.state(KeyboardChoice(), fullScreen: choice, here: .iPhone)
    let rows = try #require(list.touch.groups.last).rows
    let said = rows.map { "\($0.want): \($0.fingers)" }
    #expect(
      said == [
        "Show Controls: One finger in from either side",
        "Put Them Away: One finger from beside them back out",
        "Exit Full Screen: Pinch in, or tap the round button at the side",
      ]
    )
  }

  @Test("Trackpad's gestures list the hold's drag, and the tap's at their end, with the moment a lift leaves")
  func bothDrags() {
    let trackpad = list().trackpad
    #expect(trackpad.groups.first?.rows.contains(.init(want: "Drag", fingers: "Touch and hold, then move")) == true)
    #expect(trackpad.notes.contains(GestureWords.tapDrag))
    #expect(GestureWords.tapDrag.contains("Lift and touch again within a moment"))
  }

  @Test("with Dragging set to drop on a tap, Trackpad's gestures say a drag is held until a tap, not for a moment")
  func lockedDrag() {
    let notes = GestureListPresenter.state(KeyboardChoice(), dragLock: true, here: .iPhone).trackpad.notes
    #expect(notes.contains("To drag farther, lift and touch again. What you drag is held until you tap."))
    #expect(!notes.contains(GestureWords.tapDrag))
  }

  @Test("Trackpad's gestures say the picture is the pad too on an iPhone, and on an iPad only held sideways")
  func pictureByDevice() {
    let phone = "The picture works like the pad too, but two fingers there scroll what is under them."
    #expect(list().trackpad.notes.first == phone)
    let iPad = list(here: .iPad)
    let sideways = "Held sideways, the picture works like the pad too."
    let upright = "Upright, a touch on the picture puts the pointer there."
    let two = "Two fingers on the picture scroll what is under them."
    #expect(iPad.trackpad.notes.first == "\(sideways) \(upright) \(two)")
    #expect(!iPad.touch.notes.contains(GestureWords.padPicture(.iPad)))
  }

  @Test("Help › Gestures opens on the way of pointing in use")
  func opensOnTheWayInUse() {
    #expect(!list(inUse: .trackpad).opensOnTouch)
    #expect(list(inUse: .touch).opensOnTouch)
  }
}
