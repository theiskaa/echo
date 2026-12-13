import CoreGraphics
import EchoUI
import EchoWire
import QuartzCore

/// The generations of the Mac's picture: where each one's layer stands, the still that stands for the one before
/// until its pictures take its place, and the picture and its stills hidden while the scene is away.
extension StagePane {
  /// A new generation of the Mac's picture started: the layer stands over the part it shows before its pictures draw,
  /// at their own pixels, so each of the Mac's pixels lands where the pictures before showed it. Until its pictures
  /// take its place, a still of the last picture before stands where that showed, over the last picture of the whole
  /// display, and the layer waits behind them, so it never shows the picture before at the new place: its first
  /// picture takes the place of a still magnified past its pixels, and the pictures that sharpen its key frame that of
  /// a sharp one, for at most ``Motion/sharpenWait`` after the first (``StillSwap``). The home's still is made of this
  /// generation's pictures from now on, where it is of the display shown.
  ///
  /// - Parameter started: The generation.
  func started(_ started: StreamStarted) async {
    moving.started()
    if started.display == display {
      still.shows(started.generation)
    }
    let visit = visits
    let fetched = await drawn.still()
    // The visit ended, or another began, while the still was fetched: its generation stands on nothing.
    guard visit == visits else {
      return
    }
    // Only a still whose generation's part is known stands, where that generation showed it, and only over its own
    // display: a picture of the display before, drawn late, never covers the new one.
    let part = fetched.flatMap { still in
      parts.last { $0.generation == still.generation && $0.display == started.display }
    }
    let still = part == nil ? nil : fetched
    let spans = stage.standStill(still?.image, part?.region)
    parts.append((started.generation, started.display, started.region))
    parts.removeFirst(max(.zero, parts.count - Self.partsKept))
    region = started.region
    pictures = CGSize(width: Int(started.width), height: Int(started.height))
    let generation = started.generation
    let wanted = still.map { StillSwap.pictures(still: CGFloat($0.image.width), spans: spans) } ?? 1
    swapTimer?.cancel()
    drawn.await(generation, pictures: wanted) { [weak self] in
      self?.waitForSharpening(generation)
    } drawn: { [weak self] in
      self?.swapTimer?.cancel()
      self?.stage.firstDrawn()
    }
    stage.placed()
  }

  // How many generations' parts are kept.
  private static let partsKept = 4

  // The first picture of a generation that waits for the pictures that sharpen it was drawn: it waits at most
  // ``Motion/sharpenWait`` more.
  private func waitForSharpening(_ generation: UInt32) {
    swapTimer?.cancel()
    swapTimer = after(Motion.sharpenWait) { pane in
      pane.drawn.enough(generation)?()
    }
  }

  /// Hides the picture, or shows it again, with the stills that stand for pictures no longer drawn, which a zoomed
  /// picture has under it, and the home's still of it, whose layer is emptied. Hidden as the scene goes to the
  /// background, before the handler that said so returns, so the snapshot the system takes and keeps of the app never
  /// holds the Mac's screen, large or small. While the scene is only inactive, under Control Center, a notification
  /// or the app switcher, all stay as they were.
  ///
  /// - Parameter hidden: Whether the picture hides.
  func hide(_ hidden: Bool) {
    CALayer.atOnce {
      metalLayer.isHidden = hidden
      stills.hide(hidden)
      still.hide(hidden)
    }
    if hidden {
      CATransaction.flush()
    }
  }
}
