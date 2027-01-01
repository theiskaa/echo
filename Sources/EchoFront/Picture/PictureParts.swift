import CoreGraphics
import EchoWire

/// The parts of the display the last few generations of the picture showed, each with the session that started it: a
/// still of the picture kept stands where its own generation showed it, never where a generation of the same number
/// from another session did, as the Mac numbers its generations afresh in each. Pure.
package struct PictureParts: Sendable {
  /// A generation's part of the display.
  package struct Part: Equatable, Sendable {
    /// The generation.
    package let generation: UInt32
    /// The session that started it, as ``PictureKeeping/session`` counts them.
    package let session: Int
    /// The display it is of.
    package let display: UInt32
    /// The part of the display it shows; nil for all of it.
    package let region: Region?
  }

  // How many generations are kept: a still is of a picture a few generations old at most.
  private static let kept = 4

  /// The generations kept, oldest first.
  package private(set) var all: [Part] = []

  /// Creates the parts before any generation started.
  package init() {}

  /// Whether no generation is kept.
  package var isEmpty: Bool {
    all.isEmpty
  }

  /// The generation that started last.
  package var last: Part? {
    all.last
  }

  /// A generation of the session `session` started.
  ///
  /// - Parameters:
  ///   - started: The generation.
  ///   - session: The session that started it.
  package mutating func started(_ started: StreamStarted, session: Int) {
    let part = Part(generation: started.generation, session: session, display: started.display, region: started.region)
    all.append(part)
    all.removeFirst(max(.zero, all.count - Self.kept))
  }

  /// The part a generation of a session showed of `display`; nil where none is kept.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - session: The session that started it.
  ///   - display: The display.
  /// - Returns: The part.
  package func part(of generation: UInt32, session: Int, display: UInt32) -> Part? {
    all.last { $0.generation == generation && $0.session == session && $0.display == display }
  }

  /// A part of the display as the wire carries it, as shares of it.
  ///
  /// - Parameter region: The part; nil for all of the display.
  /// - Returns: The part.
  package static func share(_ region: Region?) -> CGRect {
    region?.shares ?? CGRect(x: 0, y: 0, width: 1, height: 1)
  }

  /// Forgets every generation, as another display shows or the visit ends; or every one before the last, as the display
  /// changes size, where the Mac may go on with that one.
  ///
  /// - Parameter keepsLast: Whether the last is kept.
  package mutating func forget(keepsLast: Bool = false) {
    all = keepsLast ? all.suffix(1) : []
  }
}
