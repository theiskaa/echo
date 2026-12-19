import EchoWire
import Testing

@testable import EchoFront

struct ShortcutRecordingTests {
  private let chosen = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])

  @Test("a refused key is noted and it waits on; a shortcut that can take control stops it, to be kept")
  func keeps() {
    var recording = ShortcutRecording()
    recording.start()
    let refused = ShortcutTyped.refused(chosen, .echoUses)
    #expect(recording.typed(refused) == nil)
    #expect(recording.isRecording)
    #expect(recording.last == refused)
    #expect(recording.typed(.kept(chosen)) == chosen)
    #expect(!recording.isRecording)
    #expect(recording.last == nil)
  }

  @Test("Esc alone stops it with nothing to keep")
  func escapeStops() {
    var recording = ShortcutRecording()
    recording.start()
    #expect(recording.typed(.stop) == nil)
    #expect(!recording.isRecording)
  }
}
