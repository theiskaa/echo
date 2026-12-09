#if os(iOS)
  import SwiftUI

  /// The view that reads whether the window fills its screen, in the window's SwiftUI: put behind the window's
  /// content, it takes the content's room and so is laid out again whenever the window's room changes.
  struct SceneFillReader: UIViewRepresentable {
    /// Receives whether the window fills its screen, at first and each time it changes.
    let report: (Bool) -> Void

    func makeUIView(context: Context) -> SceneFillView {
      SceneFillView(report: report)
    }

    func updateUIView(_ view: SceneFillView, context: Context) {}
  }
#endif
