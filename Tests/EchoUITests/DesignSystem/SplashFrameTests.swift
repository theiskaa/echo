import Foundation
import SwiftUI
import Testing

@testable import EchoUI

struct SplashFrameTests {
  // The settled splash at 14 moments on its way to three landings, to two places: the landing's two words, the time,
  // the ring's middle, radius, width and opacity, the disc's place and radius, its gap, the hole's radius and the
  // landing's ink; "-" where a part isn't drawn.
  private static let settled = """
    mac first 0.10 - - 6.58 0.44 430.00 304.00 22.27 27.33 - 0.00
    mac first 0.20 - - 10.45 1.00 430.00 304.00 35.35 43.39 - 0.00
    mac first 0.36 - - 11.21 1.00 430.00 304.00 37.94 46.56 - 0.00
    mac first 0.50 442.10 37.37 11.04 1.00 417.90 304.00 37.37 45.87 - 0.00
    mac first 0.80 448.93 37.40 11.05 1.00 411.07 304.00 37.40 45.90 - 0.00
    mac first 0.94 447.65 35.22 35.22 1.00 412.35 304.00 35.22 43.22 - 0.00
    mac first 1.02 446.83 33.66 33.66 1.00 413.17 304.00 33.66 41.31 - 0.00
    mac first 1.10 446.47 46.32 13.38 1.00 413.22 302.67 33.55 41.09 34.44 0.00
    mac first 1.20 442.79 81.13 12.28 0.87 414.07 278.79 31.66 37.27 70.35 0.00
    mac first 1.30 434.03 155.19 14.35 0.41 416.34 215.21 27.13 28.49 142.33 0.87
    mac first 1.40 430.35 315.77 17.02 0.26 417.19 191.33 25.60 25.67 300.25 1.00
    mac first 1.46 430.01 495.35 18.96 0.25 417.24 190.00 25.52 25.52 477.88 1.00
    mac first 1.54 - - 19.67 0.25 417.24 190.00 25.52 25.52 559.43 1.00
    mac first 1.60 - - 19.67 0.25 417.24 190.00 25.52 25.52 559.43 1.00
    iphone first 0.10 - - 7.35 0.44 201.00 437.00 24.89 30.54 - 0.00
    iphone first 0.20 - - 11.67 1.00 201.00 437.00 39.51 48.49 - 0.00
    iphone first 0.36 - - 12.53 1.00 201.00 437.00 42.40 52.04 - 0.00
    iphone first 0.50 214.53 41.77 12.34 1.00 187.47 437.00 41.77 51.26 - 0.00
    iphone first 0.80 222.16 41.80 12.35 1.00 179.84 437.00 41.80 51.30 - 0.00
    iphone first 0.94 220.73 39.36 39.36 1.00 181.27 437.00 39.36 48.31 - 0.00
    iphone first 1.02 219.82 37.62 37.62 1.00 182.18 437.00 37.62 46.17 - 0.00
    iphone first 1.10 219.41 50.72 14.82 1.00 182.22 435.24 37.56 46.00 37.40 0.00
    iphone first 1.20 215.30 85.70 13.54 0.87 182.70 403.61 36.55 43.01 73.66 0.00
    iphone first 1.30 205.51 157.26 15.67 0.41 183.99 319.39 33.97 35.68 143.09 0.87
    iphone first 1.40 201.40 305.73 18.38 0.26 184.47 287.76 33.05 33.14 288.85 1.00
    iphone first 1.46 201.01 465.95 20.33 0.25 184.50 286.00 33.00 33.00 447.12 1.00
    iphone first 1.54 - - 21.05 0.25 184.50 286.00 33.00 33.00 518.46 1.00
    iphone first 1.60 - - 21.05 0.25 184.50 286.00 33.00 33.00 518.46 1.00
    mac every 0.10 - - 6.58 0.44 430.00 304.00 22.27 27.33 - 0.00
    mac every 0.20 - - 10.45 1.00 430.00 304.00 35.35 43.39 - 0.00
    mac every 0.36 - - 11.21 1.00 430.00 304.00 37.94 46.56 - 0.00
    mac every 0.50 442.10 37.37 11.04 1.00 417.90 304.00 37.37 45.87 - 0.00
    mac every 0.80 448.93 37.40 11.05 1.00 411.07 304.00 37.40 45.90 - 0.00
    mac every 0.94 447.65 35.22 35.22 1.00 412.35 304.00 35.22 43.22 - 0.00
    mac every 1.02 446.83 33.66 33.66 1.00 413.17 304.00 33.66 41.31 - 0.00
    mac every 1.10 446.47 46.32 13.38 1.00 400.17 302.91 31.05 37.87 34.44 0.00
    mac every 1.20 442.79 81.13 12.28 0.87 361.96 297.09 24.79 29.71 70.35 0.00
    mac every 1.30 434.03 155.19 14.35 0.41 282.03 272.71 15.12 17.42 142.33 0.00
    mac every 1.40 430.35 315.77 17.02 0.26 159.33 209.11 6.24 6.67 300.25 0.68
    mac every 1.46 430.01 495.35 18.96 0.25 98.26 176.76 3.96 4.06 477.88 0.98
    mac every 1.54 - - 19.67 0.25 60.30 160.12 3.01 3.01 559.43 1.00
    mac every 1.60 - - 19.67 0.25 60.00 160.00 3.00 3.00 559.43 1.00
    """

