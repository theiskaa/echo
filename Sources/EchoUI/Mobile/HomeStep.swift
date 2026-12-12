import SwiftUI

/// One step on the Mac, in the home's card while this device knows no Mac: its number in a circle of the accent's wash,
/// where a row's icon stands, then what to do, with the names of what to choose there in bold.
struct HomeStep: View {
  let number: Int
  let text: AttributedString
  @Environment(\.formLook) private var look
  // How much the circle grows with text, as a row's icon does.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: FormLook.rowGap) {
      Text(number, format: .number)
        .font(Typography.headline)
        .foregroundStyle(Palette.acting)
        .frame(width: IconLayout.icon * tileScale, height: IconLayout.icon * tileScale)
        .background(Palette.accentSoft, in: Circle())
      Text(text)
        .font(look.name)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("Two steps, light and dark") {
    LightAndDark {
      FormGroup(look: .page, rowsLead: .icon) {
        ForEach(Array(PreviewStates.homeEmpty.steps.enumerated()), id: \.offset) { index, step in
          HomeStep(number: index + 1, text: step)
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Palette.listGround)
    }
  }
#endif
