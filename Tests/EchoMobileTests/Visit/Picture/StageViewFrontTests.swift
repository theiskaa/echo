#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  /// The stage lets go of the Mac as it leaves the front by the system's own signals: its window giving the key to
  /// another, as a sheet's does, and its scene no longer looking frontmost, as when another app beside it is in front;
  /// once, however many of them come together, and control goes on.
  @MainActor
  struct StageViewFrontTests {
    private let room = CGSize(width: 402, height: 700)
    private let studio = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 2880,
      pixelHeight: 1800,
      pointWidth: 1440,
      pointHeight: 900
    )

    @Test("the scene no longer looking frontmost lets go of the Mac once, and control goes on")
    func notFrontmost() throws {
      try controlled { window, _, pane, sent in
        window.traitOverrides.activeAppearance = .inactive
        window.updateTraitsIfNeeded()
        window.layoutIfNeeded()
        #expect(sent.all.filter(\.isLetGo).count == 1)
        #expect(pane.input.controlling)
      }
    }

    @Test("a window of its own scene taking the key, then the scene no longer looking frontmost, lets go once")
    func keyThenFrontmost() throws {
      try controlled { window, sheet, pane, sent in
        sheet.makeKeyAndVisible()
        window.traitOverrides.activeAppearance = .inactive
        window.updateTraitsIfNeeded()
        window.layoutIfNeeded()
        #expect(sent.all.filter(\.isLetGo).count == 1)
        #expect(pane.input.controlling)
      }
    }

    @Test("coming back to the front and leaving it again lets go once more")
    func againAfterComingBack() throws {
      try controlled { window, sheet, _, sent in
        sheet.makeKeyAndVisible()
        window.makeKey()
        sheet.makeKey()
        #expect(sent.all.filter(\.isLetGo).count == 2)
      }
    }

    // Runs `body` with Studio controlled on a stage in the key window of the test's own, a second window of the same
    // scene, hidden, standing for a sheet's, and what the stage sends kept.
    private func controlled(_ body: (UIWindow, UIWindow, StagePane, Recorder<InputMessage>) throws -> Void) throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.activeChanged(true)
        pane.room(PictureRoom(whole: room))
        pane.show(display: studio)
        pane.draw(.studio(.controlling))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.makeKeyAndVisible()
        let sheet = UIWindow(windowScene: try #require(window.windowScene))
        defer {
          sheet.isHidden = true
          window.isHidden = true
        }
        stage.update()
        stage.layoutIfNeeded()
        try #require(pane.input.controlling)
        try #require(sent.all.filter(\.isLetGo).isEmpty)
        try body(window, sheet, pane, sent)
      }
    }
  }
#endif
