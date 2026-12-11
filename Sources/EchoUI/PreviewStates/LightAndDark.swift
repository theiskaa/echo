#if DEBUG
  import SwiftUI

  /// A preview's content twice, side by side: in light, then in dark.
  struct LightAndDark<Content: View>: View {
    var alignment = VerticalAlignment.center
    var spacing: CGFloat = 0
    @ViewBuilder let content: Content

    var body: some View {
      HStack(alignment: alignment, spacing: spacing) {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
          content
            .environment(\.colorScheme, scheme)
        }
      }
    }
  }
#endif
