import CoreGraphics
import CoreVideo
import EchoFront
import EchoViewer
import Synchronization
import VideoToolbox

/// The picture last drawn on the stage's layer and the frame it is, kept as each reaches the layer: a new generation
/// stands a still of it where it showed while its own first picture is on the way, so the layer never shows the
/// picture before at the new generation's place. And the pictures of the generation awaited, each frame counted once
/// however often it is drawn again: told on the main actor as the first is drawn, and once one may take the still's
/// place (``StillSwap``). It holds one picture at a time, never writes one anywhere, and lets it go as the visit ends.
/// A still is made of the picture outside the lock the render queue takes, as a decoded picture is never written
/// after the decoder hands it over. It counts the pictures drawn, so whoever makes a small still of the one held makes
/// none while nothing new was drawn.
nonisolated final class DrawnPicture: Sendable {
  private nonisolated struct Kept {
    var picture: CVPixelBuffer?
    var image: CGImage?
    var tag: PictureTag?
    var newest: PictureTag?
    var awaited: UInt32?
    var stale: UInt32?
    var overSharp = false
    var counted = 0
    var count = 0
    var drawn: (@MainActor @Sendable () -> Void)?
    var first: (@MainActor @Sendable () -> Void)?
  }

  private let kept = Mutex(Kept())

  /// A picture reached the layer: it is the one kept now, and a new frame of the generation awaited is counted.
  ///
  /// - Parameters:
  ///   - picture: The picture.
  ///   - tag: The frame it is.
  func drew(_ picture: CVPixelBuffer, _ tag: PictureTag) {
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
    func drew(_ image: CGImage, _ tag: PictureTag) {
      keep(tag) { kept in
        kept.image = image
        kept.picture = nil
      }
    }
  #endif

  // Keeps a picture of the frame `tag` says as `change` says, and tells what a new frame of the generation awaited
  // brings: its first, and the one that may take the still's place. A frame that lands after a newer one of its
  // generation in the same session, as one the screen never said it showed lands late, is not kept, nor is a frame of
  // the generation awaited from before the display's size changed, which is no picture of the display now.
  private func keep(_ tag: PictureTag, _ change: (inout Kept) -> Void) {
    let told: (@MainActor @Sendable () -> Void)? = kept.withLock { kept in
      if let newest = kept.newest, newest.generation == tag.generation, tag.frame < newest.frame {
        return nil
      }
      kept.newest = tag
      if kept.awaited == tag.generation, let stale = kept.stale, tag.frame <= stale {
        return nil
      }
      let again = kept.tag.map { $0.generation == tag.generation && $0.frame == tag.frame } ?? false
      change(&kept)
      kept.tag = tag
      kept.count += 1
      guard kept.awaited == tag.generation, !again || kept.counted == 0 else {
        return nil
      }
      kept.counted += 1
      if StillSwap.reveals(tag, overSharp: kept.overSharp) {
        return Self.told(&kept)
      }
      defer {
        kept.first = nil
      }
      return kept.first
    }
    if let told {
      // Unstructured: the render queue only tells the main actor, never waits for it.
      Task { @MainActor in
        told()
      }
    }
  }

  /// Waits for pictures of `generation`: `drawn` is told on the main actor once one may take the place of the still
  /// that stands for the picture before (``StillSwap``), and `first` as the first is drawn, if that one may not.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - overSharp: Whether the still is about as sharp as the screen.
  ///   - stale: The last frame of it that doesn't count, as the one drawn before the display's size changed, which a
  ///     redraw brings again, and every frame before it, which may land late; nil for none.
  ///   - first: Told as the first is drawn, if it may not take the still's place.
  ///   - drawn: Told once one may.
  func await(
    _ generation: UInt32,
    overSharp: Bool,
    stale: UInt32? = nil,
    first: @escaping @MainActor @Sendable () -> Void,
    drawn: @escaping @MainActor @Sendable () -> Void
  ) {
    kept.withLock { kept in
      kept.awaited = generation
      kept.stale = stale
      kept.overSharp = overSharp
      kept.counted = 0
      kept.first = first
      kept.drawn = drawn
    }
  }

  /// Waits no longer for a picture of `generation` that may take the still's place: told now if one is drawn, else at
  /// the first.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: What to tell now, if it is due.
  func enough(_ generation: UInt32) -> (@MainActor @Sendable () -> Void)? {
    kept.withLock { kept in
      guard kept.awaited == generation else {
        return nil
      }
      kept.overSharp = false
      return kept.counted >= 1 ? Self.told(&kept) : nil
    }
  }

  /// Whether pictures of `generation` are still awaited and none of them has been drawn.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: Whether its first picture is still to come.
  func awaitsFirst(of generation: UInt32) -> Bool {
    kept.withLock { $0.awaited == generation && $0.counted == 0 }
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
    let (picture, image, kept) = kept.withLock { ($0.picture, $0.image, $0.tag?.generation) }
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
    kept.withLock { ($0.picture, $0.image, $0.tag?.generation, $0.count) }
  }

  /// The frame last drawn, and the generation awaited, as a display's new size asks of them.
  ///
  /// - Returns: The frame, and the generation.
  func now() -> (tag: PictureTag?, awaited: UInt32?) {
    kept.withLock { ($0.tag, $0.awaited) }
  }

  /// The last frame of `generation` that reached the layer, or that already didn't count, in this session; nil for
  /// none.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: The frame.
  func lastFrame(of generation: UInt32) -> UInt32? {
    kept.withLock { kept in
      let newest = kept.newest.flatMap { $0.generation == generation ? $0.frame : nil }
      let stale = kept.awaited == generation ? kept.stale : nil
      return [newest, stale].compactMap(\.self)
        .max()
    }
  }

  /// A new session began, whose Mac may number its generations and frames afresh: its frames are kept whatever the
  /// session before drew, and the picture kept stays for the still that stands until its first one shows.
  func newSession() {
    kept.withLock { $0.newest = nil }
  }

  /// Lets go of the picture kept and of any generation awaited, as the visit ends or another display shows. The count
  /// of pictures drawn goes on, so a picture drawn after never counts as one already seen, and so does the newest
  /// frame of the session, so one that lands late never counts as new.
  func forget() {
    kept.withLock { kept in
      var empty = Kept()
      empty.count = kept.count
      empty.newest = kept.newest
      kept = empty
    }
  }
}
