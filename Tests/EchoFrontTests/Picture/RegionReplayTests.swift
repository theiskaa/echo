import CoreGraphics
import Testing

@testable import EchoFront

/// One trace of a zoomed view panning, gliding, resting, zooming and going back to Fit, through the rules that decide
/// what the Mac is asked for, each part rounded to a thousandth, so a move of the rules that changes any ask shows.
struct RegionReplayTests {
  private func rounded(_ value: CGFloat) -> Double {
    let thousandths = Double(value) * 1_000
    return thousandths.rounded() / 1_000
  }

  private func part(_ ask: RegionAsk) -> [Double] {
    guard let part = ask.part else {
      return [-1, rounded(ask.pixels.width), rounded(ask.pixels.height)]
    }
    return [part.minX, part.minY, part.width, part.height, ask.pixels.width, ask.pixels.height].map(rounded)
  }

  @Test("a pan, a glide, a rest, a zoom and Fit ask for the same parts, and nothing more while still")
  func trace() {
    var ask = RegionAsk()
    var taken: [Double] = []
    let picture = CGSize(width: 5_120, height: 2_880)
    var shown = CGRect(x: 0.2, y: 0.3, width: 0.3, height: 0.25)
    taken.append(ask.ask(shown: shown, zoom: 1, picture: picture) ? 1 : 0)
    taken += part(ask)
    for step in 0..<12 {
      shown.origin.x += 0.01
      let heading = CGPoint(x: step < 6 ? 1 : 0, y: 0)
      taken.append(ask.ask(shown: shown, zoom: 1, picture: picture, heading: heading) ? 1 : 0)
    }
    taken += part(ask)
    for _ in 0..<3 {
      taken.append(ask.ask(shown: shown, zoom: 1, picture: picture) ? 1 : 0)
    }
    for zoom in [CGFloat(1.1), 1.2, 1.4] {
      let grown = CGRect(x: shown.minX, y: shown.minY, width: shown.width / zoom, height: shown.height / zoom)
      taken.append(ask.ask(shown: grown, zoom: zoom, picture: picture) ? 1 : 0)
      taken += part(ask)
    }
    let most = CGRect(x: 0.05, y: 0.05, width: 0.85, height: 0.9)
    taken.append(ask.ask(shown: most, zoom: 1, picture: picture) ? 1 : 0)
    taken += part(ask)
    taken.append(ask.ask(shown: nil, zoom: 0.4, picture: CGSize(width: 2_048, height: 1_152)) ? 1 : 0)
    taken += part(ask)
    ask.forget()
    taken.append(ask.ask(shown: nil, zoom: 0.4, picture: CGSize(width: 2_048, height: 1_152)) ? 1 : 0)
    var move = MoveAsk()
    let want = MoveAsk.Want(shown: shown, zoom: 1, picture: picture, heading: CGPoint(x: 1, y: 0))
    let bare = MoveAsk.Cover(shown, drawn: nil, whole: false)
    let all = MoveAsk.Cover(shown, drawn: CGRect(x: 0, y: 0, width: 1, height: 1), whole: true)
    taken.append(move.moved(want, cover: bare, at: .zero, answer: AskTime.first) ? 1 : 0)
    move.asked()
    taken.append(move.moved(want, cover: bare, at: .milliseconds(16), answer: AskTime.first) ? 1 : 0)
    move.started()
    taken.append(move.moved(want, cover: all, at: .milliseconds(33), answer: AskTime.first) ? 1 : 0)
    taken.append(move.rests() == nil ? 0 : 1)
    taken.append(move.rests() == nil ? 0 : 1)
    let drawn = CGRect(x: 0.1, y: 0.1, width: 0.5, height: 0.5)
    for (inside, whole) in [(CGRect(x: 0.2, y: 0.2, width: 0.2, height: 0.2), false), (shown, false), (shown, true)] {
      taken.append(MoveAsk.covers(inside, drawn: drawn, whole: whole) ? 1 : 0)
    }
    #expect(
      taken == [
        1.0, 0.155, 0.263, 0.39, 0.326, 1998.0, 938.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0,
        0.0, 0.255, 0.263, 0.39, 0.326, 1998.0, 938.0, 0.0, 0.0, 0.0, 0.0, 0.255, 0.263, 0.39, 0.326, 1998.0,
        938.0, 1.0, 0.282, 0.269, 0.325, 0.272, 1666.0, 782.0, 1.0, 0.288, 0.273, 0.279, 0.233, 1428.0, 670.0,
        1.0, -1.0, 5120.0, 2880.0, 1.0, -1.0, 2048.0, 1152.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 1.0,
      ]
    )
  }

  @Test("the part shown, its middle and the offset back from it are the same")
  func shownPart() {
    var taken: [Double] = []
    let room = CGSize(width: 800, height: 600)
    let picture = CGSize(width: 2_000, height: 1_400)
    for offset in [CGPoint(x: 0, y: 0), CGPoint(x: 600, y: 300), CGPoint(x: 1_200, y: 800), CGPoint(x: -40, y: -20)] {
      let part = ShownPart(offset: offset, room: room, picture: picture)
      taken += [part.middle.x, part.middle.y].map(rounded)
      let back = ShownPart.offset(middle: part.middle, room: room, picture: picture)
      taken += [back.x, back.y].map(rounded)
    }
    #expect(
      taken == [
        0.2, 0.214, 0.0, 0.0, 0.5, 0.429, 600.0, 300.0, 0.8, 0.786, 1200.0, 800.0, 0.19, 0.207, -20.0, -10.0,
      ]
    )
  }
}
