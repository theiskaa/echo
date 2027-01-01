import CoreGraphics
import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct PicturePinchTests {
  // A Mac's screen at 16:10 in its pixels and points, and a room in an iPad's window that leaves the picture a margin
  // and no place for a pad, so it stands centred with the keys row under it.
  private let display = CGSize(width: 2560, height: 1600)
  private let points = CGSize(width: 1440, height: 900)
  private let room = PictureRoom(whole: CGSize(width: 804, height: 680), row: 48)
  private let nativeScale: CGFloat = 2

  // Where the picture stands at Fit, centred with its row, and past Fit, all the room above the row.
  private var fitted: CGRect {
    room.fitted(display: display)
  }
  private var whole: (frame: CGRect, shown: CGSize) {
    (CGRect(origin: .zero, size: room.fitting), room.fitting)
  }

  // Where the pinch's anchor shows on the stage at a zoom, as the stage stands the picture for it: in its frame at
  // Fit and under it, all the room above the row past it.
  private func anchorShows(_ pinch: PicturePinch, at zoom: CGFloat, fit: CGFloat) -> CGPoint {
    let stands: (frame: CGRect, shown: CGSize) = zoom > fit ? whole : (fitted, fitted.size)
    let scale = pinch.scale(for: zoom)
    let offset = pinch.offset(scale: scale, picture: fitted.size, in: stands.frame, shown: stands.shown, coverTop: 0)
    return CGPoint(
      x: stands.frame.minX - offset.x + pinch.anchor.x * fitted.width * scale,
      y: stands.frame.minY - offset.y + pinch.anchor.y * fitted.height * scale
    )
  }

  @Test("a pinch on a narrow picture a fold stands on one side starts from there, and rests there wherever it is asked")
  func startsPastFold() {
    let tall = CGSize(width: 900, height: 1600)
    let folded = PictureRoom(whole: CGSize(width: 935, height: 560), row: 48, foldDown: 447.5...487.5)
    let from = folded.fitted(display: tall)
    let fit = from.width / tall.width
    let at = CGPoint(x: from.midX, y: from.midY)
    let pinch = PicturePinch(
      anchor: CGPoint(x: 0.5, y: 0.5),
      from: fit,
      laidOut: fit,
      shown: fit,
      at: at,
      lead: folded.lead(display: tall)
    )
    let stage = CGRect(origin: .zero, size: folded.screen)
    let scale = pinch.scale(for: fit * 1.02)
    let offset = pinch.offset(scale: scale, picture: from.size, in: stage, shown: stage.size, coverTop: 0)
    #expect(abs(from.width * scale / 2 - offset.x - at.x) < 3)
    let layout = StageLayout(
      room: stage.size,
      zoom: fit * 1.02,
      display: tall,
      points: tall,
      nativeScale: 3,
      lead: folded.lead(display: tall)
    )
    for wanted in [-900, offset.x, 900] {
      #expect(abs(layout.offset(CGPoint(x: wanted, y: 0), room: stage.size).x - offset.x) < 1)
    }
  }

  @Test("a pinch keeps a picture centred at Fit under the fingers as it leaves Fit's frame for all its room")
  func anchorHoldsThroughFit() {
    let fit = fitted.width / points.width
    let at = CGPoint(x: fitted.midX, y: fitted.midY)
    let pinch = PicturePinch(anchor: CGPoint(x: 0.5, y: 0.5), from: fit, laidOut: fit, shown: fit, at: at)
    var drift: CGFloat = 0
    for step in 0...100 {
      let zoom = fit * (0.95 + CGFloat(step) / 100 * 0.15)
      let shows = anchorShows(pinch, at: zoom, fit: fit)
      drift = max(drift, hypot(shows.x - at.x, shows.y - at.y))
    }
    #expect(drift < 1)
    let target = fit * 1.1
    let layout = StageLayout(
      room: whole.frame.size,
      shown: whole.shown,
      zoom: target,
      display: display,
      points: points,
      nativeScale: nativeScale
    )
    let landing = ZoomLanding(
      pinch,
      at: target,
      stands: whole,
      scroll: layout.scroll,
      picture: fitted.size,
      coverTop: 0,
      middle: nil
    )
    let rests = CGPoint(
      x: landing.frame.minX - landing.offset.x + pinch.anchor.x * layout.size.width,
      y: landing.frame.minY - landing.offset.y + pinch.anchor.y * layout.size.height
    )
    #expect(hypot(rests.x - at.x, rests.y - at.y) < 1)
  }
}
