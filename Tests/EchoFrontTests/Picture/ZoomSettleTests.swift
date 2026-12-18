import CoreGraphics
import Testing

@testable import EchoFront

struct ZoomSettleTests {
  // What shows of the picture, in points.
  private let room = CGSize(width: 800, height: 600)

  @Test("a settle sent on while the picture shrinks never shows past its far edge, at the size it has then")
  func sentOnKeepsCovering() {
    let motion = ZoomSettle(
      fromScale: 1,
      toScale: 0.5,
      fromOffset: CGPoint(x: 800, y: 0),
      toOffset: .zero,
      speed: 0,
      drift: .zero,
      room: room,
      picture: CGSize(width: 1600, height: 1200),
      response: 0.34
    )
    for frame in 0...120 {
      let step = motion.step(at: CGFloat(frame) / 120)
      #expect(step.offset.x <= 1600 * step.scale - room.width + 0.001)
    }
  }

  @Test("a settle between scales a hair apart moves the offset on its own spring, not at the speed of a homothety")
  func nearScalesStayCalm() {
    let motion = ZoomSettle(
      fromScale: 0.5005,
      toScale: 0.5,
      fromOffset: CGPoint(x: 0, y: -150),
      toOffset: CGPoint(x: 0, y: -250),
      speed: 0.5,
      room: room,
      response: 0.34
    )
    #expect(abs(motion.drift(at: 0).y) < 2000)
    let first = motion.step(at: 1.0 / 120)
    #expect(abs(first.offset.y + 150) < 20)
  }

  private func spring(speed: CGFloat = 0) -> ZoomSettle {
    ZoomSettle(
      fromScale: 2,
      toScale: 1,
      fromOffset: CGPoint(x: 100, y: 40),
      toOffset: CGPoint(x: 20, y: 0),
      speed: speed,
      room: room,
      response: 0.4
    )
  }

  @Test("a settle starts where the zoom was let go")
  func startsWhereLetGo() {
    let motion = spring()
    let start = motion.step(at: 0)
    #expect(start.scale == 2)
    #expect(start.offset == CGPoint(x: 100, y: 40))
    #expect(!start.rests)
  }

  @Test("a settle comes to rest exactly where it rests, and says so")
  func restsAtTarget() {
    let motion = spring()
    let end = motion.step(at: 2)
    #expect(end.rests)
    #expect(end.scale == 1)
    #expect(end.offset == CGPoint(x: 20, y: 0))
  }

  @Test("a settle never passes its target on the way, at any speed toward it it is handed")
  func neverPasses() {
    for speed in [0, -1, -5, -40] as [CGFloat] {
      var last: CGFloat = 2
      for step in 0...30 {
        let motion = spring(speed: speed)
        let scale = motion.step(at: CGFloat(step) / 30).scale
        #expect(scale >= 1)
        #expect(scale <= last)
        last = scale
      }
    }
  }

  @Test("a settle handed a speed away from its rest slows and turns back within a twentieth, never stopping at once")
  func turnsBack() {
    for speed in [1, 4, 40] as [CGFloat] {
      let motion = spring(speed: speed)
      #expect(motion.speed(at: 0) > 0)
      #expect(motion.speed(at: 0) <= speed)
      let farthest =
        (0...400)
        .map { motion.step(at: CGFloat($0) / 400).scale }
        .max() ?? .zero
      #expect(farthest > 2)
      #expect(log(farthest / 2) <= 0.05 + 0.000_001)
    }
  }

  @Test("a settle sent on to another rest keeps how fast what shows moves, its scale's speed and its offset's")
  func sentOnKeepsItsSpeed() {
    let first = ZoomSettle(
      fromScale: 1,
      toScale: 1.5,
      fromOffset: .zero,
      toOffset: CGPoint(x: 300, y: 0),
      speed: 0,
      room: room,
      response: 0.34
    )
    let now = first.step(at: 0.1)
    let onward = ZoomSettle(
      fromScale: now.scale,
      toScale: 1.5,
      fromOffset: now.offset,
      toOffset: CGPoint(x: 300, y: 200),
      speed: first.speed(at: 0.1),
      drift: first.drift(at: 0.1),
      room: room,
      response: 0.34
    )
    let before = first.drift(at: 0.1)
    let after = onward.drift(at: 0)
    #expect(hypot(after.x - before.x, after.y - before.y) < 0.001)
    #expect(abs(onward.speed(at: 0) - first.speed(at: 0.1)) < 0.000_001)
  }

  @Test("a zoom in and the same zoom out are as far along at every moment, as halving and doubling are one way")
  func movesInLog() {
    let zoomIn = ZoomSettle(
      fromScale: 0.25,
      toScale: 1,
      fromOffset: .zero,
      toOffset: .zero,
      speed: 0,
      room: room,
      response: 0.34
    )
    let zoomOut = ZoomSettle(
      fromScale: 1,
      toScale: 0.25,
      fromOffset: .zero,
      toOffset: .zero,
      speed: 0,
      room: room,
      response: 0.34
    )
    for time in [0.02, 0.1, 0.2] as [CGFloat] {
      let grown = log(zoomIn.step(at: time).scale / 0.25)
      let shrunk = log(1 / zoomOut.step(at: time).scale)
      #expect(abs(grown - shrunk) < 0.000_001)
    }
  }

