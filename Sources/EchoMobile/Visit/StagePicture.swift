#if os(iOS)
  import SwiftUI

  /// The stage, in the window's SwiftUI.
  struct StagePicture: UIViewRepresentable {
    let visit: MobileVisit

    func makeUIView(context: Context) -> StageView {
      StageView(visit: visit)
    }

    func updateUIView(_ view: StageView, context: Context) {}
  }
#endif
