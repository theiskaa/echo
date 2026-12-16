import CoreGraphics
import EchoUI
import SwiftUI
import Testing

@testable import EchoApp

struct FramePathTests {
  private let path = FramePath(
    from: CGRect(x: 0, y: 0, width: 1512, height: 982),
    to: CGRect(x: 125, y: 79, width: 1262, height: 872),
    duration: 0.5
  )

  @Test("the way starts at the frame it sets off from and ends exactly at the frame it goes to, and stays there")
  func ends() {
    #expect(path.frame(at: 0) == path.from)
    #expect(path.frame(at: path.duration) == path.to)
    #expect(path.frame(at: path.duration * 2) == path.to)
  }

  @Test("it moves one way only, most of it early, as the strong curve eases out")
  func easesOut() {
    let moments = stride(from: 0.0, through: path.duration, by: path.duration / 50)
    let widths = moments.map { path.frame(at: $0).width }
    let steps = zip(widths, widths.dropFirst())
    #expect(steps.allSatisfy { $0 >= $1 })
    let half = path.frame(at: path.duration / 2).width
    #expect(path.from.width - half > (path.from.width - path.to.width) * 0.75)
  }

  @Test("with no time to take, it is at the frame it goes to at once")
  func noTime() {
    let atOnce = FramePath(from: path.from, to: path.to, duration: 0)
    #expect(atOnce.frame(at: 0) == path.to)
  }

  @Test("a slide is on the sidebar's spring until it settles, then exactly at the frame it goes to; at once when still")
  func slide() {
    let slide = FramePath.slide(from: path.from, to: path.to, still: false)
    let settled = Motion.slideSpring.settlingDuration
    #expect(slide.duration == settled)
    for moment in stride(from: 0.0, to: settled, by: settled / 40) {
      let share = Motion.slideSpring.value(target: 1.0, time: moment)
      let width = path.from.width + (path.to.width - path.from.width) * share
      #expect(abs(slide.frame(at: moment).width - width) < 1e-9)
    }
    #expect(slide.frame(at: settled) == path.to)
    let still = FramePath.slide(from: path.from, to: path.to, still: true)
    #expect(still.frame(at: 0) == path.to)
  }

  @Test("a slide that sets off moving the other way keeps going that way at first, then ends exactly at its frame")
  func slideKeepsSpeed() {
    // Growing wider at 900 points a second, where the slide goes narrower.
    let back = CGRect.AnimatableData(.init(0, 0), .init(900, 0))
    let slide = FramePath.slide(from: path.from, to: path.to, still: false, velocity: back)
    let speed = slide.velocity(at: 0)
    #expect(abs(speed.first.first - back.first.first) < 1e-9)
    #expect(abs(speed.second.first - back.second.first) < 1e-9)
    #expect(slide.frame(at: 0.01).width > path.from.width)
    #expect(slide.duration >= Motion.slideSpring.settlingDuration)
    #expect(slide.frame(at: slide.duration) == path.to)
    #expect(slide.velocity(at: slide.duration) == .zero)
    let still = FramePath.slide(from: path.from, to: path.to, still: true, velocity: back)
    #expect(still.velocity(at: 0) == .zero)
  }
}
