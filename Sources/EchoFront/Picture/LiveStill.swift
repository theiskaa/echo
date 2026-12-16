import CoreGraphics
import CoreVideo
import EchoUI
import QuartzCore
import VideoToolbox

/// The small still of the open visit's picture, on the home's card on iOS and on the open Mac's page on a Mac: the
/// picture last drawn (``DrawnPicture``), scaled down to fill its tile's pixels off the main actor and outside the lock
/// the render queue takes, in a layer of its own, which each front end's view hosts. One is made as it is first wanted
/// and again at each beat, and only when a new picture was drawn since the last, so a Mac whose screen is still costs
/// nothing; nothing is timed while none is wanted. It holds only the small one, in its layer alone: nothing of it is
/// ever written to a file, a cache, the pasteboard or the preferences. As the scene hides, its layer is emptied in the
/// call that hides the stage's, before the system takes the app's snapshot, and stays empty until the scene is back;
/// one being made meanwhile is dropped. It goes as the visit ends and as another display shows, and is made only of
/// pictures of the generation the stage shows, so a picture of the display or the visit before, drawn late, never
/// comes back; where the picture's layer shows every generation as it comes, as a Mac's does, of whichever was drawn
/// last.
@MainActor
package final class LiveStill {
  // The generations a still is made of: the one the stage shows, or every one, as the picture's layer shows them.
  private enum Generations: Equatable {
    case only(UInt32)
    case every
  }

  /// The layer the still shows in, empty while there is none.
  package let layer = CALayer()
  /// How long passes between two stills, while one is wanted; nil while none is made.
  package private(set) var beat: Duration?
  private let drawn: DrawnPicture
  private let clock: any Clock<Duration>
  // The tile's size in pixels, as its view last laid out; nothing until it has.
  private var pixels = CGSize.zero
  // Whether the scene is hidden, when the layer stays empty whatever is wanted.
  private var isHidden = false
  // The generations whose pictures a still is made of; nil from a visit's end or another display until the stage
  // shows the next.
  private var generations: Generations?
  // How many pictures were drawn when the still held was made; nil while none is held.
  private var seen: Int?
  /// What makes a still now and at each beat, while one is wanted.
  package private(set) var making: Task<Void, Never>?

  #if DEBUG
    // How many bits a colour of a sample's still has.
    private nonisolated static let depth = 8
  #endif

  /// Creates the still of the pictures `drawn` keeps; none is made until one is wanted and its tile has a size.
  ///
  /// - Parameters:
  ///   - drawn: The picture last drawn on the stage's layer.
  ///   - clock: What the beat is timed on.
  package init(of drawn: DrawnPicture, clock: any Clock<Duration>) {
    self.drawn = drawn
    self.clock = clock
    layer.contentsGravity = .resizeAspectFill
    layer.masksToBounds = true
  }

  isolated deinit {
    making?.cancel()
  }

  /// The card wants what `still` says: one made now and at each beat, the last one kept with none made, or none.
  ///
  /// - Parameter still: What the home's rule says of it.
  package func want(_ still: HomeLive.Still) {
    switch still {
    case .fresh(let every):
      pace(every)
    case .held:
      pace(nil)
    case .gone:
      pace(nil)
      empty()
    }
  }

  /// The stage shows the pictures of `generation` from now on: a still is made of those alone.
  ///
  /// - Parameter generation: The generation.
  package func shows(_ generation: UInt32) {
    generations = .only(generation)
  }

  /// The picture's layer shows every generation as it comes from now on, as a Mac's does: a still is made of
  /// whichever was drawn last.
  package func showsEvery() {
    generations = .every
  }

  /// The tile is this many pixels now: a still is made to fill them, and never larger.
  ///
  /// - Parameter pixels: The tile's size in pixels.
  package func fit(_ pixels: CGSize) {
    guard pixels != self.pixels else {
      return
    }
    self.pixels = pixels
    seen = nil
    restart()
  }

  /// The scene hides, or shows again. Hidden, the layer is emptied at once and no still is made or shown, also one
  /// already being made; back, one is made at once if it is wanted.
  ///
  /// - Parameter hidden: Whether the scene hides.
  package func hide(_ hidden: Bool) {
    isHidden = hidden
    if hidden {
      empty()
    } else {
      restart()
    }
  }

  /// Lets go of the still and of the generation it was of, as the visit ends or another display shows: the layer is
  /// empty, one being made is cancelled, and none is made until the stage shows the next generation.
  package func forget() {
    generations = nil
    empty()
  }

  // The layer is empty, and a still being made is cancelled, so it never lands.
  private func empty() {
    seen = nil
    CALayer.atOnce {
      layer.endFadeIn()
      layer.contents = nil
    }
    restart()
  }

  private func pace(_ beat: Duration?) {
    guard beat != self.beat else {
      return
    }
    self.beat = beat
    restart()
  }

  // The beat starts over: a still now, then one each beat, while one is wanted, the scene shows and the tile has a
  // size.
  private func restart() {
    making?.cancel()
    making = nil
    guard let beat, !isHidden, pixels.width >= 1, pixels.height >= 1 else {
      return
    }
    // Unstructured: makes a still now and at each beat while one is wanted; cancelled as none is, the scene hides,
    // the tile changes size or the still goes.
    making = Task { [weak self, clock] in
      repeat {
        await self?.make()
      } while (try? await clock.sleep(for: beat)) != nil && self != nil
    }
  }

  // A still of the picture last drawn, unless none was drawn since the one held or it is of another generation
  // than the stage shows. Scaled off the main actor; let go of, hidden or asked for anew meanwhile, its making is
  // cancelled and it is dropped.
  private func make() async {
    let last = drawn.last()
    guard last.count != seen, let generations, let generation = last.generation,
      generations == .every || generations == .only(generation)
    else {
      return
    }
    let image = await Self.scaled(last.picture, sample: last.image, to: pixels)
    // One that couldn't be made leaves the last in its tile, and the next beat tries again.
    guard !Task.isCancelled, let image else {
      return
    }
    seen = last.count
    show(image)
  }

  // The still takes the last one's place at once; the first fades in over the Mac's icon.
  private func show(_ image: CGImage) {
    let first = layer.contents == nil
    CALayer.atOnce {
      layer.contents = image
    }
    if first {
      layer.fadeIn(from: .zero)
    }
  }

  /// The picture scaled down to fill a tile, cut at its sides where its shape is another, off the main actor.
  ///
  /// - Parameters:
  ///   - picture: The decoded picture, if one is held.
  ///   - sample: A sample's stand-in for one, if that is held.
  ///   - pixels: The tile's size in pixels.
  /// - Returns: The still, as large as the tile; nil where no picture is held or it can't be made.
  @concurrent
  package nonisolated static func scaled(
    _ picture: CVPixelBuffer?,
    sample: CGImage?,
    to pixels: CGSize
  ) async -> CGImage? {
    let (width, height) = (Int(pixels.width), Int(pixels.height))
    guard width >= 1, height >= 1 else {
      return nil
    }
    #if DEBUG
      if let sample {
        return drawn(sample, width: width, height: height)
      }
    #endif
    return picture.flatMap { transferred($0, width: width, height: height) }
  }

  // A decoded picture scaled and converted in one pass into a small one, which the still is made of.
  private nonisolated static func transferred(_ picture: CVPixelBuffer, width: Int, height: Int) -> CGImage? {
    var session: VTPixelTransferSession?
    var small: CVPixelBuffer?
    let surface = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
    // Unsafe: both calls write the object they make through a pointer to a local that outlives the call.
    guard unsafe VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &session) == noErr,
      unsafe CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, surface, &small) == kCVReturnSuccess,
      let session, let small
    else {
      return nil
    }
    defer {
      VTPixelTransferSessionInvalidate(session)
    }
    // Trimmed: the picture fills the small one in its own shape, its sides cut where the tile's is another.
    let trim = VTSessionSetProperty(session, key: kVTPixelTransferPropertyKey_ScalingMode, value: kVTScalingMode_Trim)
    var made: CGImage?
    // Unsafe: the image is written through a pointer to a local that outlives the call.
    guard trim == noErr, VTPixelTransferSessionTransferImage(session, from: picture, to: small) == noErr,
      unsafe VTCreateCGImageFromCVPixelBuffer(small, options: nil, imageOut: &made) == noErr
    else {
      return nil
    }
    return made
  }

  #if DEBUG
    // A sample's stand-in picture drawn small.
    private nonisolated static func drawn(_ sample: CGImage, width: Int, height: Int) -> CGImage? {
      // Unsafe: the context is given no memory of ours to draw in, and makes its own.
      let context = unsafe CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: depth,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
      )
      guard let context, sample.width >= 1, sample.height >= 1 else {
        return nil
      }
      let fill = max(CGFloat(width) / CGFloat(sample.width), CGFloat(height) / CGFloat(sample.height))
      let size = CGSize(width: CGFloat(sample.width) * fill, height: CGFloat(sample.height) * fill)
      context.interpolationQuality = .high
      context.draw(
        sample,
        in: CGRect(
          x: (CGFloat(width) - size.width) / 2,
          y: (CGFloat(height) - size.height) / 2,
          width: size.width,
          height: size.height
        )
      )
      return context.makeImage()
    }
  #endif
}
