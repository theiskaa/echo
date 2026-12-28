import SwiftUI

/// The small round button beside the one that opens a Mac to watch, on the home's card and on the Mac's page: it opens
/// the Mac and takes control from its first picture. A pointer alone, as Take Control's symbol is on a visit; a long
/// press at a large text size shows its name.
struct ControlCircle: View {
  /// "Take Control".
  let name: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: Self.symbol)
    }
    .buttonStyle(.circle(.secondary, .page))
    .accessibilityLabel(name)
    .accessibilityShowsLargeContentViewer {
      Label(name, systemImage: Self.symbol)
    }
  }

  private static var symbol: String {
    "cursorarrow"
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      ControlCircle(name: "Take Control") {}
        .padding()
        .background(Colors.listCard)
    }
  }
#endif
