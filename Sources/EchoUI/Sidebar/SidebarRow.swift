import SwiftUI

/// One of a sidebar's rows as a button on its capsule, selected while its page shows: the main window's, or Settings'
/// at a height of their own. VoiceOver reads its words as the button's, and says whether it is selected.
struct SidebarRow<Content: View>: View {
  let isSelected: Bool
  /// The row's height, or the least it takes where rows grow with their words.
  var height = MainLayout.rowHeight
  /// Whether it grows with its words, as every row does where text follows the person's size.
  var grows = ControlLayout.growsWithText
  let choose: () -> Void
  @ViewBuilder let content: Content

  var body: some View {
    Button(action: choose) {
      content
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MainLayout.rowInset)
        .controlHeight(height, grows: grows)
    }
    .buttonStyle(PillRowStyle(isSelected: isSelected, outline: outline))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  // A capsule at the row's height. Where its words grow the row taller, it keeps the corners of that height, so they
  // stay clear of its round ends rather than it rounding into a ball.
  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: height / 2, style: .continuous)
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
