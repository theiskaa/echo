import SwiftUI

/// The handle of full screen, small and at one side, there while the sides aren't, as the tab of a video put away at an
/// edge: a tap brings both sides, and a finger on it slides them in (``FullScreenPull``). It goes ahead of its own side
/// as that comes in, gone before any of the side is in sight, and comes back to the edge with it (``HandleRide``), so
/// the person sees where the sides came from and where they went.
struct FullScreenHandle: View {
  let side: StageStand.Side
  /// What it does, for assistive technologies.
  let name: String
  /// Whether the sides stand in their places.
  let isOut: Bool
  /// How far a side goes to be out of sight.
  let travel: CGFloat
  /// The sides come in to stand.
  let bring: () -> Void
  @Environment(\.fullScreenPull) private var pull
  // How far in the finger on it is; nil without one, also once the system took it.
  @GestureState private var inward: CGFloat?

  var body: some View {
    Button(action: bring) {
      Image(systemName: symbol)
        .font(Typography.fullScreenHandle)
        .foregroundStyle(Colors.label)
        .frame(width: FullScreenLayout.handle.width, height: FullScreenLayout.handle.height)
        .background { FullScreenGround() }
        .glassEffect(.regular, in: .capsule)
        .frame(width: FullScreenLayout.handleReach.width, height: FullScreenLayout.handleReach.height, alignment: edge)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .highPriorityGesture(slide)
    .named(name)
    .modifier(HandleRide(side: side, isOut: isOut, travel: travel))
    .allowsHitTesting(isShown || inward != nil)
    .accessibilityHidden(!isShown)
    .onChange(of: inward) { _, inward in
      pull?.inward = inward ?? .zero
      pull?.side = inward == nil ? nil : side
    }
    // Gone under a finger, as with the visit's end, it hears of no lift.
    .onDisappear {
      if pull?.side == side {
        pull?.side = nil
      }
    }
  }

  // Told in the same turn the finger lets go, so the sides never stand nowhere between the two.
  private var slide: some Gesture {
    DragGesture(minimumDistance: FullScreenLayout.handleSlack, coordinateSpace: .global)
      .updating($inward) { drag, inward, _ in
        inward = drag.translation.width * side.inward
      }
      .onEnded { drag in
        if FullScreenLayout.comes(thrown: drag.predictedEndTranslation.width * side.inward, travel: travel) {
          bring()
        }
      }
  }

  // Whether it stands at the edge: not while the sides stand or move with a finger.
  private var isShown: Bool {
    !isOut && pull?.side == nil
  }

  private var symbol: String {
    switch side {
    case .leading: "chevron.compact.right"
    case .trailing: "chevron.compact.left"
    }
  }

  private var edge: Alignment {
    switch side {
    case .leading: .leading
    case .trailing: .trailing
    }
  }
}

#if DEBUG
  #Preview("At both sides, light and dark") {
    LightAndDark {
      HStack {
        ForEach([StageStand.Side.leading, .trailing], id: \.self) { side in
          FullScreenHandle(side: side, name: "Show Controls", isOut: false, travel: .zero) {}
        }
      }
      .padding()
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
