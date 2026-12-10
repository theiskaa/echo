#if os(iOS)
  import SwiftUI

  /// The view behind Settings' shortcut card that takes the keys while the control shortcut records
  /// (``ShortcutResponderView``). It draws nothing.
  struct ShortcutResponder: UIViewRepresentable {
    /// The recorder it hands the presses to.
    let recorder: MobileShortcutRecorder

    func makeUIView(context: Context) -> ShortcutResponderView {
      ShortcutResponderView(recorder: recorder)
    }

    func updateUIView(_ view: ShortcutResponderView, context: Context) {
      // Whether it records, read here, is followed: as it changes, SwiftUI updates the view.
      view.follow(recording: recorder.isRecording)
    }
  }
#endif
