#if DEBUG && os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoUI
  import EchoViewer
  import EchoWire

  /// A debug build's live stage over a sample's stand-in picture, launched with `-stage touch` or `-stage trackpad`:
  /// its pane controls a Studio that isn't there, its layer clear, so the stand-in shows through it, and fingers on it
  /// point as asked. What kind of message it would send, never what it carries, and the scale a pinch would pick go to
  /// the stage's log instead. Its clipboard holds nothing. What fingers do, the drawn pointer and the loupe can then be
  /// looked at on a device or a simulator with no Mac to open.
  @MainActor
  enum StageSample {
    // Studio's display, as the samples' stand-in picture has its shape.
    private static let studio = CGSize(width: 2880, height: 1800)

    /// The pane, controlling Studio.
    ///
    /// - Parameters:
    ///   - pointing: How fingers point on it.
    ///   - shape: The size in pixels of Studio's display; nil for the samples' own.
    ///   - device: The kind of device it runs on.
    /// - Returns: The pane.
    static func pane(pointing: TouchMode, shape: CGSize?, device: DeviceKind) -> StagePane {
      let pixels = shape ?? studio
      let display = DisplayInfo(
        id: 1,
        name: "",
        pixelWidth: UInt32(pixels.width),
        pixelHeight: UInt32(pixels.height),
        pointWidth: UInt32(pixels.width / 2),
        pointHeight: UInt32(pixels.height / 2)
      )
      let clipboard = MobileClipboard(.empty)
      let pane = StagePane(clipboard: clipboard, choice: { KeyboardChoice() }, clock: ContinuousClock())
      pane.picked = { pointing }
      pane.metalLayer.backgroundColor = nil
      pane.events = StageEvents(
        resized: { _ in },
        scale: { scale in
          Log.stage.notice("Would show the picture at \(String(describing: scale), privacy: .public)")
        },
        toggle: {},
        watchingInput: {},
        uncover: {},
        cutOff: { _, _ in }
      )
      pane.begin(
        VisitInput(clipboard: clipboard.reader()) { message in
          Log.stage.notice("Would send \(kind(of: message), privacy: .public)")
        }
      )
      pane.show(display: display)
      pane.input.activeChanged(true)
      pane.draw(chrome(showing: display, device: device))
      // The way fingers point is the launch's, set here rather than worked out from the room.
      pane.pick(pointing)
      return pane
    }

    // Studio's visit from this device once its picture has drawn, controlling.
    private static func chrome(showing display: DisplayInfo, device: DeviceKind) -> ViewerChromeState {
      var watching = Watching(name: "Studio")
      watching.display = display
      watching.pictureShown = true
      return ViewerPresenter.chrome(
        macs: VisitMacs(
          own: "Studio",
          id: "studio",
          thisDevice: device.defaultName,
          looks: MacLooks(),
          here: device.here
        ),
        phase: .connected(watching),
        mode: .controlling,
        scale: .fit,
        showsStats: false,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: ControlShortcut.standard.capped,
        keysCapped: ControlShortcut.standard.capped
      )
    }

    // What kind of message it is, never what it carries; a system action by its name, which carries nothing.
    private static func kind(of message: InputMessage) -> String {
      switch message {
      case .pointer: "a pointer move"
      case .click: "a click"
      case .scroll: "a scroll"
      case .key: "a key"
      case .text: "typed text"
      case .clipboard: "a copy"
      case .systemAction(let request): "the system action \(request.action)"
      case .letGo: "a let go"
      case .frameAck, .draggedOut: "a message"
      }
    }
  }
#endif
