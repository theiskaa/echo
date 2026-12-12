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
    private let recorder: MobileShortcutRecorder
    // ⌘Tab, which iPadOS keeps: the recorder takes it, refuses it and waits on.
    private let tab = StubPress(StubKey(.keyboardTab, .command, unmodified: "\t"))
    private let button = StubPress(nil)

    init() throws {
      suite = try TestDefaults()
      recorder = MobileShortcutRecorder(preferences: MobilePreferences(suite.defaults, kind: .iPad))
    }

    // The view, inside the view that catches what it passes on, for `body`, with a window of the test's own the
    // catcher may join; all are let go as it returns.
    private func responder(_ body: (ShortcutResponderView, PressCatcher, UIWindow) throws -> Void) throws {
      try UIWindow.test { window in
        let catcher = PressCatcher()
        let view = ShortcutResponderView(recorder: recorder)
        catcher.addSubview(view)
        try body(view, catcher, window)
      }
    }

    @Test("it takes the keys while the recorder records, and gives them up once it stops")
    func follows() throws {
      try responder { view, catcher, window in
        window.addSubview(catcher)
        #expect(!view.isFirstResponder)
        recorder.toggle()
        view.follow(recording: recorder.isRecording)
        #expect(view.isFirstResponder)
        recorder.stop()
        view.follow(recording: recorder.isRecording)
        #expect(!view.isFirstResponder)
      }
    }

    @Test("joining a window while the recorder records, it takes the keys at once")
    func joins() throws {
      try responder { view, catcher, window in
        recorder.toggle()
        window.addSubview(catcher)
        #expect(view.isFirstResponder)
      }
    }

    @Test("told to take the keys while the recorder doesn't record, it takes none")
    func idle() throws {
      try responder { view, catcher, window in
        window.addSubview(catcher)
        view.follow(recording: true)
        #expect(!view.isFirstResponder)
      }
    }

    @Test("a key typed while recording is the recorder's, down and up, and goes no further")
    func takes() throws {
      try responder { view, catcher, _ in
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
    }

    @Test("while it doesn't record every press goes on, down, up and cancelled")
    func passes() throws {
      try responder { view, catcher, _ in
        view.pressesBegan([tab, button], with: nil)
        view.pressesEnded([tab, button], with: nil)
        view.pressesCancelled([tab, button], with: nil)
        #expect(catcher.began == [[tab, button]])
        #expect(catcher.ended == [[tab, button]])
        #expect(catcher.cancelled == [[tab, button]])
        #expect(recorder.last == nil)
      }
    }

    @Test("a press that is no key's goes on while recording too, without the keys that came with it")
    func passesOthers() throws {
      try responder { view, catcher, _ in
        recorder.toggle()
        view.pressesBegan([tab, button], with: nil)
        view.pressesEnded([tab, button], with: nil)
        view.pressesCancelled([tab, button], with: nil)
        #expect(catcher.began == [[button]])
        #expect(catcher.ended == [[button]])
        #expect(catcher.cancelled == [[button]])
      }
    }
  }
#endif
