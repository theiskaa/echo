#if os(iOS)
  import EchoFront
  import EchoTestSupport
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct ShortcutResponderViewTests {
    private let suite: TestDefaults
    private let catcher = PressCatcher()
    private let recorder: MobileShortcutRecorder
    private let view: ShortcutResponderView
    // ⌘Tab, which iPadOS keeps: the recorder takes it, refuses it and waits on.
    private let tab = StubPress(StubKey(.keyboardTab, .command, unmodified: "\t"))
    private let button = StubPress(nil)

    init() throws {
      suite = try TestDefaults()
      recorder = MobileShortcutRecorder(preferences: MobilePreferences(suite.defaults, kind: .iPad))
      view = ShortcutResponderView(recorder: recorder)
      catcher.addSubview(view)
    }

    // The view joins the tests' window, inside the view that catches what it passes on. Within a test, not before,
    // as the window is each test's only while it runs.
    private func join() throws {
      try UIWindow.test()
        .addSubview(catcher)
    }

    @Test("it takes the keys while the recorder records, and gives them up once it stops")
    func follows() throws {
      try join()
      #expect(!view.isFirstResponder)
      recorder.toggle()
      view.follow(recording: recorder.isRecording)
      #expect(view.isFirstResponder)
      recorder.stop()
      view.follow(recording: recorder.isRecording)
      #expect(!view.isFirstResponder)
    }

    @Test("joining a window while the recorder records, it takes the keys at once")
    func joins() throws {
      recorder.toggle()
      try join()
      #expect(view.isFirstResponder)
    }

    @Test("told to take the keys while the recorder doesn't record, it takes none")
    func idle() throws {
      try join()
      view.follow(recording: true)
      #expect(!view.isFirstResponder)
    }

    @Test("a key typed while recording is the recorder's, down and up, and goes no further")
    func takes() {
      recorder.toggle()
      view.pressesBegan([tab], with: nil)
      let kept = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
      #expect(recorder.last == .refused(kept, .systemKeeps))
      view.pressesEnded([tab], with: nil)
      view.pressesCancelled([tab], with: nil)
      #expect(catcher.began.isEmpty)
      #expect(catcher.ended.isEmpty)
      #expect(catcher.cancelled.isEmpty)
    }

    @Test("while it doesn't record every press goes on, down, up and cancelled")
    func passes() {
      view.pressesBegan([tab, button], with: nil)
      view.pressesEnded([tab, button], with: nil)
      view.pressesCancelled([tab, button], with: nil)
      #expect(catcher.began == [[tab, button]])
      #expect(catcher.ended == [[tab, button]])
      #expect(catcher.cancelled == [[tab, button]])
      #expect(recorder.last == nil)
    }

    @Test("a press that is no key's goes on while recording too, without the keys that came with it")
    func passesOthers() {
      recorder.toggle()
      view.pressesBegan([tab, button], with: nil)
      view.pressesEnded([tab, button], with: nil)
      view.pressesCancelled([tab, button], with: nil)
      #expect(catcher.began == [[button]])
      #expect(catcher.ended == [[button]])
      #expect(catcher.cancelled == [[button]])
    }
  }
#endif
