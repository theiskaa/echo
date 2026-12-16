import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// How many times the other Mac is asked for a part's picture again while its first picture doesn't come.
  static let firstPictureTries = 3

  /// A new generation of the picture started: one of a display other than the one shown is never placed, and its
  /// pictures never go. One that shows the same place as the one before, as every generation at Fit, goes at once. One
  /// that shows another part of the display, or all of it after a part, stands its layer there: the picture before
  /// stands as a still where it showed while the layer waits behind it for the new generation's first picture.
  ///
  /// - Parameter started: The generation.
  /// - Returns: Whether it was placed.
  func started(_ started: StreamStarted) async -> Bool {
    if let display, started.display != display.id {
      return false
    }
    let placement = picture.part?.region
    guard started.region != placement || started.region != nil else {
      zooms.started(started.generation, display: started.display, region: nil)
      return true
    }
    let placing = zooms.placings
    let fetched = await lastDrawn.still()
    // Another visit, display or generation came while the still was made: this one stands on nothing.
    guard placing == zooms.placings else {
      return false
    }
    let part = fetched.flatMap { zooms.part(of: $0.generation, display: started.display) }
    stills.stand(part == nil ? nil : fetched?.image, region: part ?? nil, over: metalLayer, frame: picture.frame(of:))
    zooms.started(started.generation, display: started.display, region: started.region)
    let size = CGSize(width: Int(started.width), height: Int(started.height))
    picture.part = started.region.map { ($0, size) }
    picture.layoutSubtreeIfNeeded()
    placeStills()
    zooms.placings &+= 1
    let spans = picture.convertToBacking(picture.frame(of: part ?? nil)).width
    let overSharp = fetched.map { StillSwap.isSharp(still: CGFloat($0.image.width), spans: spans) } ?? false
    awaitPictures(of: started.generation, overSharp: overSharp, tries: Self.firstPictureTries)
    return true
  }

  // Waits for pictures of `generation` to take the still's place: the layer fades in as one may, at most
  // ``Motion/sharpenWait`` after the first; while the first doesn't come within ``Motion/firstPictureWait`` the other
  // Mac is asked for the picture again, a few times, after which the stills go and the layer shows whatever it holds.
  private func awaitPictures(of generation: UInt32, overSharp: Bool, tries: Int) {
    let placed = zooms.placings
    swapTimer?.cancel()
    lastDrawn.await(generation, overSharp: overSharp) { [weak self] in
      guard let self, zooms.placings == placed else {
        return
      }
      waitForSharpening(generation, placed: placed)
    } drawn: { [weak self] in
      guard let self, zooms.placings == placed else {
        return
      }
      swapTimer?.cancel()
      stills.firstDrawn(in: metalLayer, shows: leftOutDone, reduceMotion: reduceMotion())
    }
    awaitFirstPicture(generation, placed: placed, tries: tries)
  }

  private func awaitFirstPicture(_ generation: UInt32, placed: Int, tries: Int) {
    swapTimer = after(Motion.firstPictureWait) { pane in
      guard pane.zooms.placings == placed, pane.lastDrawn.awaitsFirst(of: generation) else {
        return
      }
      guard tries > 0 else {
        pane.stills.forget(over: pane.metalLayer, shows: pane.leftOutDone)
        return
      }
      pane.askForPicture()
      pane.awaitFirstPicture(generation, placed: placed, tries: tries - 1)
    }
  }

  // The first picture of a generation that waits for sharper ones was drawn: it waits at most
  // ``Motion/sharpenWait`` more.
  private func waitForSharpening(_ generation: UInt32, placed: Int) {
    swapTimer?.cancel()
    swapTimer = after(Motion.sharpenWait) { pane in
      guard pane.zooms.placings == placed else {
        return
      }
      pane.lastDrawn.enough(generation)?()
    }
  }

  /// Acts on the pane after `wait` on its clock, unless cancelled first or the pane is gone.
  ///
  /// - Parameters:
  ///   - wait: How long.
  ///   - then: What to do.
  /// - Returns: The wait, for whoever keeps it to cancel.
  func after(_ wait: Duration, then: @escaping @MainActor (PicturePane) -> Void) -> Task<Void, Never> {
    // Unstructured: a wait that acts only while the pane stands; whoever keeps it cancels it as what it serves goes.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      then(self)
    }
  }
}
