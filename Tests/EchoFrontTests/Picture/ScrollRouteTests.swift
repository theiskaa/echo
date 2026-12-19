import CoreGraphics
import EchoWire
import Foundation
import Testing

@testable import EchoFront

struct ScrollRouteTests {
  // A scroll over the picture: whether the person controls the Mac, what is held, whether it is in a wheel's lines or
  // in points, how far it goes up, where it goes, and how much it zooms the picture where it does.
  private struct Row {
    let controlling: Bool
    let held: Modifiers
    let lines: Bool
    let up: CGFloat
    let route: ScrollRoute
    let zooms: CGFloat?
  }

  private static let rows: [Row] = [
    Row(controlling: false, held: [], lines: false, up: 100, route: .view, zooms: nil),
    Row(controlling: false, held: [], lines: true, up: 2, route: .view, zooms: nil),
    Row(controlling: false, held: .command, lines: false, up: 100, route: .zoom, zooms: 1.25),
    Row(controlling: false, held: .command, lines: true, up: 2, route: .zoom, zooms: 1.25),
    Row(controlling: false, held: .command, lines: true, up: -1, route: .zoom, zooms: 1 / sqrt(1.25)),
    Row(controlling: false, held: [.command, .shift], lines: false, up: 100, route: .zoom, zooms: 1.25),
    Row(controlling: false, held: .control, lines: false, up: 100, route: .view, zooms: nil),
    Row(controlling: false, held: .option, lines: true, up: 2, route: .view, zooms: nil),
    Row(controlling: true, held: [], lines: false, up: 100, route: .mac, zooms: nil),
    Row(controlling: true, held: [], lines: true, up: 2, route: .mac, zooms: nil),
    Row(controlling: true, held: .command, lines: false, up: 100, route: .mac, zooms: nil),
    Row(controlling: true, held: .command, lines: true, up: 2, route: .mac, zooms: nil),
    Row(controlling: true, held: .control, lines: false, up: 100, route: .mac, zooms: nil),
    Row(controlling: true, held: .option, lines: true, up: 2, route: .mac, zooms: nil),
  ]

  @Test("watching, ⌘ and a scroll zooms and any other moves the view; controlling, every scroll is the Mac's")
  func table() {
    for row in Self.rows {
      let route = ScrollRoute(controlling: row.controlling, held: row.held)
      #expect(route == row.route, "\(row)")
      let zooms = route == .zoom ? PictureZoom.scrolled(-row.up, lines: row.lines) : nil
      #expect(zooms.map { abs($0 - (row.zooms ?? .nan)) < 0.000_001 } ?? (row.zooms == nil), "\(row)")
    }
  }
}
