import SwiftUI

/// A row of an introduction page's list that is a button: a faint fill across the card under the pointer and a firmer
/// one while it is held, when its words are a little smaller too. One that is off is drawn as a row that is no button.
struct ListRowStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    Row(configuration: configuration)
  }

  private struct Row: View {
    let configuration: Configuration
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
      configuration.label
        .modifier(HeldScale(isHeld: configuration.isPressed))
        .background(fill)
        .contentShape(.rect)
        #if os(macOS)
          .contentShape(.focusEffect, ring)
        #endif
        .onHover { isHovered = $0 }
        .animation(Motion.introductionPress, value: fill)
    }

    private var fill: Color {
      guard isEnabled else {
        return .clear
      }
      return configuration.isPressed ? Colors.fillPressed : isHovered ? Colors.fillSoft : .clear
    }

    // Inside the row, as the card cuts what reaches past it.
    private var ring: some InsettableShape {
      RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner, style: .continuous)
        .inset(by: IntroductionLayout.rowRing)
    }
  }
}

#if DEBUG
  #Preview("One that is a button and one that is off, light and dark") {
    LightAndDark {
      IntroductionList {
        ForEach([true, false], id: \.self) { isOn in
          Button {
          } label: {
            IntroductionRow(
              symbol: PreviewStates.introductionUses[0].symbol,
              title: PreviewStates.introductionUses[0].line.title,
              detail: PreviewStates.introductionUses[0].line.detail
            ) {
              EmptyView()
            }
          }
          .buttonStyle(ListRowStyle())
          .disabled(!isOn)
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
