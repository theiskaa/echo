import CoreGraphics
import CoreVideo
import EchoViewer
import Synchronization
import VideoToolbox

/// The picture last drawn on the picture's layer and the frame it is, kept as each reaches the layer: a new generation
/// stands a still of it where it showed while its own first picture is on the way, so the layer never shows the
/// picture before at the new generation's place; none is made of a picture of the generation awaited that never
/// showed, so a quick turn back never stands one the person didn't see, unless it is asked for, as one of all of the
/// display that is to lie under its parts (``StillCover/takesHidden(_:)``). And the pictures of the generation awaited,
/// each frame counted once however often it is drawn again: told on the main actor as the first is drawn, and once one
/// may take the still's place (``StillSwap``), with whether it fades in. It holds one picture at a time, never writes
/// one anywhere, and lets it go as the visit ends.
/// A still is made of the picture outside the lock the render queue takes, as a decoded picture is never written
/// after the decoder hands it over. It counts the pictures drawn, so whoever makes a small still of the one held makes
/// none while nothing new was drawn.
package final class DrawnPicture: Sendable {
  private struct Kept {
    var picture: CVPixelBuffer?
    var image: CGImage?
    var keeping = PictureKeeping()
    var drawn: (@MainActor @Sendable (_ fades: Bool) -> Void)?
    var first: (@MainActor @Sendable () -> Void)?
  }

  /// How what a picture drawn tells reaches the main actor, given what it tells.
  package typealias Tell = @Sendable (_ told: @escaping @MainActor @Sendable () -> Void) -> Void

  private let kept = Mutex(Kept())
  // How what a picture tells reaches the main actor.
  private let tell: Tell

  /// Creates it, holding no picture.
  ///
  /// - Parameter tell: How what a picture drawn tells reaches the main actor: at once, without waiting for it
  ///   (``onMainActor(_:)``), unless a test holds it to deliver it itself.
  package init(tell: @escaping Tell = DrawnPicture.onMainActor) {
    self.tell = tell
  }

  /// Tells the main actor, never waiting for it, as the render queue must not.
  ///
  /// - Parameter told: What the main actor is told.
  package static func onMainActor(_ told: @escaping @MainActor @Sendable () -> Void) {
    // Unstructured: the render queue only tells the main actor, never waits for it.
    Task { @MainActor in
      told()
    }
  }

  /// A picture reached the layer: it is the one kept now, and a new frame of the generation awaited is counted.
  ///
  /// - Parameters:
  ///   - picture: The picture.
  ///   - tag: The frame it is.
  package func drew(_ picture: CVPixelBuffer, _ tag: PictureTag) {
    keep(tag) { kept in
      kept.picture = picture
      kept.image = nil
    }
  }

  #if DEBUG
    /// A sample's stand-in picture was shown: it is the one kept now, as a stream's would be.
    ///
    /// - Parameters:
    ///   - image: The picture.
    ///   - tag: The frame it stands for.
    package func drew(_ image: CGImage, _ tag: PictureTag) {
      keep(tag) { kept in
        kept.image = image
        kept.picture = nil
      }
    }
  #endif

  // Keeps a picture of the frame `tag` says as `change` says, where it counts (``PictureKeeping``), and tells what a
  // new frame of the generation awaited brings: its first, and the one that may take the still's place.
  private func keep(_ tag: PictureTag, _ change: (inout Kept) -> Void) {
    let told: (@MainActor @Sendable () -> Void)? = kept.withLock { kept in
      guard let tells = kept.keeping.drew(tag) else {
        return nil
      }
      change(&kept)
      switch tells {
      case .nothing:
        return nil
      case .drawn(let fades):
        return Self.told(&kept, fades: fades)
      case .first:
        defer {
          kept.first = nil
        }
        return kept.first
      }
    }
    if let told {
      tell(told)
    }
  }

  /// Waits for pictures of `generation`: `drawn` is told on the main actor once one may take the place of the still
  /// that stands for the picture before (``StillSwap``), with whether it fades in, and `first` as the first is drawn,
  /// if that one may not.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - bar: The coarsest encoding that may take the still's place (``StillSwap/bar(over:detail:)``); nil for any.
  ///   - stale: The last frame of it that doesn't count, as the one drawn before the display's size changed, which a
  ///     redraw brings again, and every frame before it, which may land late; nil for none.
  ///   - first: Told as the first is drawn, if it may not take the still's place.
  ///   - drawn: Told once one may, with whether it fades in over the still or shows at once.
  package func await(
    _ generation: UInt32,
    bar: UInt8?,
    stale: UInt32? = nil,
    first: @escaping @MainActor @Sendable () -> Void,
    drawn: @escaping @MainActor @Sendable (_ fades: Bool) -> Void
  ) {
    kept.withLock { kept in
      kept.keeping.await(generation, bar: bar, stale: stale)
      kept.first = first
      kept.drawn = drawn
    }
  }

  /// Waits no longer for a picture of `generation` that may take the still's place: told now if one is drawn, else at
  /// the first, fading in.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: What to tell now, if it is due.
  package func enough(_ generation: UInt32) -> (@MainActor @Sendable () -> Void)? {
    kept.withLock { kept in
      kept.keeping.enough(generation) ? Self.told(&kept, fades: true) : nil
    }
  }

  /// Whether pictures of `generation` are still awaited and none of them has been drawn.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: Whether its first picture is still to come.
  package func awaitsFirst(of generation: UInt32) -> Bool {
    kept.withLock { $0.keeping.awaitsFirst(of: generation) }
  }

  /// Whether pictures of all of the display are drawn now: the generation placed last shows all of it, in this session,
  /// and its first picture is drawn.
  ///
  /// - Parameter placed: The part that generation shows; nil before one is placed.
  /// - Returns: Whether they are.
  package func drawsWhole(_ placed: PictureParts.Part?) -> Bool {
    placed.map { $0.region == nil && $0.session == session && !awaitsFirst(of: $0.generation) } ?? false
  }

  // The wait ended, under the lock: what it tells.
  private static func told(_ kept: inout Kept, fades: Bool) -> (@MainActor @Sendable () -> Void)? {
    kept.first = nil
    defer {
      kept.drawn = nil
    }
    guard let drawn = kept.drawn else {
      return nil
    }
    return { @MainActor @Sendable in
      drawn(fades)
    }
  }

  /// Whether the picture kept is of the generation awaited and doesn't show yet, so a still is made of it only where
  /// one that never showed is asked for.
  package var hides: Bool {
    kept.withLock { $0.keeping.tag != nil && !$0.keeping.shows }
  }

  /// A still of the picture last drawn, made off the main actor; nil where none is kept or it can't be made, or it
  /// never showed (``hides``) and one that didn't isn't asked for.
  ///
  /// - Parameter hidden: Whether one that never showed is made too (``StillCover/takesHidden(_:)``).
  /// - Returns: The still, the generation it is of, the session that drew it (``PictureKeeping/session``), how finely
  ///   it was encoded, and whether it showed.
  @concurrent
  package func still(
    hidden: Bool = false
  ) async -> (image: CGImage, generation: UInt32, session: Int, qp: UInt8, showed: Bool)? {
    let (picture, image, kept, session, showed) = kept.withLock {
      ($0.picture, $0.image, $0.keeping.tag, $0.keeping.keptSession, $0.keeping.shows)
    }
    guard let tag = kept, showed || hidden else {
      return nil
    }
    let generation = tag.generation
    if let image {
      return (image, generation, session, tag.qp, showed)
    }
    guard let picture else {
      return nil
    }
    var made: CGImage?
    // Unsafe: the image is written through a pointer to a local that outlives the call.
    let status = unsafe VTCreateCGImageFromCVPixelBuffer(picture, options: nil, imageOut: &made)
    guard status == noErr, let made else {
      return nil
    }
    return (made, generation, session, tag.qp, showed)
  }

  /// How many sessions began before the one now, so a generation started now is told from one of the same number
  /// before.
  package var session: Int {
    kept.withLock { $0.keeping.session }
  }

  /// The picture last drawn as it is held, the generation it is of, and how many were drawn so far. Nothing is
  /// converted or copied here, so the lock the render queue takes for every picture is held no longer than to read
  /// them.
  ///
  /// - Returns: The decoded picture, or a sample's stand-in for one, if either is held, its generation, and the
  ///   count.
  package func last() -> (picture: CVPixelBuffer?, image: CGImage?, generation: UInt32?, count: Int) {
    kept.withLock { ($0.picture, $0.image, $0.keeping.tag?.generation, $0.keeping.count) }
  }

  /// The frame last drawn, and the generation awaited, as a display's new size asks of them.
  ///
  /// - Returns: The frame, and the generation.
  package func now() -> (tag: PictureTag?, awaited: UInt32?) {
    kept.withLock { ($0.keeping.tag, $0.keeping.awaited) }
  }

  /// The last frame of `generation` that reached the layer, or that already didn't count, in this session; nil for
  /// none.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: The frame.
  package func lastFrame(of generation: UInt32) -> UInt32? {
    kept.withLock { $0.keeping.lastFrame(of: generation) }
  }

  /// A new session began, whose Mac may number its generations and frames afresh: its frames are kept whatever the
  /// session before drew, and the picture kept stays for the still that stands until its first one shows.
  package func newSession() {
    kept.withLock { $0.keeping.newSession() }
  }

  /// Lets go of the picture kept and of any generation awaited, as the visit ends or another display shows. The count
  /// of pictures drawn goes on, so a picture drawn after never counts as one already seen, and so does the newest
  /// frame of the session, so one that lands late never counts as new.
  package func forget() {
    kept.withLock { kept in
      var keeping = kept.keeping
      keeping.forget()
      kept = Kept()
      kept.keeping = keeping
    }
  }
}
