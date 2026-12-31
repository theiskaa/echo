#if DEBUG && os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoUI
  import EchoViewer
  import EchoWire
  import UIKit

  /// A debug build's live stage over a sample's stand-in picture, launched with `-stage touch` or `-stage trackpad`:
  /// its pane controls a Mac that isn't there, its layer showing a grid in the Mac's shape, so a zoom and a pan
  /// show on it, and fingers on it point as asked. The Mac's answers to what the stage asks of it come from a stand-in
  /// stream (``SampleStream``). What kind of message it would send, never what it carries, and the scale a pinch would
  /// pick go to the stage's log instead. Its clipboard holds nothing. What fingers do, the drawn pointer and the loupe
  /// can then be looked at on a device or a simulator with no Mac to open. Switching, the Mac has a second display of
  /// the same size, whose grid is teal, and the stage shows each in turn as a visit would on the person's pick, each
  /// kept at 100% about a middle of its own.
  @MainActor
  enum StageSample {
    // The Mac's display, as the samples' stand-in picture has its shape.
    private static let studio = CGSize(width: 2880, height: 1800)
    // How long the stage shows each display before switching to the other, while it switches.
    private static let switchEvery = Duration.seconds(3)
    // The zoom kept for each display while the stage switches: 100%, about a middle of each display's own.
    private static let switchedZooms: [UInt32: KeptZoom] = [
      1: KeptZoom(zoom: 1, middle: CGPoint(x: 0.25, y: 0.3)),
      2: KeptZoom(zoom: 1, middle: CGPoint(x: 0.75, y: 0.7)),
    ]
    /// The Mac's name.
    static let mac = "Everly’s MacBook Pro"

    /// The pane, controlling the Mac.
    ///
    /// - Parameters:
    ///   - pointing: How fingers point on it; nil for as its room says.
    ///   - shape: The size in pixels of the Mac's display; nil for the samples' own.
    ///   - device: The kind of device it runs on.
    ///   - watching: Whether it only watches the Mac rather than controls it.
    ///   - caret: Whether focus goes into a stand-in text field whose caret moves as the person types.
    ///   - switching: Whether the stage switches between two displays of one size every few seconds.
    ///   - slow: Whether the stand-in Mac answers three times slower.
    ///   - clock: What its timing runs on: the real clock on a device, a test's own clock in a test.
    ///   - refreshTime: Reads the time on the refreshes' clock: the device's media time on a device, a test's own time
    ///     in a test.
    /// - Returns: The pane.
    static func pane(
      pointing: TouchMode?,
      shape: CGSize?,
      device: DeviceKind,
      watching: Bool = false,
      caret: Bool = false,
      switching: Bool = false,
      slow: Bool = false,
      clock: any Clock<Duration> = ContinuousClock(),
      refreshTime: @escaping () -> Double = { CACurrentMediaTime() }
    ) -> StagePane {
      let pixels = shape ?? studio
      let display = Self.display(1, pixels: pixels)
      let clipboard = MobileClipboard(.empty)
      let pane = StagePane(
        clipboard: clipboard,
        choice: { KeyboardChoice() },
        clock: clock,
        refreshTime: refreshTime
      )
      pane.metalLayer.backgroundColor = nil
      let gate = PictureGate(byGeneration: true)
      // Off the main actor, as a stream's pictures are decoded: a big one takes 80 ms, which would hold every move.
      let draw: SampleStream.Draw = { size, part, mark, shown in
        grid(size, of: part, mark: mark, teal: shown != display.id)
      }
      let stream = SampleStream(
        pane: pane,
        clock: clock,
        gate: gate,
        slowness: slow ? 3 : 1,
        late: switching,
        draw: draw
      )
      pane.events.picked = { pointing }
      pane.events.resized = { stream.asked($0) }
      pane.events.zoomed = { standing in
        Log.stage.notice("Would show the picture at \(String(describing: standing.scale), privacy: .public)")
      }
      let typing = SampleCaret(pane: pane) { stream.mark = $0 }
      pane.begin(
        VisitInput(clipboard: clipboard.reader()) { message in
          Log.stage.notice("Would send \(kind(of: message), privacy: .public)")
          typing.sent(message)
        }
      )
      if switching {
        var kept = switchedZooms
        pane.events.keptZoom = { kept[$0] }
        pane.events.keepZoom = { kept[$0] = $1 }
      }
      pane.show(display: display)
      pane.input.activeChanged(true)
      pane.draw(chrome(showing: display, device: device, mode: watching ? .watching : .controlling))
      // The way fingers point is the launch's, set here rather than worked out from the room, unless it leaves it to
      // the room.
      if let pointing {
        pane.pick(pointing)
      }
      if caret, !watching {
        typing.begin()
      }
      if switching {
        switchDisplays(of: pane, between: [display, Self.display(2, pixels: pixels)], gate: gate, clock: clock)
      }
      return pane
    }

    // One of the Mac's displays, of the size given in pixels, at two pixels a point.
    private static func display(_ id: UInt32, pixels: CGSize) -> DisplayInfo {
      DisplayInfo(
        id: id,
        name: "",
        pixelWidth: UInt32(pixels.width),
        pixelHeight: UInt32(pixels.height),
        pointWidth: UInt32(pixels.width / 2),
        pointHeight: UInt32(pixels.height / 2)
      )
    }

    // The stage shows each display in turn, as a visit does on the person's pick, for as long as the pane stands: the
    // pictures of the display before are held as it is asked for.
    private static func switchDisplays(
      of pane: StagePane,
      between displays: [DisplayInfo],
      gate: PictureGate,
      clock: any Clock<Duration>
    ) {
      // Unstructured: the switches go on for as long as the sample's pane stands.
      Task { [weak pane] in
        var shown = 0
        while (try? await clock.sleep(for: switchEvery)) != nil, let pane {
          shown = (shown + 1) % displays.count
          Log.stage.notice("The sample switches to display \(displays[shown].id)")
          gate.hold()
          pane.show(display: displays[shown])
        }
      }
    }

    /// Watch or Control switched the sample: the pane's visit shows in `mode`, as the Mac would draw it.
    ///
    /// - Parameters:
    ///   - mode: Watching or controlling.
    ///   - pane: The pane.
    static func show(_ mode: ViewerMode, on pane: StagePane) {
      guard var chrome = pane.chrome else {
        return
      }
      chrome.mode = mode
      pane.draw(chrome)
    }

    // A grid of numbered squares over a wash, twelve across, in the display's shape, drawn for a part of the display,
    // as shares of it, at a size in pixels, with a mark in red, as shares of the display: what a zoom and a pan show of
    // it can be read, and where a caret is. Indigo, or teal for the second display.
    private nonisolated static func grid(_ size: CGSize, of part: CGRect, mark: CGRect?, teal: Bool = false) -> CGImage?
    {
      guard size.width >= 1, size.height >= 1, part.width > 0, part.height > 0 else {
        return nil
      }
      let whole = CGSize(width: size.width / part.width, height: size.height / part.height)
      let side = whole.width / 12
      let format = UIGraphicsImageRendererFormat()
      format.scale = 1
      let renderer = UIGraphicsImageRenderer(size: size, format: format)
      let image = renderer.image { context in
        let wash = teal ? UIColor.systemTeal : UIColor.systemIndigo
        wash.setFill()
        context.fill(CGRect(origin: .zero, size: size))
        context.cgContext.translateBy(x: -part.minX * whole.width, y: -part.minY * whole.height)
        let words: [NSAttributedString.Key: Any] = [
          .font: UIFont.systemFont(ofSize: side / 4),
          .foregroundColor: UIColor.white,
        ]
        let line = UIColor.white.withAlphaComponent(0.5)
        line.setStroke()
        for column in 0..<12 {
          for row in 0..<Int(whole.height / side) + 1 {
            let square = CGRect(x: CGFloat(column) * side, y: CGFloat(row) * side, width: side, height: side)
            context.stroke(square)
            let number = NSString(string: "\(row * 12 + column)")
            number.draw(at: square.origin, withAttributes: words)
          }
        }
        if let mark {
          UIColor.systemRed.setFill()
          context.fill(
            CGRect(
              x: mark.minX * whole.width,
              y: mark.minY * whole.height,
              width: max(mark.width * whole.width, 2),
              height: mark.height * whole.height
            )
          )
        }
      }
      return image.cgImage
    }

    // The Mac's visit from this device once its picture has drawn, watching or controlling.
    private static func chrome(
      showing display: DisplayInfo,
      device: DeviceKind,
      mode: ViewerMode
    ) -> ViewerChromeState {
      var watching = Watching(name: mac)
      watching.display = display
      watching.pictureShown = true
      return ViewerPresenter.chrome(
        ChromeFacts(
          macs: VisitMacs(
            own: mac,
            id: "studio",
            thisDevice: device.defaultName,
            looks: MacLooks(),
            here: device.here
          ),
          phase: .connected(watching),
          mode: mode,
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
      case .unlock: "a password"
      case .clipboard: "a copy"
      case .paste: "a paste"
      case .systemAction(let request): "the system action \(request.action)"
      case .open: "something opened by name"
      case .letGo: "a let go"
      case .frameAck, .draggedOut: "a message"
      }
    }
  }
#endif