  private struct Opening {
    let name: String
    let room: CGSize
    let unit: CGFloat
    let landing: SplashFrame.Circle
    let rides: Bool

    func frame(at time: Double) -> SplashFrame {
      SplashFrame(at: time, in: room, unit: unit, landing: landing, rides: rides)
    }
  }

  private static let mac = CGSize(width: 860, height: 608)
  private static let openings = [
    Opening(
      name: "mac first",
      room: mac,
      unit: 1.7,
      landing: SplashFrame.Circle(center: CGPoint(x: 417.24, y: 190), radius: 25.52),
      rides: false
    ),
    Opening(
      name: "iphone first",
      room: CGSize(width: 402, height: 874),
      unit: 1.9,
      landing: SplashFrame.Circle(center: CGPoint(x: 184.5, y: 286), radius: 33),
      rides: false
    ),
    Opening(
      name: "mac every",
      room: mac,
      unit: 1.7,
      landing: SplashFrame.Circle(center: CGPoint(x: 60, y: 160), radius: 3),
      rides: true
    ),
  ]

  // Every sixtieth of a second to past the end.
  private static let refreshes = Array(stride(from: 0, through: 1.65, by: 1.0 / 60))

  @Test("every part stands where the settled splash has it, at each of its 42 moments")
  func asSettled() throws {
    let rows = Self.settled.split(separator: "\n")
      .map { row in
        row.split(separator: " ")
          .map(String.init)
      }
    #expect(rows.count == 42)
    for row in rows {
      let opening = try #require(Self.openings.first { $0.name == row[0...1].joined(separator: " ") })
      let time = try #require(Double(row[2]))
      let frame = opening.frame(at: time)
      let drawn: [CGFloat?] = [
        frame.ring?.center.x, frame.ring?.radius, frame.ringWidth, CGFloat(frame.ringOpacity),
        frame.disc.center.x, frame.disc.center.y, frame.disc.radius, frame.gap,
        frame.hole?.radius, CGFloat(frame.landedInk),
      ]
      let words = drawn.map { $0.map { String(format: "%.2f", Double($0)) } ?? "-" }
      #expect(words == Array(row[3...]), "\(opening.name) at \(time)")
    }
  }

  @Test("the ring never shrinks once it opens, and is past every corner before it goes")
  func ringOnlyGrows() {
    for opening in Self.openings {
      let radii = Self.refreshes.filter { $0 >= SplashTiming.open }
        .compactMap { opening.frame(at: $0).ring?.radius }
      let steps = zip(radii, radii.dropFirst())
      #expect(radii.count > 20)
      #expect(steps.allSatisfy { $0 < $1 })
      let gone = opening.frame(at: SplashTiming.end)
      #expect(gone.ring == nil)
      #expect((gone.hole?.radius ?? 0) > hypot(opening.room.width, opening.room.height) / 2)
    }
  }

  @Test("a press goes to the page only once it has shown for 0.4 s, hurried or not")
  func pressesWaitForThePage() {
    for calm in [false, true] {
      let through = SplashTiming.letsThrough(calm: calm)
      #expect(through == SplashTiming.opens(calm: calm) + 0.4)
      #expect(SplashTiming.hurries(calm: calm) < through)
    }
    for opening in Self.openings {
      let covered = Self.refreshes.filter { opening.frame(at: $0).hole == nil }
      #expect(covered.allSatisfy { $0 < SplashTiming.letsThrough(calm: false) })
    }
  }

  @Test("the disc is exactly on its landing as the page's own shows under it, and to the end")
  func endsOnItsLanding() {
    for opening in Self.openings {
      for time in [SplashTiming.lands(rides: opening.rides), SplashTiming.ends(rides: opening.rides)] {
        let frame = opening.frame(at: time)
        #expect(abs(frame.disc.center.x - opening.landing.center.x) < 0.001)
        #expect(abs(frame.disc.center.y - opening.landing.center.y) < 0.001)
        #expect(abs(frame.disc.radius - opening.landing.radius) < 0.001)
        #expect(frame.landedInk > 0.999)
      }
    }
  }

  @Test("with nowhere to land the disc fades where it is as the ring opens")
  func fadesWithNoLanding() {
    let opened = SplashFrame(at: SplashTiming.open, in: Self.mac, unit: 1.7, landing: nil, rides: false)
    let faded = SplashFrame(
      at: SplashTiming.open + SplashTiming.leaveFor,
      in: Self.mac,
      unit: 1.7,
      landing: nil,
      rides: false
    )
    #expect(opened.discOpacity == 1)
    #expect(faded.discOpacity == 0)
    #expect(abs(faded.disc.center.x - opened.disc.center.x) < 1)
    #expect(faded.disc.center.y == opened.disc.center.y)
  }

  @Test("a landing that goes on the way leaves the disc where it was, and it has faded by the end")
  func fadesWhereItsLandingWent() {
    let way = Self.openings[2]
    for gone in [1.2, 1.5] {
      let before = way.frame(at: gone)
      let after = [gone, gone + 0.05, SplashTiming.endRiding].map { time in
        SplashFrame(at: time, in: way.room, unit: way.unit, landing: way.landing, rides: way.rides, gone: gone)
      }
      #expect(after.allSatisfy { $0.disc == before.disc })
      #expect(after[0].discOpacity == 1)
      #expect(after[1].discOpacity < 1)
      #expect(after[2].discOpacity == 0)
      #expect(after[1].ring == way.frame(at: gone + 0.05).ring)
    }
  }
}
