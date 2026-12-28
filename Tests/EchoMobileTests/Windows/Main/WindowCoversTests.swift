import Testing

@testable import EchoMobile

struct WindowCoversTests {
  private typealias Part = WritableKeyPath<WindowCovers, Bool>

  // The parts that make `answer` true, each up alone.
  private static func parts(where answer: (WindowCovers) -> Bool) -> [Part] {
    let parts: [Part] = [
      \.introduction, \.settings, \.naming, \.gestures, \.scan, \.picker, \.saving, \.actions, \.actionsHold,
    ]
    return parts.filter { answer(up($0)) }
  }

  // Only `part` up; nothing with none.
  private static func up(_ part: Part? = nil) -> WindowCovers {
    var covers = WindowCovers(
      introduction: false,
      settings: false,
      naming: false,
      gestures: false,
      scan: false,
      picker: false,
      saving: false,
      actions: false,
      actionsHold: false
    )
    if let part {
      covers[keyPath: part] = true
    }
    return covers
  }

  @Test("the home's card and the introduction's page rest under Settings, Gestures and the sheet for adding a Mac")
  func sheets() {
    #expect(Self.parts(where: \.isUnderSheet) == [\.settings, \.gestures, \.scan])
  }

  @Test("Look Again counts everything over the window but the sheet for adding a Mac and Actions, where it shows")
  func window() {
    let over: [Part] = [\.introduction, \.settings, \.naming, \.gestures, \.picker, \.saving]
    #expect(Self.parts(where: \.coversWindow) == over)
  }

  @Test("the picture's size keeps its keys behind Actions alone, and Actions opens behind nothing, itself included")
  func opening() {
    #expect(Self.parts(where: \.isClear) == [\.actions, \.actionsHold])
    #expect(Self.parts(where: \.mayOpen) == [\.actionsHold])
    #expect(Self.up().mayOpen)
  }

  @Test("a sheet covers the picture, and so does Actions until it is gone, but for its own rows and the keys row")
  func picture() {
    #expect(Self.parts { $0.coversPicture() } == [\.settings, \.gestures, \.scan, \.actionsHold])
    #expect(Self.parts { $0.coversPicture(actions: false) } == [\.settings, \.gestures, \.scan])
  }

  @Test("nothing goes to the Mac under what covers the picture, nor under the card of what the device saves")
  func input() {
    #expect(Self.parts(where: \.coversInput) == [\.settings, \.gestures, \.scan, \.saving, \.actionsHold])
  }

  @Test("the menu bar's items for the visit rest behind a picker and the card of what the device saves")
  func menu() {
    #expect(Self.parts(where: \.restsMenu) == [\.picker, \.saving])
    #expect(Self.parts { !$0.addsMac } == [\.scan, \.picker])
  }
}
