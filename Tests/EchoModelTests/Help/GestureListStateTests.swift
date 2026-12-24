import EchoModel
import Testing

struct GestureListStateTests {
  private func list(opensOnTouch: Bool) -> GestureListState {
    GestureListState(
      title: "Gestures",
      close: "Close",
      trackpad: GestureWayState(name: "Trackpad", groups: [], notes: []),
      touch: GestureWayState(name: "Touch", groups: [], notes: []),
      opensOnTouch: opensOnTouch
    )
  }

  @Test("the list shows the way it opens on until the person chooses, and then the one they chose")
  func chosenWay() {
    let onTrackpad = list(opensOnTouch: false)
    let onTouch = list(opensOnTouch: true)
    #expect(onTrackpad.way(touch: nil) == onTrackpad.trackpad)
    #expect(onTouch.way(touch: nil) == onTouch.touch)
    #expect(onTouch.showsTouch(nil))
    #expect(onTouch.way(touch: false) == onTouch.trackpad)
    #expect(onTrackpad.way(touch: true) == onTrackpad.touch)
    #expect(!onTouch.showsTouch(false))
  }
}
