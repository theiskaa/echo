#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct PadStatsViewTests {
    // The room the stats have on the pad of the smallest iPhone, 375 by 667 points, under a Mac's picture while the
    // person watches, Take Control in the keys row's place.
    private static func smallest() throws -> CGSize {
      let room = PictureRoom(whole: CGSize(width: 359, height: 595), row: KeyRowLayout.key, deck: true)
      let state = MobilePictureState(shape: PreviewStates.displayShape, chrome: PreviewStates.mobileWatched)
      let split = CardSplit.card(room.fitting, room: room, besideRail: false, state: state)
      let pad = try #require(split.pad)
      let below = PadStatsLayout.below(watching: true, take: false)
      let inset = CornerCardLayout.padInset * 2
      return CGSize(width: pad.width - inset, height: pad.height - inset - below)
    }

    private static func size(
      _ state: PadStatsState,
      brief: Bool = false,
      in room: CGSize,
      at size: DynamicTypeSize = .large
    ) -> CGSize {
      let view = PadStatsView(state: state, brief: brief)
        .environment(\.dynamicTypeSize, size)
      return UIHostingController(rootView: view)
        .sizeThatFits(in: room)
    }

    @Test("the stats' grid fits on the smallest iPhone's pad while the person watches, over the pad's words")
    func gridOnTheSmallest() throws {
      let room = try Self.smallest()
      let grid = Self.size(PreviewStates.padStats, in: room)
      #expect(grid.height <= room.height)
      #expect(grid.height > Self.size(PreviewStates.padStats, brief: true, in: room).height * 2)
    }

    @Test("a pad too short only for the lines across it keeps the grid, and one too short for the grid the numbers")
    func shorter() {
      let stats = PreviewStates.padStatsSaving
      let tall = CGSize(width: 343, height: 1000)
      let whole = Self.size(stats, in: tall).height
      var gridAlone = stats
      gridAlone.wide = []
      let grid = Self.size(gridAlone, in: tall).height
      let numbers = Self.size(stats, brief: true, in: tall).height
      #expect(whole > grid)
      #expect(Self.size(stats, in: CGSize(width: 343, height: whole - 1)).height == grid)
      #expect(Self.size(stats, in: CGSize(width: 343, height: grid - 1)).height == numbers)
    }

    private nonisolated static let sizes: [DynamicTypeSize] = [.large, .xLarge, .xxLarge, .xxxLarge, .accessibility5]

    @Test("on the lowest pad that holds them the stats' numbers end clear of the mark in its corner", arguments: sizes)
    func clearOfTheMark(at size: DynamicTypeSize) {
      let least = CGRect(x: 0, y: 0, width: 377, height: PadStatsLayout.leastPad(brief: true, at: size))
      let room = CGSize(width: least.width - CornerCardLayout.padInset * 2, height: least.height)
      let numbers = Self.size(PreviewStates.padStats, brief: true, in: room, at: size)
      let mark = PadPlaces(pad: least, leftHanded: false).cornerMark
      #expect(CornerCardLayout.padInset + numbers.height <= mark.minY)
    }

    @Test("the room the pad's other cards and words leave the stats holds them at every text size", arguments: sizes)
    func roomKept(at size: DynamicTypeSize) {
      let tall = CGSize(width: 361, height: 1000)
      for brief in [false, true] {
        let card = Self.size(PreviewStates.padStats, brief: brief, in: tall, at: size)
        #expect(card.height + CornerCardLayout.noteGap <= PadStatsLayout.room(brief: brief, at: size))
      }
    }

    @Test("the card's text grows no larger than its three numbers have room for side by side")
    func largestText() {
      let tall = CGSize(width: 343, height: 1000)
      let capped = Self.size(PreviewStates.padStats, in: tall, at: .accessibility5)
      #expect(capped == Self.size(PreviewStates.padStats, in: tall, at: PadStatsLayout.largestText))
      #expect(capped.width <= tall.width)
    }
  }
#endif
