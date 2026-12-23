import SwiftUI

/// The symbol on a card of the Mac's introduction: large over the words of a card that has a whole half, small before
/// the words of one that is a row.
struct CardTile: View {
  let symbol: String
  let isWhole: Bool

  var body: some View {
    Tile(
      symbol: symbol,
      side: side,
      iconSize: side * IntroductionLayout.cardTileIcon,
      shape: .square,
      corner: side * IntroductionLayout.cardTileCorner
    )
  }

  private var side: CGFloat {
    isWhole ? IntroductionLayout.cardTile : IntroductionLayout.rowTile
  }
}

#if DEBUG
  #Preview("On a whole card and on a row, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        CardTile(symbol: "macbook.and.iphone", isWhole: true)
        CardTile(symbol: "macbook.and.iphone", isWhole: false)
      }
      .padding()
      .background(Colors.introductionCard)
    }
  }
#endif
