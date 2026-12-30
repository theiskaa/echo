import SwiftUI

/// Opens the card of the Mac's windows on the keys row, and closes it: in the place of the display's button
/// (``DisplayButton``), whose list is on the card, in iOS's bar and on the rail beside a sideways picture. It is lit
/// while the card is open.
struct WindowsButton: View {
  /// Its symbol, one window over another.
  static let symbol = "rectangle.on.rectangle"

  let state: WindowsButtonState
  /// Whether it is drawn as the buttons of the group it stands in (``SwiftUI/View/barGlyph()``), rather than as the bar
  /// draws one of its own.
  let grouped: Bool
  let send: (KeyRowEvent) -> Void

  var body: some View {
    if grouped {
      button { glyph.barGlyph() }
        .buttonStyle(.plain)
        .modifier(PointerLight(outline: .circle))
    } else {
      button { glyph }
    }
  }

  private func button(@ViewBuilder label: () -> some View) -> some View {
    Button {
      send(.windows(.toggle))
    } label: {
      label()
    }
    .disabled(!state.isEnabled)
    .accessibilityLabel(state.title)
    .accessibilityAddTraits(state.isOpen ? .isSelected : [])
    .accessibilityShowsLargeContentViewer {
      Label(state.title, systemImage: Self.symbol)
    }
  }

  private var glyph: some View {
    Image(systemName: Self.symbol)
      .foregroundStyle(state.isOpen ? Color.accentColor : Color.primary)
      .animation(Motion.strong(Motion.crossFade), value: state.isOpen)
  }
}

#if DEBUG
  #Preview("Closed, open, and while the person talks, as the bar has it and in a group") {
    HStack(spacing: Spacing.l) {
      ForEach([false, true], id: \.self) { grouped in
        WindowsButton(state: WindowsButtonState(title: "Windows"), grouped: grouped) { _ in }
        WindowsButton(state: WindowsButtonState(title: "Windows", isOpen: true), grouped: grouped) { _ in }
        WindowsButton(state: WindowsButtonState(title: "Windows", isEnabled: false), grouped: grouped) { _ in }
      }
    }
    .padding()
  }
#endif
