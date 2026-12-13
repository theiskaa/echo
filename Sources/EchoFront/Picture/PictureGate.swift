import EchoViewer
import Synchronization

/// A way to the picture's layer, which every visit and every session in it uses in turn: the visit's shuts as the visit
/// ends, and each session's, within the visit's, as that session ends, so a session winding down, or one a standby
/// took over from, never draws there afterwards. Only sending a picture to the screen holds a gate, never waiting for a
/// drawable, so shutting one never stalls on a layer that holds its drawables back; a picture ready after it shut is
/// dropped. A session's gate may also let one generation through at a time, for a front end that stands its layer
/// over the part of the display each generation shows: a picture of any other waits, the newest kept by the playback,
/// until the front end lets its generation through, once the layer stands where that generation shows. By default
/// every generation goes, as on a Mac.
package final class PictureGate: Sendable {
  private let open = Mutex(true)
  // Whether only the generation let through goes, and which that is; none at first.
  private let byGeneration: Bool
  private let through = Mutex(UInt32?.none)
  private let outer: PictureGate?

  /// A gate, open until shut, and only while `outer` is open too when there is one.
  ///
  /// - Parameters:
  ///   - outer: The gate this one opens within, as a session's within its visit's.
  ///   - byGeneration: Whether pictures go only of the generation let through (``letThrough(_:)``); every
  ///     generation's go unless said.
  package init(within outer: PictureGate? = nil, byGeneration: Bool = false) {
    self.outer = outer
    self.byGeneration = byGeneration
  }

  /// `renderer`, drawing only while the gate is open.
  ///
  /// - Parameter renderer: What draws the pictures.
  /// - Returns: The gated sink.
  package func sink(_ renderer: PictureRenderer) -> PictureSink {
    renderer.sink { [self] generation, present in passes(generation, present) }
  }

  /// Sends a picture to the screen if the gate, and every gate it opens within, is open, and it is of a generation
  /// let through.
  ///
  /// - Parameters:
  ///   - generation: The generation the picture is of.
  ///   - present: The step that sends it.
  /// - Returns: Whether it went.
  package nonisolated func passes(_ generation: UInt32, _ present: () -> Void) -> Bool {
    open.withLock { isOpen in
      guard isOpen, !byGeneration || through.withLock({ $0 == generation }) else {
        return false
      }
      guard let outer else {
        present()
        return true
      }
      return outer.passes(generation, present)
    }
  }

  /// Lets pictures of `generation` through from now on, and none of the one before, for a gate that goes by
  /// generation.
  ///
  /// - Parameter generation: The generation, once the layer stands where it shows.
  package func letThrough(_ generation: UInt32) {
    through.withLock { $0 = generation }
  }

  /// Lets no generation through, the one let through until now included, until the next is let through, for a gate
  /// that goes by generation: as another display is asked for, so no picture of the one before draws while the layer
  /// waits for the first of the one asked for.
  package func hold() {
    through.withLock { $0 = nil }
  }

  /// Shuts the gate: nothing more reaches the screen through it.
  package func shut() {
    open.withLock { $0 = false }
  }
}
