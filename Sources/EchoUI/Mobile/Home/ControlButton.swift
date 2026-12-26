import SwiftUI

/// Opens a Mac and takes control of it, in words as wide as its place, under the button that only opens it: where text
/// is at an accessibility size, in place of the small symbol beside that button (``ControlCircle``).
struct ControlButton: View {
  /// "Take Control".
  let name: String
  let action: () -> Void

  var body: some View {
    Button(name, action: action)
      .buttonStyle(CapsuleButtonStyle(kind: .secondary, size: .page, outline: .pill(fills: true)))
  }
}

#if DEBUG
  #Preview("At the largest text size, light and dark") {
    LightAndDark {
      ControlButton(name: "Take Control") {}
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
        .environment(\.dynamicTypeSize, .accessibility5)
    }
  }
#endif
