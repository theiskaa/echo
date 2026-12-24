import SwiftUI

/// A view with a disc of its own that the splash's may land on: it offers where the disc is, and is told when to leave
/// it out, as the splash's is on its way to it.
struct SplashOffer<Content: View>: View {
  /// What its disc is; nil while it offers none, as when it can't be seen.
  let kind: SplashLanding.Kind?
  /// The splash's; nil where none plays.
  let landings: SplashLandings?
  /// Where the disc is, from the view's frame.
  var disc: @Sendable (CGRect) -> CGRect = { $0 }
  /// The view, given whether it draws its disc.
  @ViewBuilder let content: (_ showsDisc: Bool) -> Content
  @Namespace private var place

  var body: some View {
    content(landings?.hides(place) != true)
      .onGeometryChange(for: SplashLanding?.self) { [kind = landings == nil ? nil : kind, disc] view in
        kind.map { SplashLanding(kind: $0, disc: disc(view.frame(in: .global))) }
      } action: { landing in
        landings?.offer(landing, by: place)
      }
      .onDisappear { landings?.offer(nil, by: place) }
  }
}

#if DEBUG
  #Preview("The mark with its disc, and without while the splash's is on its way") {
    HStack {
      SplashOffer(kind: .label, landings: nil, disc: EchoLayout.disc) { showsDisc in
        EchoMark(active: true, showsDisc: showsDisc)
          .frame(width: EchoMark.square, height: EchoMark.square)
      }
      EchoMark(active: true, showsDisc: false)
        .frame(width: EchoMark.square, height: EchoMark.square)
    }
    .padding()
  }
#endif
