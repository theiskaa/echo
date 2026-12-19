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

  // An ask as the Mac gets it, each number rounded to a thousandth: its part, as shares of the display, where it
  // starts and how large; nil for all of the display. Then the pixels it is drawn at.
  private struct Asked: Equatable {
    var part: [Double]?
    var pixels: [Double]
  }

  private func asked(_ ask: RegionAsk) -> Asked {
    let pixels = [ask.pixels.width, ask.pixels.height].map(rounded)
    guard let part = ask.part else {
      return Asked(part: nil, pixels: pixels)
    }
    return Asked(part: [part.minX, part.minY, part.width, part.height].map(rounded), pixels: pixels)
  }

  @Test("a pan, a glide, a rest, a zoom and Fit ask for the same parts, and nothing more while still")
  func trace() {
    var ask = RegionAsk()
    let picture = CGSize(width: 5_120, height: 2_880)
    var shown = CGRect(x: 0.2, y: 0.3, width: 0.3, height: 0.25)
    let opens = ask.ask(shown: shown, zoom: 1, picture: picture)
    #expect(opens)
    #expect(asked(ask) == Asked(part: [0.155, 0.263, 0.39, 0.326], pixels: [1_998, 938]))
    // Pushed along for six steps, then gliding on for six.
    var panned: [Int] = []
    for step in 0..<12 {
      shown.origin.x += 0.01
      let heading = CGPoint(x: step < 6 ? 1 : 0, y: 0)
      if ask.ask(shown: shown, zoom: 1, picture: picture, heading: heading) {
        panned.append(step)
      }
    }
    #expect(panned == [3, 9])
    let rests = Asked(part: [0.255, 0.263, 0.39, 0.326], pixels: [1_998, 938])
    #expect(asked(ask) == rests)
    for _ in 0..<3 {
      let again = ask.ask(shown: shown, zoom: 1, picture: picture)
      #expect(!again)
    }
    let zooms: [(zoom: CGFloat, asked: Asked?)] = [
      (1.1, nil),
      (1.2, Asked(part: [0.282, 0.269, 0.325, 0.272], pixels: [1_666, 782])),
      (1.4, Asked(part: [0.288, 0.273, 0.279, 0.233], pixels: [1_428, 670])),
    ]
    for (zoom, expected) in zooms {
      let grown = CGRect(x: shown.minX, y: shown.minY, width: shown.width / zoom, height: shown.height / zoom)
      let changed = ask.ask(shown: grown, zoom: zoom, picture: picture)
      #expect(changed == (expected != nil))
      #expect(asked(ask) == expected ?? rests)
    }
    let most = CGRect(x: 0.05, y: 0.05, width: 0.85, height: 0.9)
    let whole = ask.ask(shown: most, zoom: 1, picture: picture)
    #expect(whole)
    #expect(asked(ask) == Asked(part: nil, pixels: [5_120, 2_880]))
    let fit = CGSize(width: 2_048, height: 1_152)
    let fits = ask.ask(shown: nil, zoom: 0.4, picture: fit)
    #expect(fits)
    #expect(asked(ask) == Asked(part: nil, pixels: [2_048, 1_152]))
    ask.forget()
    let forgotten = ask.ask(shown: nil, zoom: 0.4, picture: fit)
    #expect(!forgotten)
    var move = MoveAsk()
    let bare = MoveAsk.Cover(shown, drawn: nil, whole: false)
    let all = MoveAsk.Cover(shown, drawn: CGRect(x: 0, y: 0, width: 1, height: 1), whole: true)
    let leaves = move.moved(shown, cover: bare, at: .zero, answer: AskTime.first)
    move.asked()
    let waits = move.moved(shown, cover: bare, at: .milliseconds(16), answer: AskTime.first)
    move.started()
    let covered = move.moved(shown, cover: all, at: .milliseconds(33), answer: AskTime.first)
    #expect(leaves)
    #expect(!waits)
    #expect(!covered)
    let drawn = CGRect(x: 0.1, y: 0.1, width: 0.5, height: 0.5)
    #expect(MoveAsk.covers(CGRect(x: 0.2, y: 0.2, width: 0.2, height: 0.2), drawn: drawn, whole: false))
    #expect(!MoveAsk.covers(shown, drawn: drawn, whole: false))
    #expect(MoveAsk.covers(shown, drawn: drawn, whole: true))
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