  @Test("the point of the picture that shows in the same place at both ends stays there all the way")
  func pointStaysStill() {
    // A point of the picture's view as laid out, and where it shows from the scroll view's top left at both ends.
    let point = CGPoint(x: 300, y: 200)
    let shows = CGPoint(x: 120, y: 90)
    let motion = ZoomSettle(
      fromScale: 0.5,
      toScale: 2,
      fromOffset: CGPoint(x: point.x * 0.5 - shows.x, y: point.y * 0.5 - shows.y),
      toOffset: CGPoint(x: point.x * 2 - shows.x, y: point.y * 2 - shows.y),
      speed: 1.5,
      room: room,
      response: 0.34
    )
    for step in 0...40 {
      let now = motion.step(at: CGFloat(step) / 100)
      #expect(abs(point.x * now.scale - now.offset.x - shows.x) < 0.000_1)
      #expect(abs(point.y * now.scale - now.offset.y - shows.y) < 0.000_1)
    }
  }

  @Test("a settle with nothing left to move rests at once")
  func restsAtOnce() {
    let still = ZoomSettle(
      fromScale: 1,
      toScale: 1,
      fromOffset: .zero,
      toOffset: .zero,
      speed: 0,
      room: room,
      response: 0.34
    )
    #expect(still.step(at: 0).rests)
  }

  @Test("a settle rests once what shows is within a quarter point of its rest and slower than 4 points a second")
  func restsOnWhatShows() {
    let motion = ZoomSettle(
      fromScale: 1,
      toScale: 1.08,
      fromOffset: .zero,
      toOffset: CGPoint(x: 20, y: 10),
      speed: 0,
      room: room,
      response: 0.34,
      snap: 0.26
    )
    var time: CGFloat = 0
    var step = motion.step(at: time)
    while !step.rests {
      time += 0.001
      step = motion.step(at: time)
    }
    let before = motion.step(at: time - 0.001)
    #expect(time < 0.4)
    #expect(abs(before.scale - 1.08) * room.width + abs(before.offset.x - 20) < 1)
  }

  @Test("a snap onto a stop takes the short response, a long move the long one, and one between a response between")
  func responseGoesWithTheMove() {
    func response(to scale: CGFloat) -> CGFloat {
      ZoomSettle(
        fromScale: 1,
        toScale: scale,
        fromOffset: .zero,
        toOffset: .zero,
        speed: 0,
        room: room,
        response: 0.34,
        snap: 0.26
      )
      .response
    }
    #expect(response(to: 1.02) == 0.26)
    #expect(response(to: 3) == 0.34)
    #expect(response(to: 1.2) > 0.26 && response(to: 1.2) < 0.34)
  }

  @Test("a settle turned back never pulls the picture off an edge of what shows that it covers")
  func keepsCovering() {
    let picture = CGSize(width: 1600, height: 1000)
    let motion = ZoomSettle(
      fromScale: 1,
      toScale: 1,
      fromOffset: CGPoint(x: 0, y: 100),
      toOffset: CGPoint(x: 200, y: 100),
      speed: 0,
      drift: CGPoint(x: -3000, y: 0),
      room: room,
      picture: picture,
      response: 0.34
    )
    for step in 0...100 {
      #expect(motion.step(at: CGFloat(step) / 200).offset.x >= 0)
    }
    #expect(motion.drift(at: 0).x < 0)
  }

  @Test("a settle tells how fast its scale grows at any moment, as a share of itself a second")
  func tellsItsSpeed() {
    let motion = spring(speed: -1)
    let moment: CGFloat = 0.0001
    for time in [0.02, 0.1, 0.3] as [CGFloat] {
      let before = motion.step(at: time - moment).scale
      let after = motion.step(at: time + moment).scale
      let grows = (after - before) / (2 * moment) / motion.step(at: time).scale
      #expect(abs(motion.speed(at: time) - grows) < 0.001)
    }
    #expect(abs(motion.speed(at: 2)) < 0.000_001)
  }

  @Test("a settle starts at the speed it is handed, so one sent on keeps the speed the one before had")
  func startsAtItsSpeed() {
    let shrinking = spring(speed: -1)
    #expect(abs(shrinking.speed(at: 0) + 1) < 0.000_001)
    let first = ZoomSettle(
      fromScale: 1,
      toScale: 2,
      fromOffset: .zero,
      toOffset: .zero,
      speed: 0,
      room: room,
      response: 0.4
    )
    let now = first.step(at: 0.1)
    let sentOn = ZoomSettle(
      fromScale: now.scale,
      toScale: 4,
      fromOffset: now.offset,
      toOffset: .zero,
      speed: first.speed(at: 0.1),
      room: room,
      response: 0.4
    )
    #expect(abs(sentOn.speed(at: 0) - first.speed(at: 0.1)) < 0.000_001)
  }

  @Test("a settle handed a speed is farther along early than one handed none")
  func speedCarries() {
    let quick = spring(speed: -3)
    let still = spring()
    #expect(quick.step(at: 0.05).scale < still.step(at: 0.05).scale)
  }
}
