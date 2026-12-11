import CoreGraphics
import CoreVideo
import Foundation
import VideoToolbox

/// The picture last drawn on the stage's layer and its generation, kept as each is sent to the screen, on the render
/// queue: a new generation stands a still of it where it showed while its own first picture is on the way, so the
/// layer never shows the picture before at the new generation's place. And the pictures of the generation awaited,
/// told on the main actor once as many as wanted are drawn. It holds one picture at a time, never writes one anywhere,
/// and lets it go as the visit ends.
nonisolated final class DrawnPicture: @unchecked Sendable {
  // Unchecked: the picture is only kept and read under the lock, and a decoded picture is never written after the
  // decoder hands it over.

  private nonisolated struct Kept {
    var picture: CVPixelBuffer?
    var image: CGImage?
    var generation: UInt32?
    var awaited: UInt32?
    var wanted = 1
    var counted = 0
    var drawn: (@MainActor @Sendable () -> Void)?
    var first: (@MainActor @Sendable () -> Void)?
  }

  private let lock = NSLock()
  private var kept = Kept()

  /// A picture of `generation` was sent to the screen: it is the one kept now, and the first of a generation awaited is
  /// told.
  ///
  /// - Parameters:
  ///   - picture: The picture.
  ///   - generation: Its generation.
  func drew(_ picture: CVPixelBuffer, of generation: UInt32) {
    keep(generation) {
      kept.picture = picture
      kept.image = nil
    }
  }

  #if DEBUG
    /// A sample's stand-in picture of `generation` was shown: it is the one kept now, as a stream's would be.
    ///
    /// - Parameters:
    ///   - image: The picture.
    ///   - generation: Its generation.
    func drew(_ image: CGImage, of generation: UInt32) {
      keep(generation) {
        kept.image = image
        kept.picture = nil
      }
    }
  #endif

  // Keeps a picture of `generation` as `change` says, and tells the first of a generation awaited.
  private func keep(_ generation: UInt32, _ change: () -> Void) {
    let first: (@MainActor @Sendable () -> Void)? = lock.withLock {
      change()
      kept.generation = generation
      guard kept.awaited == generation else {
        return nil
      }
      kept.counted += 1
      if kept.counted >= kept.wanted {
        return told()
      }
      defer {
        kept.first = nil
      }
      return kept.first
    }
    if let first {
      // Unstructured: the render queue only tells the main actor, never waits for it.
      Task { @MainActor in
        first()
      }
    }
  }

  /// Waits for pictures of `generation`: `drawn` is told on the main actor once as many as `pictures` are sent to the
  /// screen, and `first` as the first is, if more are wanted.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - pictures: How many.
  ///   - first: Told as the first is drawn, if more are wanted.
  ///   - drawn: Told once as many are.
  func await(
    _ generation: UInt32,
    pictures: Int,
    first: @escaping @MainActor @Sendable () -> Void,
    drawn: @escaping @MainActor @Sendable () -> Void
  ) {
    lock.withLock {
      kept.awaited = generation
      kept.wanted = pictures
      kept.counted = 0
      kept.first = first
      kept.drawn = drawn
    }
  }

  /// Waits no longer for more pictures of `generation` than are drawn: told now if one is, else at the first.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: What to tell now, if it is due.
  func enough(_ generation: UInt32) -> (@MainActor @Sendable () -> Void)? {
    lock.withLock {
      guard kept.awaited == generation else {
        return nil
      }
      kept.wanted = 1
      return kept.counted >= 1 ? told() : nil
    }
  }

  // Ends the wait, under the lock: what it tells.
  private func told() -> (@MainActor @Sendable () -> Void)? {
    kept.awaited = nil
    kept.first = nil
    defer {
      kept.drawn = nil
    }
    return kept.drawn
  }

  /// A still of the picture last drawn, made off the main actor; nil where none is kept or it can't be made.
  ///
  /// - Returns: The still, and the generation it is of.
  @concurrent
  func still() async -> (image: CGImage, generation: UInt32)? {
    lock.withLock {
      guard let generation = kept.generation else {
        return nil
      }
      if let image = kept.image {
        return (image, generation)
      }
      guard let picture = kept.picture else {
        return nil
      }
      var image: CGImage?
      // Unsafe: the image is written through a pointer to a local that outlives the call.
      let status = unsafe VTCreateCGImageFromCVPixelBuffer(picture, options: nil, imageOut: &image)
      guard status == noErr, let image else {
        return nil
      }
      return (image, generation)
    }
  }

  /// Lets go of the picture kept and of any generation awaited, as the visit ends or another display shows.
  func forget() {
    lock.withLock {
      kept = Kept()
    }
  }
}
