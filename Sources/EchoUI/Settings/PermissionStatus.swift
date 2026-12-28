import SwiftUI

/// Where a permission stands, at the top of its card: On after a green dot, on a wash of the same green, a button that
/// opens its list in System Settings, or the buttons that move it on, Allow… in the accent, as it is what waits for the
/// person.
struct PermissionStatus: View {
  let row: PermissionRowState
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Group {
      switch row.status {
      case .on(let on, let change):
        Button {
          send(.changePermission(row.id))
        } label: {
          HStack(spacing: ControlLayout.dotGap) {
            StateDot(color: Colors.live)
            Text(on)
            RowChevron()
          }
        }
        .buttonStyle(OnCapsuleStyle())
        .help(change)
        .accessibilityHint(change)
        .transition(MarkEntrance.landing(still: reduceMotion))
      case .allow(let allow):
        Button(allow) { send(.allow(row.id)) }
          .buttonStyle(.capsule(.primary, .small))
          .transition(.opacity)
      case .reopening(let reopening):
        WorkingStatus(text: reopening)
          .transition(.opacity)
      case .reopen(let reopen, let allow):
        HStack(spacing: Spacing.s) {
          if let allow {
            Button(allow) { send(.allow(row.id)) }
              .buttonStyle(.capsule(.primary, .small))
          }
          Button(reopen) { send(.reopen) }
            .buttonStyle(.capsule(allow == nil ? .primary : .quiet, .small))
        }
        .transition(.opacity)
      }
    }
    // The status changes as macOS reports it, in one soft step.
    .animation(Motion.strong(Motion.crossFade), value: row.status)
  }
}

#if DEBUG
  #Preview("Each status") {
    VStack(alignment: .trailing, spacing: Spacing.m) {
      PermissionStatus(row: PreviewStates.screenRecording) { _ in }
      PermissionStatus(row: PreviewStates.accessibility) { _ in }
      PermissionStatus(row: PreviewStates.permission(.reopen("Reopen", allow: "Allow…"))) { _ in }
      PermissionStatus(row: PreviewStates.permission(.reopening("Reopening…"))) { _ in }
      PermissionStatus(row: PreviewStates.screenRecordingRefused) { _ in }
    }
    .padding()
  }
#endif
