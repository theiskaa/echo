import SwiftUI

/// The symbol before a row's words in the introduction, on a tile: plain, or filled with the accent where the row is
/// the one chosen, or green with a tick once what it asks for is done, or with a spinner while it waits, or with the
/// symbol of what went wrong. One look fades to the next, and the symbol turns into the tick.
struct IntroductionTile: View {
  enum Look: Equatable {
    case plain
    /// The one chosen.
    case accent
    /// Done: a tick in the symbol's place.
    case done
    /// Waiting: a spinner in the symbol's place.
    case busy
    /// What went wrong: the symbol in the colour of what asks for care.
    case warning
  }

  let symbol: String
  var look = Look.plain
  /// Whether the symbol is quieter, as of a row whose turn hasn't come.
  var isDimmed = false
  let side: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      if look == .busy {
        ProgressView()
          .controlSize(.small)
          .transition(Motion.introductionSwap)
      } else {
        DeviceSymbol(name: drawn)
          .font(.system(size: side * IntroductionLayout.tileSymbol, weight: look == .done ? .semibold : .regular))
          .contentTransition(.symbolEffect(.replace))
          .foregroundStyle(ink)
          // One symbol that turns into the next; with Reduce Motion one that fades across it.
          .id(reduceMotion ? drawn : nil)
          .transition(Motion.introductionSwap)
      }
    }
    .frame(width: side, height: side)
    .background(ground, in: RoundedRectangle(cornerRadius: side * IntroductionLayout.tileCorner, style: .continuous))
    .animation(Motion.introductionFade, value: look)
    .animation(Motion.introductionFade, value: symbol)
    .animation(Motion.introductionFade, value: isDimmed)
    .accessibilityHidden(true)
  }

  private var drawn: String {
    look == .done ? "checkmark" : symbol
  }

  private var ground: Color {
    switch look {
    case .plain, .busy, .warning: Colors.fill
    case .accent: Color.accentColor
    case .done: Colors.introductionDone
    }
  }

  private var ink: Color {
    switch look {
    case .plain, .busy: isDimmed ? Colors.secondaryLabel : Colors.label
    case .accent: Colors.onAccent
    case .done: Colors.live
    case .warning: Colors.waiting
    }
  }
}

#if DEBUG
  #Preview("Plain, dimmed, the one chosen, done, waiting and a warning, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        IntroductionTile(symbol: "macbook.and.iphone", side: IntroductionRowLook.regular.tile)
        IntroductionTile(symbol: "macbook.and.iphone", isDimmed: true, side: IntroductionRowLook.regular.tile)
        ForEach([IntroductionTile.Look.accent, .done, .busy, .warning], id: \.self) { look in
          IntroductionTile(symbol: "macbook.and.iphone", look: look, side: IntroductionRowLook.regular.tile)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
