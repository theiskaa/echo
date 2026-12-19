#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct StatsViewSizeTests {
    // The room a wide Mac's picture leaves the stats on an upright 375-point phone, and the least height it needs.
    private static func room() -> (room: CGSize, least: CGFloat) {
      let shape = PreviewStates.wideDisplayShape
      let picture = CGSize(width: 359, height: 359 * shape.height / shape.width)
      let room = CGSize(width: picture.width - ViewerLayout.statsTrailing * 2, height: .zero)
      return (room, picture.height - ViewerLayout.statsTrailing * 2)
    }

    // How big the stats draw in `room`, in `columns`, at a text size.
    private static func drawn(
      _ lines: [StatsLine],
      columns: Int,
      in room: CGSize,
      at size: DynamicTypeSize = .large
    ) -> CGSize {
      UIHostingController(
        rootView: StatsView(state: StatsState(lines: lines), columns: columns)
          .environment(\.dynamicTypeSize, size)
      )
      .sizeThatFits(in: room)
    }

    @Test("a wide Mac's picture on an upright 375-point phone holds every line of the stats only in two columns")
    func twoColumns() throws {
      let lines = try #require(PreviewStates.mobileSavingStats.picture?.chrome.statsLines)
      let (room, least) = Self.room()
      let one = Self.drawn(lines, columns: 1, in: room)
      let two = Self.drawn(lines, columns: 2, in: room)
      #expect(one.height > least)
      #expect(two.height <= least)
      #expect(two.width <= room.width)
    }

    @Test(
      "at the largest text sizes the stats in two columns stay within a 375-point phone's picture's width",
      arguments: [DynamicTypeSize.xxxLarge, .accessibility3, .accessibility5]
    )
    func largeText(size: DynamicTypeSize) throws {
      let lines = try #require(PreviewStates.mobileSavingStats.picture?.chrome.statsLines)
      let (room, _) = Self.room()
      #expect(Self.drawn(lines, columns: 2, in: room, at: size).width <= room.width)
    }
  }
#endif
