import CoreGraphics
import EchoModel
import Foundation

extension ViewerWords {
  /// The zoom hint's words for a zoom, as a person sees it: "Fit", "Actual size", or how many times Fit it is
  /// (``ZoomHint``).
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  /// - Returns: The words.
  package static func zoomHint(_ value: CGFloat, fit: CGFloat) -> String {
    ZoomHint.figure(value, fit: fit, fitName: Self.fit, actualName: actualSizeHint)
  }

  /// What VoiceOver says of the picture, after its name: where the visit stands, then the zoom as the zoom hint says it
  /// (``zoomHint(_:fit:)``), and past Fit, where the middle of what shows stands on the display.
  ///
  /// - Parameters:
  ///   - chrome: The visit as its window draws it.
  ///   - zoom: The zoom.
  ///   - fit: The picture's Fit as a zoom, once known.
  ///   - restsAtActual: Whether it rests at 100% under a larger Fit, a zoom that counts as Fit.
  ///   - middle: The middle of what shows, as shares of the display across and down; nil at Fit.
  /// - Returns: What it says.
  package static func pictureValue(
    _ chrome: ViewerChromeState,
    zoom: PictureZoom,
    fit: CGFloat?,
    restsAtActual: Bool = false,
    middle: CGPoint? = nil
  ) -> String {
    let fit = fit ?? .zero
    let atFit = restsAtActual ? actualSizeHint : Self.fit
    let said = zoom == .fit ? atFit : zoomHint(zoom.value(fit: fit), fit: fit)
    guard zoom != .fit, let middle else {
      return String(
        localized: "\(chrome.status), \(said)",
        comment: "VoiceOver: the Mac's picture's value, where the visit stands, then how large it shows"
      )
    }
    let across = Int(round(middle.x * whole))
    let down = Int(round(middle.y * whole))
    return String(
      localized: "\(chrome.status), \(said), showing \(across)% across, \(down)% down",
      comment: """
        VoiceOver: the zoomed picture's value: where the visit stands, how large it shows, and where the middle of \
        what shows stands on the Mac's display, in percents from its left and its top
        """
    )
  }

  // A hundred percent.
  private static let whole: CGFloat = 100
}
