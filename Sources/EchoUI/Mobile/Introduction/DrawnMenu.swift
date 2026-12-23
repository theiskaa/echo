import SwiftUI

/// The corner of a Mac's screen, drawn: its menu bar with Echo's mark lit, and Echo's menu open under it with Share
/// this Mac on. A picture of what to look for there, and nothing to press. It fills the room it has.
struct DrawnMenu: View {
  let menu: DrawnMenuState

  var body: some View {
    GeometryReader { picture in
      screen(scale: picture.size.height / DrawnMenuLayout.height, in: picture.size)
    }
    .background(LinearGradient(colors: Colors.drawnDesktop, startPoint: .leading, endPoint: .trailing))
    .clipShape(RoundedRectangle(cornerRadius: Radius.group))
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  // Laid out in the Mac's points and drawn at the picture's size, as a picture of the whole would be.
  private func screen(scale: CGFloat, in size: CGSize) -> some View {
    VStack(alignment: .trailing, spacing: PanelLayout.below) {
      bar
      panel
      Spacer(minLength: 0)
    }
    .padding(.trailing, DrawnMenuLayout.barInset)
    .frame(width: size.width / max(scale, .ulpOfOne), height: DrawnMenuLayout.height, alignment: .topTrailing)
    .scaleEffect(scale)
    .frame(width: size.width, height: size.height)
  }

  // No Apple logo, and no app's name: only the bar's trailing end, and in the clock's place a line, as it says no time.
  private var bar: some View {
    HStack(spacing: DrawnMenuLayout.itemGap) {
      EchoMark(active: true)
        .frame(width: PanelLayout.glyph * EchoMark.square / EchoMark.box.height)
        .frame(width: PanelLayout.glyph * EchoMark.box.width / EchoMark.box.height)
        .background {
          RoundedRectangle(cornerRadius: DrawnMenuLayout.litCorner)
            .fill(Colors.drawnLit)
            .frame(height: DrawnMenuLayout.litHeight)
            .padding(.horizontal, -DrawnMenuLayout.litInset)
        }
      ForEach(Self.items, id: \.self) { symbol in
        Image(systemName: symbol)
          .font(DrawnMenuLayout.item)
      }
      Capsule()
        .fill(Colors.tertiaryLabel)
        .frame(width: DrawnMenuLayout.clock.width, height: DrawnMenuLayout.clock.height)
    }
    .foregroundStyle(Colors.label)
    .frame(height: DrawnMenuLayout.bar)
  }

  private var panel: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text(menu.share)
          .font(DrawnMenuLayout.title)
        Spacer(minLength: Spacing.s)
        toggle
      }
      .padding(.vertical, PanelLayout.headerPadding)
      .padding(.horizontal, PanelLayout.rowPadding)
      line
      row(menu.pair)
      line
      row(menu.settings)
    }
    .lineLimit(1)
    .foregroundStyle(Colors.label)
    .padding(PanelLayout.inset)
    .frame(width: PanelLayout.width)
    .background {
      RoundedRectangle(cornerRadius: Radius.panel)
        .fill(Colors.drawnMenu)
        .shadow(color: Colors.drawnShadow, radius: DrawnMenuLayout.shadow, y: DrawnMenuLayout.shadowDrop)
    }
  }

  private var toggle: some View {
    Capsule()
      .fill(Color.accentColor)
      .frame(width: DrawnMenuLayout.track.width, height: DrawnMenuLayout.track.height)
      .overlay(alignment: .trailing) {
        Capsule()
          .fill(Colors.onAccent)
          .frame(width: DrawnMenuLayout.knob.width, height: DrawnMenuLayout.knob.height)
          .padding(.trailing, (DrawnMenuLayout.track.height - DrawnMenuLayout.knob.height) / 2)
      }
  }

  private var line: some View {
    Divider()
      .padding(.vertical, PanelLayout.sectionGap)
      .padding(.horizontal, PanelLayout.rowPadding)
  }

  private func row(_ title: String) -> some View {
    Text(title)
      .font(DrawnMenuLayout.row)
      .padding(.horizontal, PanelLayout.rowPadding)
      .frame(height: PanelLayout.menuRow)
  }

  // The items a Mac has there itself, as they stand from Echo's to the clock.
  private static let items = ["wifi", "magnifyingglass", "switch.2"]
}

#if DEBUG
  #Preview("As tall as it gets, and as low, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([\ClosedRange<CGFloat>.upperBound, \.lowerBound], id: \.self) { height in
          DrawnMenu(menu: PreviewStates.introductionMenu)
            .frame(
              width: DrawnMenuLayout.across.lowerBound,
              height: DrawnMenuLayout.heights(in: DrawnMenuLayout.across.lowerBound)[keyPath: height]
            )
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
