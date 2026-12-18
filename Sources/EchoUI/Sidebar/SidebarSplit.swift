import SwiftUI

/// A sidebar beside a card, and the toggle over them in the window's space, as the main window and Settings both stand.
/// It keeps its own drawn copy of the sidebar's mode (``SidebarShift``), so each change moves as one: the sidebar's
/// edge, the card's leading edge and the header's words travel together on ``Motion/slide``, the sidebar's content laid
/// out at its whole width and cut off by its edge, and pressed again mid-way every part turns back from where it is.
/// Under Reduce Motion nothing slides: hiding fades the content out before the card takes its room at once, showing
/// makes room at once and fades it in, and a newer change calls off a pending fade. Shown over the card, the sidebar
/// slides in from the window's edge on the same spring, or fades under Reduce Motion, and a click on the card puts it
/// away; the card is never laid out for it.
struct SidebarSplit<Side: View, Content: View>: View {
  /// Beside the card or hidden.
  private let mode: SidebarMode
  /// Whether it shows over the card instead (``SidebarState/overlay``).
  private let overlay: Bool
  /// How the window is laid out: the card loses its inset while the stage takes the screen, and the toggle rides in
  /// the title bar with the header while a picture does.
  private let layout: WindowLayout
  /// How much of the window's chrome shows (``MainState/chromeShare``): the card's inset and the toggle with it.
  private let chromeShare: CGFloat
  /// Where the window buttons end, which the toggle stands a gap after.
  private let windowButtons: CGPoint
  private let toggleWords: SidebarToggleState
  private let toggle: () -> Void
  private let dismissOverlay: () -> Void
  /// The sidebar's content, given whether it shows over the card.
  private let sidebar: (_ overCard: Bool) -> Side
  /// The card, given how the sidebar stands as it moves.
  private let card: (SidebarSlide) -> Content
  /// The mode drawn now, which follows the sidebar's on its animation, the mode it last came to rest in, and whether
  /// its content shows.
  @State private var shift: SidebarShift
  /// Whether the sidebar shows over the card, which follows the state's on its animation.
  @State private var showsOverlay: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the split.
  ///
  /// - Parameters:
  ///   - mode: Beside the card or hidden.
  ///   - overlay: Whether the sidebar shows over the card instead.
  ///   - layout: How the window is laid out.
  ///   - chromeShare: How much of the window's chrome shows.
  ///   - windowButtons: Where the window buttons end.
  ///   - toggleWords: The toggle's words.
  ///   - toggle: Hides or shows the sidebar, as the toggle is pressed.
  ///   - dismissOverlay: Puts away the sidebar shown over the card, as the card is clicked.
  ///   - sidebar: The sidebar's content, given whether it shows over the card.
  ///   - card: The card, given how the sidebar stands as it moves.
  init(
    mode: SidebarMode,
    overlay: Bool = false,
    layout: WindowLayout = .window,
    chromeShare: CGFloat = 1,
    windowButtons: CGPoint,
    toggleWords: SidebarToggleState,
    toggle: @escaping () -> Void,
    dismissOverlay: @escaping () -> Void = {},
    @ViewBuilder sidebar: @escaping (_ overCard: Bool) -> Side,
    @ViewBuilder card: @escaping (SidebarSlide) -> Content
  ) {
    self.mode = mode
    self.overlay = overlay
    self.layout = layout
    self.chromeShare = chromeShare
    self.windowButtons = windowButtons
    self.toggleWords = toggleWords
    self.toggle = toggle
    self.dismissOverlay = dismissOverlay
    self.sidebar = sidebar
    self.card = card
    _shift = State(initialValue: SidebarShift(mode))
    _showsOverlay = State(initialValue: overlay)
  }

  var body: some View {
    HStack(spacing: .zero) {
      sidebar(false)
        .opacity(shift.showsContent ? 1 : 0)
        .frame(width: MainLayout.sidebarRoom(shift.drawn), alignment: .leading)
        .clipped()
        .disabled(mode == .hidden || overlay || shift.drawn == .hidden)
        .allowsHitTesting(shift.drawn != .hidden)
        .accessibilityHidden(shift.drawn == .hidden)
      card(SidebarSlide(drawn: shift.drawn, settling: reduceMotion ? shift.drawn : mode, rested: shift.rested))
        .padding(.leading, layout.stageTakesScreen ? 0 : MainLayout.cardLeading(shift.drawn) * chromeShare)
    }
    .overlay {
      if showsOverlay {
        Color.clear
          .contentShape(Rectangle())
          .onTapGesture(perform: dismissOverlay)
          .accessibilityHidden(true)
      }
    }
    .overlay(alignment: .leading) {
      if showsOverlay {
        SidebarOverlay {
          sidebar(true)
        }
        .disabled(!overlay)
        .transition(overlayTransition)
      }
    }
    .overlay(alignment: .topLeading) {
      // In the title band beside the header, after the window buttons; with a picture taking the screen, it rides in
      // the title bar with the header.
      if !layout.headerRidesInBar {
        let origin = MainLayout.toggleOrigin(buttons: windowButtons)
        SidebarToggle(
          words: toggleWords,
          shown: showsOverlay || shift.drawn != .hidden,
          onStage: layout == .message && !showsOverlay,
          toggle: toggle
        )
        .padding(.leading, origin.x)
        .padding(.top, origin.y)
        .opacity(chromeShare)
      }
    }
    .onChange(of: mode) { _, mode in move(to: mode) }
    .onChange(of: overlay) { _, shows in
      withAnimation(reduceMotion ? nil : Motion.slide) {
        showsOverlay = shows
      }
    }
  }

  // Slides in from the window's edge and back; under Reduce Motion it fades.
  private var overlayTransition: AnyTransition {
    guard !reduceMotion else {
      let fade = OpacityTransition()
        .animation(Motion.reduced)
      return AnyTransition(fade)
    }
    let slide = MoveTransition(edge: .leading)
      .animation(Motion.slide)
    return AnyTransition(slide)
  }

  // Each step of a change on its own animation: the slide's spring, or the fade, with the steps that take their new
  // room at once in a transaction of no animation.
  private func move(to mode: SidebarMode) {
    let change = shift.begin(mode, slides: !reduceMotion && !layout.isFullScreen)
    let fade = reduceMotion ? Motion.reduced : Motion.strong(Motion.crossFade)
    switch change.way {
    case .slide:
      withAnimation(Motion.slide) {
        shift.slide(change)
      } completion: {
        atOnce { shift.rest(change) }
      }
    case .fadeOut:
      withAnimation(fade) {
        shift.fadeOut()
      } completion: {
        atOnce { shift.settle(change) }
      }
    case .fadeIn:
      atOnce { shift.settle(change) }
      withAnimation(fade) { shift.fadeIn() }
    }
  }

  private func atOnce(_ step: () -> Void) {
    var still = Transaction()
    still.disablesAnimations = true
    withTransaction(still, step)
  }
}

#if DEBUG
  #Preview("Motion") {
    MainMotionSample()
  }
#endif
