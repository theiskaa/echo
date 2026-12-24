#if os(iOS)
  import EchoFront
  import EchoLink
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoMobile
  @testable import EchoUI

  /// The tips about pasting, the tallest about the keys, in the places that hold them.
  @MainActor
  struct KeyRowTipFitTests {
    // Each tip, about a Mac named as macOS names a new one.
    private var tips: [KeyRowTip] {
      let misses: [PasteMiss] = [
        .nothing, .notText, .marked, .several, .unreadable, .tooLong, .changed, .notReady, .notCopied,
      ]
      return [KeyRowPresenter.pasteTip, KeyRowPresenter.pasteAfterKeptTip(mac: "Anna’s MacBook Pro")]
        + misses.map { KeyRowPresenter.pasteMissedTip($0, here: .iPhone, mac: "Anna’s MacBook Pro") }
    }

    private func height(_ tip: KeyRowTip, width: CGFloat, at size: DynamicTypeSize) -> CGFloat {
      let card = NoteCard(note: tip.note)
        .environment(\.dynamicTypeSize, size)
      return UIHostingController(rootView: card)
        .sizeThatFits(in: CGSize(width: width, height: .infinity))
        .height
    }

    @Test("no tip is taller than the ground it asks for under an iPhone's narrowest row, at any text size")
    func underTheKeys() {
      for size in DynamicTypeSize.allCases {
        let ground = NoteCardLayout.leastUnder(at: size)
        for tip in tips {
          #expect(height(tip, width: 359, at: size) <= ground, "\(size): \(tip.note.words)")
        }
      }
    }

    @Test("beside a small iPhone's sideways picture every tip stands whole under a files card at its top, at any size")
    func besideThePicture() throws {
      for size in DynamicTypeSize.allCases where size <= KeyRowLayout.largestText {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        let key = UIFontMetrics(forTextStyle: .title3)
          .scaledValue(for: KeyRowLayout.key, compatibleWith: traits)
        let stand = StageStand.rail(
          page: CGSize(width: 667, height: 375),
          insets: EdgeInsets(),
          key: key,
          row: KeyRowFit.height(key: key),
          leftHanded: false
        )
        let rails = try #require(stand)
        let width = RailLayout.tipWidth(panel: rails.picture.width * RailLayout.panelShare, key: key)
        // The card stands at the top only over the stats, which begin where it has ended.
        let room = rails.rails.maxY - rails.picture.minY - ViewerLayout.statsTop
        for tip in tips {
          #expect(height(tip, width: width, at: size) <= room, "\(size): \(tip.note.words)")
        }
      }
    }
  }
#endif
