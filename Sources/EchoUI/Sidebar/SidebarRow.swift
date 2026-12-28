import SwiftUI

/// One of the main window's sidebar's rows as a button on its capsule, selected while its page shows. VoiceOver
/// reads its words as the button's, and says whether it is selected.
struct SidebarRow<Content: View>: View {
  let isSelected: Bool
  let choose: () -> Void
  @ViewBuilder let content: Content

  var body: some View {
    Button(action: choose) {
      content
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MainLayout.rowInset)
        .controlHeight(MainLayout.rowHeight)
    }
    .buttonStyle(PillRowStyle(isSelected: isSelected, outline: outline))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  // A capsule at the row's height. Where its words grow the row taller, it keeps the corners of that height, so they
  // stay clear of its round ends rather than it rounding into a ball.
  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: MainLayout.rowHeight / 2, style: .continuous)
  }
}

#if DEBUG
  #Preview("Selected and not, light and dark") {
    LightAndDark {
      VStack(spacing: MainLayout.rowGap) {
        SidebarRow(isSelected: true) {
        } content: {
          Text(String("Studio"))
        }
        SidebarRow(isSelected: false) {
        } content: {
          Text(String("Office"))
        }
      }
      .sampleSidebar()
    }
  }
#endif
