import CoreGraphics
import EchoViewer
import EchoWire

/// When a new generation's pictures take the place of the still that stands for the picture before, and how: one rule
/// on every screen, judged at the zoom the view comes to rest at, so a frame gets the same answer whenever it lands in
/// a zoom's settle. A picture as fine as what stands takes its place: no coarser than the still's own encoding by more
/// than one of the Mac's sharpening steps, and coarser by more for each doubling of the pixels it brings, as a
/// magnified still is soft whatever its encoding. So the view never goes blocky after being smooth, then sharp again.
/// Where the still covers too little of the new part, as after a long pan, the first picture shows at once; one that
/// changes what shows, as typing, shows at once without a fade, which would blend two moments of it. The wait for a
/// fine one ends ``Motion/sharpenWait`` after the first. Pure.
package enum StillSwap {
  /// The coarsest encoding that always takes a still's place: within one step of the Mac's sharpening of a still
  /// screen.
  package static let detailed: UInt8 = 26
  /// How much coarser than what stands a picture of as many pixels may be: one of the Mac's sharpening steps, which
  /// are each at least 4 finer.
  package static let step: CGFloat = 4
  /// How much coarser still for each doubling of the pixels it brings: 6 doubles the encoder's quantiser step, so a
  /// picture twice as fine across, coarser by that, keeps about as much of each stroke.
  package static let doubling: CGFloat = 6
  /// The share of the new part a still may leave to the whole picture under it or to nothing, before the new part's
  /// first picture shows at once: past it, waiting hides more new place than it keeps sharp.
  package static let exposed: CGFloat = 0.25
  // The encoder's coarsest.
  private static let coarsest: CGFloat = 51

  /// What stands for the picture before, as the new generation's pictures judge it.
  package struct Standing: Equatable, Sendable {
    /// Its pixels for each of the screen's where it shows at the zoom the view rests at, up to one; none where that
    /// isn't known, which judges nothing.
    package var detail: CGFloat
    /// How finely the picture it is of was encoded.
    package var qp: UInt8
    /// How much of the new part it covers, as a share of the new part's area.
    package var covers: CGFloat

    /// Creates it.
    ///
    /// - Parameters:
    ///   - detail: Its pixels for each of the screen's where it shows at the zoom the view rests at.
    ///   - qp: How finely the picture it is of was encoded.
    ///   - covers: How much of the new part it covers, as a share of the new part's area.
    package init(detail: CGFloat, qp: UInt8, covers: CGFloat) {
      self.detail = min(detail, 1)
      self.qp = qp
      self.covers = covers
    }

    /// What a still `pixels` across, showing `region` of the display, stands as for a new generation that shows
    /// `part` of it.
    ///
    /// - Parameters:
    ///   - pixels: The still's pixels across.
    ///   - region: The part of the display it shows; nil for all of it.
    ///   - qp: How finely the picture it is of was encoded.
    ///   - part: The part the new generation shows; nil for all of the display.
    ///   - spans: How many of the screen's pixels across a part of the display spans at the zoom the view rests at.
    package init(pixels: CGFloat, region: Region?, qp: UInt8, over part: Region?, spans: (Region?) -> CGFloat) {
      let screen = spans(region)
      let new = PictureParts.share(part)
      let overlap = new.intersection(PictureParts.share(region))
      let area = new.width * new.height
      let covers = area > 0 && !overlap.isNull ? overlap.width * overlap.height / area : 0
      self.init(detail: screen > 0 ? pixels / screen : .zero, qp: qp, covers: covers)
    }
  }

  /// How a picture of the new generation shows, where it may.
  package enum Reveal: Equatable, Sendable {
    /// It may not take the still's place yet.
    case wait
    /// It fades in over the still.
    case fade
    /// It shows at once.
    case cut
  }

  /// The coarsest encoding a picture of the new generation may have and take the place of what stands; nil where its
  /// first picture does, however coarse.
  ///
  /// - Parameters:
  ///   - standing: What stands for the picture before; nil for nothing.
  ///   - detail: The new generation's pixels for each of the screen's where it shows at the zoom the view rests at.
  /// - Returns: The encoding.
  package static func bar(over standing: Standing?, detail: CGFloat) -> UInt8? {
    guard let standing, standing.covers >= 1 - exposed, standing.detail > 0 else {
      return nil
    }
    let gain = max(1, min(detail, 1) / standing.detail)
    let allowed = CGFloat(standing.qp) + step + doubling * log2(gain)
    return UInt8(min(coarsest, max(CGFloat(detailed), allowed.rounded(.down))))
  }

  /// How a picture of the new generation shows.
  ///
  /// - Parameters:
  ///   - picture: The frame drawn.
  ///   - bar: The coarsest encoding that takes the still's place (``bar(over:detail:)``); nil for any.
  /// - Returns: Whether it waits, fades in or shows at once.
  package static func reveal(_ picture: PictureTag, bar: UInt8?) -> Reveal {
    guard !picture.isChange else {
      return .cut
    }
    guard let bar, picture.qp > bar else {
      return .fade
    }
    return .wait
  }
}
