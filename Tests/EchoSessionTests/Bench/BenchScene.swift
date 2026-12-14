#if DEBUG
  import CoreGraphics
  import CoreText
  import CoreVideo
  import Foundation
  import Synchronization

  /// A made-up screen for the link bench, drawn by itself on a plan, with nothing of anyone's own on it: a page of
  /// coloured code that can scroll, letters typed at a caret as keys are posted, a caret that blinks, a moving picture
  /// like a film, a small clock and a square that changes colour now and then. Each tick says what changed, as the
  /// capture's dirty rectangles do, so a still screen sends nothing.
  final class BenchScene: Sendable {
    /// What the screen does for a while.
    enum Phase: String, Sendable {
      /// Nothing changes.
      case still
      /// A letter is typed each time a key is posted, and the caret blinks.
      case keys
      /// The page scrolls at 600 points a second.
      case scroll
      /// A film plays in the middle of the screen.
      case video
      /// A small clock changes every 200 ms and nothing else does.
      case clock
      /// The page is still, and a square changes colour once in a while.
      case marks
    }

    // Unchecked: a CGImage is never changed once made.
    private struct Image: @unchecked Sendable {
      let image: CGImage
    }

    private struct State {
      var phase = Phase.still
      var scroll = 0
      var typed = 0
      var pending = 0
      var caretOn = true
      var caretAt: UInt64 = 0
      var film: Double = 0
      var clock = 0
      var clockAt: UInt64 = 0
      var mark = 0
      var markAt: UInt64 = 0
      var first = true
    }

    /// The screen's size in pixels.
    let width: Int
    let height: Int
    private let page: Image
    private let film: Image
    private let state = Mutex(State())
    private let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    private static let lineHeight = 36
    private static let scrollStep = 20
    private static let typedRow = CGRect(x: 120, y: 180, width: 2000, height: 40)
    private static let letterWidth = 14.0
    private static let caretEvery: UInt64 = 500_000_000
    private static let clockEvery: UInt64 = 200_000_000
    private static let markEvery: UInt64 = 1_300_000_000

    init(width: Int, height: Int) {
      self.width = width
      self.height = height
      page = Image(image: Self.drawPage(width: width, height: height * 5))
      film = Image(image: Self.drawFilm(side: 2048))
    }

    /// The screen does this from now.
    func play(_ phase: Phase) {
      state.withLock { $0.phase = phase }
    }

    /// A key went down: a letter appears at the next tick.
    func typed() {
      state.withLock { $0.pending += 1 }
    }

    /// One capture tick: the screen moves on, and when anything changed it is drawn into the picture, of the part of the
    /// screen asked for.
    ///
    /// - Parameters:
    ///   - picture: Where the screen is drawn, a BGRA picture.
    ///   - origin: The part's top left on the screen, in pixels.
    ///   - whole: Whether the whole picture is new, as the first of a stream or of a new part is.
    ///   - now: Host time.
    /// - Returns: What changed, in the picture's pixels, or nil when nothing did.
    func tick(
      into picture: () -> CVPixelBuffer?,
      origin: CGPoint,
      whole: Bool,
      at now: UInt64
    ) -> (CVPixelBuffer, [CGRect])? {
      let (snapshot, changed) = state.withLock { state -> (State, [CGRect]) in
        var changed: [CGRect] = []
        let all = CGRect(x: 0, y: 0, width: width, height: height)
        if state.first || whole {
          state.first = false
          changed.append(all)
        }
        switch state.phase {
        case .still:
          break
        case .keys:
          if state.pending > 0 {
            let x = Self.typedRow.minX + Double(state.typed) * Self.letterWidth
            state.typed += state.pending
            state.pending = 0
            let to = Self.typedRow.minX + Double(state.typed + 1) * Self.letterWidth
            changed.append(CGRect(x: x, y: Self.typedRow.minY, width: to - x + 4, height: Self.typedRow.height))
            state.caretOn = true
            state.caretAt = now
          } else if now >= state.caretAt + Self.caretEvery {
            state.caretOn.toggle()
            state.caretAt = now
            changed.append(Self.caret(after: state.typed))
          }
        case .scroll:
          state.scroll = (state.scroll + Self.scrollStep) % (height * 4)
          changed.append(all)
        case .video:
          state.film += 1
          changed.append(Self.filmRect(width: width, height: height))
        case .clock:
          if now >= state.clockAt + Self.clockEvery {
            state.clock += 1
            state.clockAt = now
            changed.append(Self.clockRect(width: width))
          }
        case .marks:
          if now >= state.markAt + Self.markEvery {
            state.mark += 1
            state.markAt = now
            changed.append(Self.markRect)
          }
        }
        return (state, changed)
      }
      guard !changed.isEmpty, let buffer = picture() else {
        return nil
      }
      draw(snapshot, into: buffer, origin: origin)
      let size = CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))
      let local = changed.map { rect in
        let moved = rect.offsetBy(dx: -origin.x, dy: -origin.y)
        return moved.intersection(size)
      }
      .filter { !$0.isNull && !$0.isEmpty }
      return (buffer, local.isEmpty ? [CGRect(x: 0, y: 0, width: 1, height: 1)] : local)
    }

    private func draw(_ state: State, into buffer: CVPixelBuffer, origin: CGPoint) {
      CVPixelBufferLockBaseAddress(buffer, [])
      defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
      guard
        let context = CGContext(
          data: CVPixelBufferGetBaseAddress(buffer),
          width: CVPixelBufferGetWidth(buffer),
          height: CVPixelBufferGetHeight(buffer),
          bitsPerComponent: 8,
          bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
          space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )
      else {
        return
      }
      // Drawn top down, as the screen's pixels are.
      context.translateBy(x: 0, y: CGFloat(CVPixelBufferGetHeight(buffer)))
      context.scaleBy(x: 1, y: -1)
      context.translateBy(x: -origin.x, y: -origin.y)
      let shown = CGRect(x: 0, y: state.scroll, width: width, height: height)
      if let part = page.image.cropping(to: shown) {
        Self.place(part, in: CGRect(x: 0, y: 0, width: width, height: height), on: context)
      }
      if state.phase == .keys || state.typed > 0 {
        context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        context.fill(Self.typedRow)
        let line = String(repeating: "type the quick fox ", count: state.typed / 19 + 1)
        let typed = line.prefix(state.typed)
        Self.text(String(typed), at: CGPoint(x: Self.typedRow.minX, y: Self.typedRow.minY + 8), colour: 0, on: context)
        if state.caretOn {
          context.setFillColor(CGColor(srgbRed: 0.1, green: 0.3, blue: 0.9, alpha: 1))
          let caret = Self.caret(after: state.typed)
          context.fill(caret.insetBy(dx: 0, dy: 4))
        }
      }
      if state.phase == .video {
        let rect = Self.filmRect(width: width, height: height)
        let x = (sin(state.film / 40) + 1) * 300
        let y = (cos(state.film / 55) + 1) * 300
        if let part = film.image.cropping(to: CGRect(x: x, y: y, width: rect.width, height: rect.height)) {
          Self.place(part, in: rect, on: context)
        }
      }
      if state.phase == .clock || state.clock > 0 {
        let rect = Self.clockRect(width: width)
        context.setFillColor(CGColor(srgbRed: 0.95, green: 0.95, blue: 0.95, alpha: 1))
        context.fill(rect)
        let time = String(format: "%02d:%02d.%d", state.clock / 300, state.clock / 5 % 60, state.clock % 5 * 2)
        Self.text(time, at: CGPoint(x: rect.minX + 10, y: rect.minY + 8), colour: 3, on: context)
      }
      if state.mark > 0 {
        let hue = Double(state.mark % 6) / 6
        context.setFillColor(CGColor(srgbRed: hue, green: 1 - hue, blue: 0.5, alpha: 1))
        context.fill(Self.markRect)
      }
    }

    // An image drawn upright into a top-down context.
    private static func place(_ image: CGImage, in rect: CGRect, on context: CGContext) {
      context.saveGState()
      context.translateBy(x: rect.minX, y: rect.maxY)
      context.scaleBy(x: 1, y: -1)
      context.draw(image, in: CGRect(origin: .zero, size: rect.size))
      context.restoreGState()
    }

    private static func caret(after typed: Int) -> CGRect {
      CGRect(x: typedRow.minX + Double(typed) * letterWidth + 1, y: typedRow.minY, width: 3, height: typedRow.height)
    }

    private static func filmRect(width: Int, height: Int) -> CGRect {
      CGRect(x: width / 4, y: height / 4, width: width / 2, height: height / 2)
    }

    private static func clockRect(width: Int) -> CGRect {
      CGRect(x: width - 260, y: 20, width: 220, height: 44)
    }

    private static let markRect = CGRect(x: 60, y: 60, width: 96, height: 96)

    private static let colours: [CGColor] = [
      CGColor(srgbRed: 0.1, green: 0.1, blue: 0.12, alpha: 1),
      CGColor(srgbRed: 0.6, green: 0.1, blue: 0.5, alpha: 1),
      CGColor(srgbRed: 0.1, green: 0.45, blue: 0.2, alpha: 1),
      CGColor(srgbRed: 0.75, green: 0.3, blue: 0.05, alpha: 1),
      CGColor(srgbRed: 0.15, green: 0.35, blue: 0.8, alpha: 1),
    ]

    // Text drawn top down at a point, its baseline below it.
    private static func text(_ string: String, at point: CGPoint, colour: Int, on context: CGContext) {
      let font = CTFontCreateWithName("Menlo" as CFString, 22, nil)
      let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): colours[colour % colours.count],
      ]
      let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
      context.saveGState()
      context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
      context.textPosition = CGPoint(x: point.x, y: point.y + 20)
      CTLineDraw(line, context)
      context.restoreGState()
    }

    private static func bitmap(width: Int, height: Int) -> CGContext? {
      CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
      )
    }

    // A long page of made-up code in several colours, with thin rules between its blocks.
    private static func drawPage(width: Int, height: Int) -> CGImage {
      guard let context = bitmap(width: width, height: height) else {
        fatalError("no page")
      }
      context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
      context.fill(CGRect(x: 0, y: 0, width: width, height: height))
      context.translateBy(x: 0, y: CGFloat(height))
      context.scaleBy(x: 1, y: -1)
      let words = ["let", "value", "compute", "label", "return", "guard", "else", "{ }", "(a, b)", "// note", "0x1f"]
      for row in 0..<(height / lineHeight) {
        let y = row * lineHeight
        if row % 12 == 0 {
          context.setFillColor(CGColor(srgbRed: 0.85, green: 0.85, blue: 0.88, alpha: 1))
          context.fill(CGRect(x: 40, y: y + 2, width: width - 80, height: 1))
        }
        var x = 60.0 + Double(row % 4) * 28
        for column in 0..<(8 + row % 5) {
          let word = words[(row * 7 + column * 3) % words.count] + (column % 3 == 0 ? "\(row)" : "")
          text(word, at: CGPoint(x: x, y: Double(y) + 6), colour: row + column, on: context)
          x += Double(word.count) * letterWidth + 18
        }
      }
      guard let image = context.makeImage() else {
        fatalError("no page")
      }
      return image
    }

    // A detailed moving-picture texture: gradients, blocks and lettering, so every frame of a pan changes every pixel.
    private static func drawFilm(side: Int) -> CGImage {
      guard let context = bitmap(width: side, height: side) else {
        fatalError("no film")
      }
      for block in 0..<(side / 32 * side / 32) {
        let x = block % (side / 32) * 32
        let y = block / (side / 32) * 32
        let r = Double((x * 7 + y * 3) % 255) / 255
        let g = Double((x * 3 + y * 11) % 255) / 255
        let b = Double((x * 13 + y * 5) % 255) / 255
        context.setFillColor(CGColor(srgbRed: r, green: g, blue: b, alpha: 1))
        context.fill(CGRect(x: x, y: y, width: 32, height: 32))
      }
      for row in 0..<(side / 64) {
        text("scene \(row) frame", at: CGPoint(x: 20 + row % 7 * 40, y: row * 64), colour: row, on: context)
      }
      guard let image = context.makeImage() else {
        fatalError("no film")
      }
      return image
    }
  }
#endif
