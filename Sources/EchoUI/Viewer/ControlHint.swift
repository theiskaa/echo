import SwiftUI

/// "⌘ Esc takes control", shown as a visit's picture first arrives, and again each time ``ControlHintState`` asks: in
/// from a little below, held long enough to read, then gone. Under Reduce Motion it only fades. It never takes a click.
/// With no key, as said to a finger, it is its words alone.
struct ControlHint: View {
  let hint: ControlHintState
  @State private var plays = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: Spacing.s) {
      if let keys = hint.keys {
        KeyCap(keys: keys)
      }
      Text(hint.words)
        .font(Typography.small)
        .multilineTextAlignment(.center)
        .lineLimit(ControlLayout.growsWithText ? 2 : nil)
        .padding(.vertical, ControlLayout.wrappedButtonPadding)
    }
    .foregroundStyle(Colors.inkOnStage)
    .padding(.horizontal, MainLayout.hintPadding)
    .controlHeight(MainLayout.hintHeight)
    .glassEffect(.regular, in: .capsule)
    .dynamicTypeSize(...ControlLayout.noteLargestText)
    .environment(\.colorScheme, .dark)
    .keyframeAnimator(initialValue: hidden, trigger: plays) { content, pose in
      content
        .opacity(pose.opacity)
        .offset(y: pose.rise)
    } keyframes: { _ in
      KeyframeTrack(\.opacity) {
        CubicKeyframe(1, duration: Motion.hintIn)
        LinearKeyframe(1, duration: Motion.hintHold)
        CubicKeyframe(0, duration: Motion.hintOut)
      }
      KeyframeTrack(\.rise) {
        CubicKeyframe(0, duration: Motion.hintIn)
      }
    }
    .allowsHitTesting(false)
    .accessibilityElement(children: .combine)
    .onAppear { plays = true }
  }

  /// The hint, played afresh for each visit and each time it is asked to play again.
  ///
  /// - Returns: The hint's view.
  static func played(_ hint: ControlHintState) -> some View {
    ControlHint(hint: hint)
      .id([hint.visit, hint.plays])
  }

  private var hidden: ControlHintPose {
    ControlHintPose(opacity: 0, rise: reduceMotion ? 0 : MainLayout.hintRise)
  }
}

#if DEBUG
  #Preview("Playing once") {
    ControlHint(hint: PreviewStates.hint)
      .frame(width: 640, height: 200)
      .background(PreviewStates.wallpaper)
  }
#endif
