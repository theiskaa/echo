#if DEBUG && os(iOS)
  import CoreGraphics
  import EchoWire
  import Foundation

  /// A debug build's stand-in for the focus of the Mac a sample's live stage controls: a moment after it starts, focus
  /// is told, and a moment later goes into a text field, as a click into one would, which brings Echo's keyboard; then
  /// each text or key that would go to the Mac moves a caret along a line of the field, wrapping to the next, which the
  /// stage hears as from the Mac and the pictures show in red. So the zoom to type and the caret kept in sight can be
  /// looked at on a simulator.
  @MainActor
  final class SampleCaret {
    private weak var pane: StagePane?
    private let marked: (CGRect) -> Void
    private var at = start
    private var turn: UInt8 = 0
    private var focusing: Task<Void, Never>?

    // Where the field's first line starts, how far each character goes, where a line wraps and how far down the next
    // is, as shares of the display; a caret's size; and how long after the stage starts focus goes into the field.
    private static let start = CGPoint(x: 0.3, y: 0.55)
    private static let character = 0.006
    private static let wrap = 0.7
    private static let line = 0.028
    private static let caret = CGSize(width: 0.001, height: 0.02)
    private static let settle = Duration.seconds(1)

    /// Creates the stand-in for a sample's pane.
    ///
    /// - Parameters:
    ///   - pane: The pane.
    ///   - marked: Shows where the caret is, as shares of the display, on the pictures.
    init(pane: StagePane, marked: @escaping (CGRect) -> Void) {
      self.pane = pane
      self.marked = marked
    }

    /// Focus goes into the field a moment from now.
    func begin() {
      // Unstructured: focus is told once the stage wants it, then goes into the field, as a click would; the stand-in
      // outlives the launch.
      focusing = Task { [weak self] in
        guard (try? await Task.sleep(for: Self.settle)) != nil else {
          return
        }
        self?.tell(field: .notText)
        guard (try? await Task.sleep(for: Self.settle)) != nil else {
          return
        }
        self?.turn &+= 1
        self?.tell(field: .text)
      }
    }

    /// Something would go to the Mac: typed text moves the caret along, and a key one place.
    ///
    /// - Parameter message: What would go.
    func sent(_ message: InputMessage) {
      switch message {
      case .text(let typed):
        move(by: typed.text.count)
      case .key:
        move(by: 1)
      default:
        return
      }
      tell(field: .text)
    }

    private func move(by characters: Int) {
      for _ in 0..<characters {
        at.x += Self.character
        if at.x > Self.wrap {
          at = CGPoint(x: Self.start.x, y: at.y + Self.line)
        }
      }
    }

    private func tell(field: Focus.Field) {
      let caret = Region(
        x: Pointer.position(at.x),
        y: Pointer.position(at.y),
        width: Pointer.position(Self.caret.width),
        height: Pointer.position(Self.caret.height)
      )
      pane?.heard(Focus(window: nil, caret: caret, field: field, turn: turn))
      if field == .text {
        marked(CGRect(origin: at, size: Self.caret))
      }
    }
  }
#endif
