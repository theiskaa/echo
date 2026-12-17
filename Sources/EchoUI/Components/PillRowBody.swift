import SwiftUI

/// A pill row's label on its capsule, or its shape. The selection moves to another row at once, never fading or
/// travelling between them; the pointer's fill comes and goes on ``Motion/hover(_:)`` and waits while the window is
/// being resized; the pressed fill lands at once, eases back on ``Motion/pressRelease``, and gives way to the selection
/// at once. The keyboard's focus ring follows its shape.
struct PillRowBody<Outline: InsettableShape>: View {
  let configuration: ButtonStyleConfiguration
  let isSelected: Bool
  let selection: RowSelection
  let outline: Outline
  @State private var isHovered = false
  @Environment(\.hoverPaused) private var hoverPaused
  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    configuration.label
      .contentShape(outline)
      #if os(macOS)
        .contentShape(.focusEffect, outline)
      #endif
      .background { highlight }
      .onHover { isHovered = $0 }
      .animation(configuration.isPressed ? nil : Motion.pressRelease, value: configuration.isPressed)
      .animation(Motion.hover(isLit), value: isLit)
  }

  private var highlight: some View {
    ZStack {
      if isSelected && selection == .raised {
        PillSelection(outline: outline)
      } else if isSelected {
        outline
          .fill(appearsActive ? Color.accentColor : Palette.choiceResting)
      } else {
        outline
          .fill(fill)
      }
    }
    .transaction(value: isSelected) { $0.animation = nil }
  }

  private var fill: Color {
    if configuration.isPressed {
      return Palette.controlPressed
    }
    return isLit ? Palette.rowHover : .clear
  }

  private var isLit: Bool {
    isHovered && !hoverPaused
  }
}

#if DEBUG
  #Preview("Through its style, on an icon's tile, chosen and not") {
    HStack(spacing: Spacing.s) {
      ForEach([true, false], id: \.self) { selected in
        Button {
        } label: {
          Image(systemName: PreviewStates.sidebarHome.thisMac.symbol)
            .frame(width: ControlLayout.tile, height: ControlLayout.tile)
        }
        .buttonStyle(PillRowStyle(isSelected: selected, outline: RoundedRectangle(cornerRadius: Radius.tile)))
      }
    }
    .padding(Spacing.l)
    .background(Palette.groundRecessed)
  }
#endif
