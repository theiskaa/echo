import EchoViewer
import Synchronization

/// A way to the picture's layer, which every visit and every session in it uses in turn: the visit's shuts as the visit
/// ends, and each session's, within the visit's, as that session ends, so a session winding down, or one a standby
/// took over from, never draws there afterwards. Only sending a picture to the screen holds a gate, never waiting for a
/// drawable, so shutting one never stalls on a layer that holds its drawables back; a picture ready after it shut is
/// dropped. A session's gate may also let one generation through at a time, for a front end that stands its layer
/// over the part of the display each generation shows: a picture of any other waits, the newest kept by the playback,
/// until the front end lets its generation through, once the layer stands where that generation shows, and, where the
/// front end says the size its pictures are drawn at, only one drawn into a drawable of that size, so none taken at
/// the generation before's size is stretched over the new part. By default every generation goes, as on a Mac.
package final class PictureGate: Sendable {
  private let open = Mutex(true)
  // Whether only the generation let through goes, and which that is; none at first.
  private let byGeneration: Bool
  private let through = Mutex<(generation: UInt32, size: PictureSize?)?>(nil)
  private let outer: PictureGate?

  /// A gate, open until shut, and only while `outer` is open too when there is one.
  ///
  /// - Parameters:
  ///   - outer: The gate this one opens within, as a session's within its visit's.
  ///   - byGeneration: Whether pictures go only of the generation let through (``letThrough(_:size:)``);
  ///     every generation's go unless said.
  package init(within outer: PictureGate? = nil, byGeneration: Bool = false) {
    self.outer = outer
    self.byGeneration = byGeneration
  }

  /// `renderer`, drawing only while the gate is open, and keeping a picture that reaches the layer only while it is
  /// still open: one sent just before it shut lands after, and is of a session or a visit that ended.
  ///
  /// - Parameter renderer: What draws the pictures.
  /// - Returns: The gated sink.
  package func sink(_ renderer: PictureRenderer) -> PictureSink {
    renderer.sink(
      through: { [self] generation, drawable, present in passes(generation, drawable: drawable, present) },
      lands: { [self] keep in whileOpen(keep) }
    )
  }

  /// Runs `step` if the gate, and every gate it opens within, is open, and before any of them shuts: what shuts one
  /// waits for it.
  ///
  /// - Parameter step: The step.
  package nonisolated func whileOpen(_ step: () -> Void) {
    open.withLock { isOpen in
      guard isOpen else {
        return
      }
      guard let outer else {
        step()
        return
      }
      outer.whileOpen(step)
    }
  }

  /// Sends a picture to the screen if the gate, and every gate it opens within, is open, and it is of a generation
  /// let through, drawn at that generation's size where one was said.
  ///
  /// - Parameters:
  ///   - generation: The generation the picture is of.
  ///   - drawable: The size of the drawable it was drawn into; nil where none is known.
  ///   - present: The step that sends it.
  /// - Returns: Whether it went.
  package nonisolated func passes(_ generation: UInt32, drawable: PictureSize? = nil, _ present: () -> Void) -> Bool {
    open.withLock { isOpen in
      guard isOpen else {
        return false
      }
      guard byGeneration else {
        return goes(generation, drawable: drawable, present)
      }
      // Held through the send, so a hold as another display is asked for waits for a picture already going, and none
      // of the generation before goes after it.
      return through.withLock { through in
        Self.lets(through, generation, drawable) && goes(generation, drawable: drawable, present)
      }
    }
  }

  // Sends the picture through the gate this one opens within, if any.
  private func goes(_ generation: UInt32, drawable: PictureSize?, _ present: () -> Void) -> Bool {
    guard let outer else {
      present()
      return true
    }
    return outer.passes(generation, drawable: drawable, present)
  }

  // Whether what is let through lets a picture of `generation` go, drawn at `drawable`.
  private static func lets(
    _ through: (generation: UInt32, size: PictureSize?)?,
    _ generation: UInt32,
    _ drawable: PictureSize?
  ) -> Bool {
    guard let through, through.generation == generation else {
      return false
    }
    guard let size = through.size, let drawable else {
      return true
    }
    return size == drawable
  }

  /// Lets pictures of `generation` through from now on, and none of the one before, for a gate that goes by
  /// generation: drawn into a drawable of `size` only, where it is given.
  ///
  /// - Parameters:
  ///   - generation: The generation, once the layer stands where it shows.
  ///   - size: The size its pictures are drawn at; nil for any.
  package func letThrough(_ generation: UInt32, size: PictureSize? = nil) {
    through.withLock { $0 = (generation, size) }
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
