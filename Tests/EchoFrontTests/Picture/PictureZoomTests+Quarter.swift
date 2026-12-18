import CoreGraphics
import Testing

@testable import EchoFront

extension PictureZoomTests {
  // The sizes a run of steps goes through from `start`, until it stops moving.
  private func steps(from start: CGFloat, fit: CGFloat, in zoomingIn: Bool) -> [CGFloat] {
    var sizes: [CGFloat] = []
    var now = start
    for _ in 0..<20 {
      let next = PictureZoom.quarterStep(from: now, fit: fit, in: zoomingIn)
        .value(fit: fit)
      guard abs(next - now) > 0.0001 else {
        break
      }
      sizes.append(next)
      now = next
    }
    return sizes
  }

  @Test("a Mac's Zoom In goes up a quarter at a time from Fit, stops on 100%, and ends at twice the Mac's size")
  func quarterIn() {
    let sizes = steps(from: 0.4, fit: 0.4, in: true)
    let expected: [CGFloat] = [0.5, 0.625, 0.78125, 1, 1.25, 1.5625, 2]
    #expect(sizes.count == expected.count)
    for (size, want) in zip(sizes, expected) {
      #expect(abs(size - want) < 0.0001)
    }
  }

  @Test("a Mac's Zoom Out goes down a quarter at a time, stops on 100%, and lands on Fit rather than just over it")
  func quarterOut() {
    let sizes = steps(from: 2, fit: 0.4, in: false)
    let expected: [CGFloat] = [1.6, 1.28, 1, 0.8, 0.64, 0.512, 0.4]
    #expect(sizes.count == expected.count)
    for (size, want) in zip(sizes, expected) {
      #expect(abs(size - want) < 0.0001)
    }
    #expect(PictureZoom.quarterStep(from: 0.512, fit: 0.4, in: false) == .fit)
  }

  @Test("a step that would end just short of 100% lands on it, and one from 100% leaves it")
  func quarterNearStop() {
    #expect(PictureZoom.quarterStep(from: 0.82, fit: 0.4, in: true) == .zoomed(1))
    #expect(PictureZoom.quarterStep(from: 1, fit: 0.4, in: true) == .zoomed(1.25))
    #expect(PictureZoom.quarterStep(from: 1.005, fit: 0.4, in: false) == .zoomed(0.8 * 1.005))
  }

  @Test("where Fit is past 100% or at the most, neither way goes anywhere from Fit")
  func quarterSmallMac() {
    #expect(PictureZoom.quarterStep(from: 2.5, fit: 2.5, in: true) == .fit)
    #expect(PictureZoom.quarterStep(from: 2.5, fit: 2.5, in: false) == .fit)
    #expect(PictureZoom.quarterStep(from: 1.2, fit: 1.2, in: true) == .zoomed(1.5))
  }

  @Test("on a Mac a zoom let go between stops whose windows overlap rests where it is, and near them on the nearer")
  func restsBetweenNearStops() {
    let fit: CGFloat = 0.9
    #expect(PictureZoom.landing(1.6, fit: fit, restsBetween: true) == .zoomed(1.6))
    #expect(PictureZoom.landing(1.6, fit: fit) == .zoomed(1))
    #expect(PictureZoom.landing(0.94, fit: fit, restsBetween: true) == .fit)
    #expect(PictureZoom.landing(0.96, fit: fit, restsBetween: true) == .zoomed(1))
    #expect(PictureZoom.landing(1.05, fit: fit, restsBetween: true) == .zoomed(1))
  }
}
