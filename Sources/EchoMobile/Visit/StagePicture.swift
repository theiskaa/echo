#if os(iOS)
  import EchoUI
  import QuartzCore
  import SwiftUI

  /// The stage (``StageView``), in the window's SwiftUI.
  struct StagePicture: UIViewRepresentable {
    /// The layer the picture is drawn into, which outlives the view.
    let layer: CAMetalLayer
    /// Fit, or 100%.
    let scale: ViewerScale
    /// The shown display's size in pixels, once known.
    let display: CGSize?
    /// What VoiceOver calls the picture: "Studio's screen".
    let label: String
    /// Where the visit stands, as VoiceOver reads it: "Watching".
    let value: String
    /// Receives the size in pixels the picture is drawn at, as it changes.
    let resized: (CGSize) -> Void

    func makeUIView(context: Context) -> StageView {
      StageView(picture: layer, resized: resized)
    }

    func updateUIView(_ view: StageView, context: Context) {
      view.scale = scale
      view.display = display
      view.accessibilityLabel = label
      view.accessibilityValue = value
    }
  }
#endif
