import SwiftUI

/// Two or three choices in one capsule, such as Watch · Control or Fit · 100%, on a header control's face: the chosen
/// one raised, or filled with the status colour where choosing it matters, as Control does. One highlight glides to the
/// chosen segment on a spring, taking on its colour as it goes; with Reduce Motion it moves at once, or fades there
/// where asked. VoiceOver reads it as a group named for the choice, holding one button per segment with the chosen one
/// selected, each where it is drawn.
///
/// The highlight is one shape behind the segments, placed from where each segment sits, and it follows a copy of the
/// choice changed in its own animation: so it travels however the choice arrives, from a click, a shortcut or the
/// menu, and whether or not the window around it animates. Given no glide of its own, it follows the choice itself, in
/// whatever transaction changes it.
struct SegmentedCapsule<Value: Hashable>: View {
  struct Item {
    let value: Value
    let title: String
    var symbol: String?
    var accent = false
    /// What the pointer resting on it shows, when it isn't the title alone.
    var help: String?
  }

  /// What VoiceOver calls the choice, such as "Watch or control".
  let label: String
  let items: [Item]
  /// The chosen segment; nil for none, as a zoom between Fit and 100% is neither.
  let selected: Value?
  /// Whether segments with a symbol show it alone, as the header does when the window is narrow.
  var iconsOnly = false
  /// Bumped to make the accent segment's symbol bounce, as when Control is refused.
  var pulse = 0
  /// How the highlight glides to the chosen segment; nil to move in the transaction that changes the choice.
  var glide: Animation? = Motion.segmentSlide
  /// Whether the highlight fades to the chosen segment with Reduce Motion, rather than moving there at once.
  var fades = false
  /// The segments' words.
  var font = Typography.callout
  /// Whether it stands on its own glass, as over the Mac's picture, wherever header controls stand.
  var onGlass = false
  /// What lies on that glass under the segments, so they read over any picture; nothing unless said.
  var ground = Color.clear
  /// Whether it stands in iOS's bar, on the glass the bar puts behind its buttons, and as tall as them.
  var inBar = false
  let choose: (Value) -> Void

  // The choice the highlight shows: the selection, changed inside an animation. It starts as the selection, so the
  // first change glides as later ones do.
  @State private var shown: Value?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.statusColor) private var status

  init(
    label: String,
    items: [Item],
    selected: Value?,
    iconsOnly: Bool = false,
    pulse: Int = 0,
    glide: Animation? = Motion.segmentSlide,
    fades: Bool = false,
    font: Font = Typography.callout,
    onGlass: Bool = false,
    ground: Color = .clear,
    inBar: Bool = false,
    choose: @escaping (Value) -> Void
  ) {
    self.label = label
    self.items = items
    self.selected = selected
    self.iconsOnly = iconsOnly
    self.pulse = pulse
    self.glide = glide
    self.fades = fades
    self.font = font
    self.onGlass = onGlass
    self.ground = ground
    self.inBar = inBar
    self.choose = choose
    _shown = State(initialValue: selected)
  }

  var body: some View {
    faced
      .accessibilityElement(children: .contain)
      .accessibilityLabel(label)
  }

  // The segments on a header control's face, on glass of their own, or on the bar's.
  @ViewBuilder private var faced: some View {
    let inset =
      segments
      .padding(Spacing.xxs)
    if inBar {
      // The bar's glass leaves this much beside what stands on it and nothing above it: taken back, the highlight is as
      // far from the glass on every side.
      inset
        .padding(.horizontal, -Spacing.xs)
    } else if onGlass {
      inset
        .background(ground, in: .capsule)
        .glassEffect(.regular.interactive(), in: .capsule)
    } else {
      inset
        .controlFace(in: .capsule)
    }
  }

  private var segments: some View {
    HStack(spacing: 0) {
      ForEach(items, id: \.value) { item in
        segment(item)
          .anchorPreference(key: SegmentBounds<Value>.self, value: .bounds) { [item.value: $0] }
      }
    }
    .backgroundPreferenceValue(SegmentBounds<Value>.self) { bounds in
      GeometryReader { proxy in
        if let current, let anchor = bounds[current] {
          let place = proxy[anchor]
          highlight
            .frame(width: place.width, height: place.height)
            .offset(x: place.minX, y: place.minY)
            // Fading, each choice's highlight is its own, so one fades out as the next fades in.
            .id(fadesNow ? current : nil)
            .transition(.opacity)
            .transaction(value: current) { change in
              if fadesNow, glide == nil {
                change.animation = Motion.reduced
              }
            }
        }
      }
    }
    .onChange(of: selected) { _, next in
      guard let glide else {
        return
      }
      withAnimation(reduceMotion ? (fades ? Motion.reduced : nil) : glide) {
        shown = next
      }
    }
  }

  // The choice the highlight stands on: its own copy while it glides on its own, else the selection itself.
  private var current: Value? {
    glide == nil ? selected : shown
  }

  // Whether the highlight fades to the choice now, rather than gliding.
  private var fadesNow: Bool {
    fades && reduceMotion
  }

  private var highlight: some View {
    let chosen = items.first { $0.value == current }
    let accent = chosen?.accent ?? false
    return Capsule()
      .fill(accent ? status.fill : Colors.segment)
      .shadow(
        color: Colors.shadow.opacity(accent ? 0 : ControlLayout.segmentShadow),
        radius: ControlLayout.buttonShadowRadius,
        y: ControlLayout.shadowDrop
      )
  }

  private func segment(_ item: Item) -> some View {
    let chosen = item.value == current
    return Button {
      choose(item.value)
    } label: {
      HStack(spacing: ControlLayout.segmentGap) {
        if let symbol = item.symbol {
          Image(systemName: symbol)
            .symbolEffect(.bounce, value: item.accent ? pulse : 0)
        }
        if !iconsOnly || item.symbol == nil {
          // Whole, never cut short where the room it is given is rounded to whole points below its own.
          Text(item.title)
            .fixedSize()
        }
      }
      .font(font)
      .lineLimit(1)
      .foregroundStyle(chosen ? (item.accent ? status.ink : Colors.label) : Colors.secondaryLabel)
      .padding(.horizontal, Spacing.m)
      .controlHeight(inBar ? ControlLayout.barSegment : ControlLayout.segment)
      .contentShape(ControlTouch.capsule)
      .modifier(PointerLight(outline: .capsule))
    }
    .buttonStyle(.plain)
    .help(item.help ?? item.title)
    .accessibilityLabel(item.title)
    // Else the help that is only its title is said again as the hint.
    .accessibilityHint(item.help ?? "")
    .accessibilityAddTraits(item.value == selected ? .isSelected : [])
  }
}

#if DEBUG
  #Preview("Watch or control, chosen by a click") {
    @Previewable @State var mode = ViewerMode.watching
    let chrome = PreviewStates.controlling
    SegmentedCapsule(
      label: chrome.modeLabel,
      items: [
        .init(value: ViewerMode.watching, title: chrome.watch, symbol: "eye", help: chrome.watchHelp),
        .init(
          value: ViewerMode.controlling,
          title: chrome.control,
          symbol: "cursorarrow",
          accent: true,
          help: chrome.controlHelp
        ),
      ],
      selected: mode
    ) { mode = $0 }
    .padding()
  }
#endif
