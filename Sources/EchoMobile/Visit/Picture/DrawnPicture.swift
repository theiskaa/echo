import CoreGraphics
import CoreVideo
import Synchronization
import VideoToolbox

/// The picture last drawn on the stage's layer and its generation, kept as each is sent to the screen, on the render
/// queue: a new generation stands a still of it where it showed while its own first picture is on the way, so the
/// layer never shows the picture before at the new generation's place. And the pictures of the generation awaited,
/// told on the main actor once as many as wanted are drawn. It holds one picture at a time, never writes one anywhere,
/// and lets it go as the visit ends. A still is made of the picture outside the lock the render queue takes, as a
/// decoded picture is never written after the decoder hands it over. It counts the pictures drawn, so whoever makes a
/// small still of the one held makes none while nothing new was drawn.
nonisolated final class DrawnPicture: Sendable {
  private nonisolated struct Kept {
    var picture: CVPixelBuffer?
    var image: CGImage?
    var generation: UInt32?
    var awaited: UInt32?
    var wanted = 1
    var counted = 0
    var count = 0
    var drawn: (@MainActor @Sendable () -> Void)?
    var first: (@MainActor @Sendable () -> Void)?
  }

  private let kept = Mutex(Kept())

  /// A picture of `generation` was sent to the screen: it is the one kept now, and the first of a generation awaited is
  /// told.
  ///
  /// - Parameters:
  ///   - picture: The picture.
  ///   - generation: Its generation.
  func drew(_ picture: CVPixelBuffer, of generation: UInt32) {
    keep(generation) { kept in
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
      keep(generation) { kept in
        kept.image = image
        kept.picture = nil
      }
    }
  #endif

  // Keeps a picture of `generation` as `change` says, and tells the first of a generation awaited.
  private func keep(_ generation: UInt32, _ change: (inout Kept) -> Void) {
    let first: (@MainActor @Sendable () -> Void)? = kept.withLock { kept in
      change(&kept)
      kept.generation = generation
      kept.count += 1
      guard kept.awaited == generation else {
        return nil
      }
      kept.counted += 1
      if kept.counted >= kept.wanted {
        return Self.told(&kept)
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
    kept.withLock { kept in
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
    kept.withLock { kept in
      guard kept.awaited == generation else {
        return nil
      }
      kept.wanted = 1
      return kept.counted >= 1 ? Self.told(&kept) : nil
    }
  }

  // Ends the wait, under the lock: what it tells.
  private static func told(_ kept: inout Kept) -> (@MainActor @Sendable () -> Void)? {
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
    let (picture, image, kept) = kept.withLock { ($0.picture, $0.image, $0.generation) }
    guard let generation = kept else {
      return nil
    }
    if let image {
      return (image, generation)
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
    return (made, generation)
  }

  /// The picture last drawn as it is held, the generation it is of, and how many were drawn so far. Nothing is
  /// converted or copied here, so the lock the render queue takes for every picture is held no longer than to read
  /// them.
  ///
  /// - Returns: The decoded picture, or a sample's stand-in for one, if either is held, its generation, and the
  ///   count.
  func last() -> (picture: CVPixelBuffer?, image: CGImage?, generation: UInt32?, count: Int) {
    kept.withLock { ($0.picture, $0.image, $0.generation, $0.count) }
  }

  /// Lets go of the picture kept and of any generation awaited, as the visit ends or another display shows. The count
  /// of pictures drawn goes on, so a picture drawn after never counts as one already seen.
  func forget() {
    kept.withLock { kept in
      var empty = Kept()
      empty.count = kept.count
      kept = empty
    }
  }
}
