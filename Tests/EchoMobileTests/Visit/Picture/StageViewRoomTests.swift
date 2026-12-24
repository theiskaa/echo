#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  /// What one finger on the picture does in every room Echo opens in, on a real stage in a window, in each way of
  /// pointing: where it lands in the middle and in the picture's outer foot corner, and whether the pad's lights follow
  /// it there.
  @MainActor
  struct StageViewRoomTests {
    // What a finger on the picture does in one room.
    private struct Picture: Equatable {
      // What a stroke that lands in its middle does.
      var middle: FingerStroke
      // What a stroke that lands in its outer foot corner does.
      var corner: FingerStroke
      // Whether the pad's lights follow a finger on it.
      var lit: Bool
    }

    // A room the picture stands in, as the window gives it.
    private struct Room {
      var name: String
      var whole: CGSize
      var rail: StageStand.Side?
      var row: CGFloat?
      var fold: ClosedRange<CGFloat>?
      var display = DisplayInfo.retina15
    }

    private static let wide = DisplayInfo.screen(1, width: 1920, height: 1080)
    private static let rooms = [
      Room(name: "iPhone upright", whole: CGSize(width: 402, height: 874)),
      Room(name: "iPhone sideways", whole: CGSize(width: 760, height: 390), rail: .leading),
      Room(name: "iPad upright", whole: CGSize(width: 820, height: 1180)),
      Room(name: "iPad sideways", whole: CGSize(width: 1180, height: 820)),
      Room(name: "13-inch iPad sideways, a 16:9 Mac", whole: CGSize(width: 1376, height: 960), display: wide),
      Room(name: "folded Duo upright", whole: CGSize(width: 466, height: 1000)),
      Room(name: "folded Duo sideways", whole: CGSize(width: 880, height: 440), rail: .leading),
      Room(name: "open Duo upright", whole: CGSize(width: 669, height: 951)),
      Room(name: "open Duo sideways", whole: CGSize(width: 951, height: 669)),
      halfOpen,
    ]
    // A Duo half open on a table, its fold 40 points deep across the room and the keys row under it.
    private static let halfOpen = Room(
      name: "half-open Duo on a table",
      whole: CGSize(width: 653, height: 860),
      row: 48,
      fold: 391...431
    )

    private let moves = Picture(middle: .pointer(Click.primary), corner: .pointer(Click.primary), lit: false)
    private let places = Picture(middle: .place, corner: .place, lit: false)
    private let isPad = Picture(middle: .pointer(Click.primary), corner: .pointer(Click.secondary), lit: true)

    private var wanted: [String: Picture] {
      [
        "iPhone upright": moves,
        "iPhone sideways": isPad,
        "iPad upright": places,
        "iPad sideways": isPad,
        "13-inch iPad sideways, a 16:9 Mac": moves,
        "folded Duo upright": moves,
        "folded Duo sideways": isPad,
        "open Duo upright": places,
        "open Duo sideways": isPad,
        "half-open Duo on a table": places,
      ]
    }

    @Test("in Touch mode a finger on the picture slides and taps where it lands in every room, the pad its own")
    func touch() throws {
      let scrolls = Picture(middle: .scroll, corner: .scroll, lit: false)
      for room in Self.rooms {
        let picture = try picture(in: room, .touch)
        #expect(picture == scrolls, "\(room.name)")
        #expect(try padIsPicture(in: room, .touch) == (room.rail != nil), "\(room.name)")
      }
    }

    @Test("in Trackpad mode a finger on the picture places, moves the pointer or is on the pad, as its room says")
    func trackpad() throws {
      for room in Self.rooms {
        let picture = try picture(in: room, .trackpad)
        #expect(picture == wanted[room.name], "\(room.name)")
      }
    }

    @Test("with Automatically a finger on the picture slides in Touch or points in Trackpad as its room says")
    func automatically() throws {
      for room in Self.rooms {
        let picture = try picture(in: room, nil)
        #expect(picture == wanted[room.name], "\(room.name)")
      }
    }

    @Test("half open on a table the picture and the pad take touches, and neither the crease nor the keys between them")
    func creaseIsNobodys() throws {
      try onStage(Self.halfOpen, .trackpad) { stage in
        let pad = try #require(stage.pad)
        #expect(pad == CGRect(x: 0, y: 495, width: 653, height: 365))
        let taken = [382, 384, 411, 463, 494, 496].map { y in
          stage.point(inside: CGPoint(x: 300, y: y), with: nil)
        }
        #expect(taken == [true, false, false, false, false, true])
      }
    }

    // What a finger on the picture does in a room, fingers pointing so, or as the room says for nil.
    private func picture(in room: Room, _ mode: TouchMode?) throws -> Picture {
      var found: Picture?
      try onStage(room, mode) { stage in
        let picture = stage.scroller.frame.intersection(stage.bounds)
        try #require(picture.width > 0 && picture.height > 0)
        let middle = CGPoint(x: picture.midX, y: picture.midY)
        let corner = CGPoint(x: picture.maxX - 4, y: picture.maxY - 4)
        found = Picture(
          middle: stage.stroke(landedAt: middle),
          corner: stage.stroke(landedAt: corner),
          lit: stage.pane?.input.padIsLive == true && stage.pad?.contains(middle) == true
        )
      }
      return try #require(found)
    }

    // Whether the stage's pad is the picture itself in a room, fingers pointing so.
    private func padIsPicture(in room: Room, _ mode: TouchMode) throws -> Bool {
      var found = false
      try onStage(room, mode) { stage in
        found = stage.pad == stage.scroller.frame.intersection(stage.bounds)
      }
      return found
    }

    // A controlled stage in a room of a window, fingers pointing as the person chose in Settings, or with Automatically
    // for nil as the room says, the Mac's picture at Fit where its card stands, with the room drawing the trackpad's
    // deck under it in Trackpad mode where it has room.
    private func onStage(_ room: Room, _ mode: TouchMode?, _ body: (StageView) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.events.preferred = { mode }
        pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        var measured = PictureRoom(
          whole: room.whole,
          row: room.row,
          rail: room.rail,
          deck: mode == .trackpad,
          fold: room.fold
        )
        pane.room(measured)
        pane.show(display: room.display)
        let trackpad = pane.input.touchMode == .trackpad
        measured.deck = trackpad
        pane.room(measured)
        pane.draw(.studio(.controlling))
        try window.withStage(pane, size: room.whole) { stage in
          stage.update()
          stage.layoutIfNeeded()
          stage.stand(at: pane.stands(at: .fit)?.frame)
          try #require(mode == nil || pane.input.touchMode == mode)
          try body(stage)
        }
      }
    }
  }
#endif
