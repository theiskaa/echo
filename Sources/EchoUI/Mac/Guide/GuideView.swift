import SwiftUI

/// The permission guide: a card beside System Settings with which permission to turn on and what it is for, a checklist
/// with the step to do now lit and Echo's icon in the step that drags it, what to do when Echo is listed already, and
/// where it stands. No button on it is primary: the next step is in System Settings. The app hands in the icon, which
/// it makes draggable.
public struct GuideView<DragIcon: View>: View {
  let state: GuideState
  let icon: DragIcon
  let send: (GuideEvent) -> Void

  /// Creates the guide.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - icon: Echo's icon, to drag.
  ///   - send: Receives what the person does.
  public init(state: GuideState, icon: DragIcon, send: @escaping (GuideEvent) -> Void) {
    self.state = state
    self.icon = icon
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    VStack(alignment: .leading, spacing: Spacing.m) {
      VStack(alignment: .leading, spacing: Spacing.xs) {
        if let label = state.label {
          Text(label)
            .font(Typography.section)
            .foregroundStyle(Colors.secondaryLabel)
        }
        Text(state.title)
          .font(Typography.stateTitle)
          .accessibilityAddTraits(.isHeader)
        Text(state.line)
          .font(Typography.small)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .fixedSize(horizontal: false, vertical: true)
      if let show = state.showInFinder {
        Button(show) { send(.showInFinder) }
          .buttonStyle(.capsule)
      } else {
        VStack(spacing: Spacing.xxs) {
          ForEach(state.steps) { GuideStepRow(step: $0, icon: icon) }
        }
      }
      if let listed = state.listed {
        Divider()
        Button(listed) { send(.alreadyListed) }
          .buttonStyle(.plain)
          .font(Typography.small)
          .foregroundStyle(Colors.accentInk)
          .disabled(!state.isWaiting)
      }
      HStack(spacing: Spacing.s) {
        status
        Spacer(minLength: Spacing.s)
        if let reopen = state.reopen {
          Button(reopen) { send(.reopen) }
            .buttonStyle(.capsule)
        }
        Button(state.close) { send(.close) }
          .buttonStyle(.capsule)
      }
    }
    .padding(Spacing.l)
    .frame(width: GuideLayout.width)
    .glassCard(radius: Radius.panel)
    // A step ticking, a permission moving on and the status changing come in one soft fade, also under Reduce Motion:
    // the most that moves is a step making room for another.
    .animation(Motion.strong(Motion.crossFade), value: state)
    .topOfWindow()
  }

  @ViewBuilder private var status: some View {
    switch state.status {
    case .waiting(let text):
      HStack(spacing: Spacing.xs) {
        StateDot(color: Colors.waiting)
        Text(text)
          .font(Typography.small)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .accessibilityElement(children: .combine)
    case .on(let text):
      OnStatus(text: text)
    case .reopening(let text):
      WorkingStatus(text: text)
    }
  }
}

#if DEBUG
  extension GuideView where DragIcon == AppIconArt {
    /// The guide as previews show it: Echo's art for the icon, on a neutral sample behind the glass.
    static func sample(_ state: GuideState) -> some View {
      GuideView(state: state, icon: AppIconArt(side: GuideLayout.icon)) { _ in }
        .padding(Spacing.xxl)
        .background(
          LinearGradient(colors: [Colors.card, Colors.fill], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }

    /// Every state side by side.
    static var every: some View {
      ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: GuideLayout.width + Spacing.xxl * 2))]) {
          ForEach(PreviewStates.everyGuide, id: \.name) { sample($0.state) }
        }
      }
      .frame(width: 1100, height: 1600)
    }
  }

  #Preview("Every state") {
    GuideView.every
  }

  #Preview("Every state, dark") {
    GuideView.every
      .preferredColorScheme(.dark)
  }

  #Preview("Accessibility, start") {
    GuideView.sample(PreviewStates.guideAccessibility)
  }

  #Preview("Screen Recording, dropped, dark") {
    GuideView.sample(PreviewStates.guideScreenRecording)
      .preferredColorScheme(.dark)
  }
#endif
