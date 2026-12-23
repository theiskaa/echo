#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// An iPhone's room, an iPad's, and iPhone Duo's on its cover and inside, in points.
    static let splashPhone = CGSize(width: 402, height: 874)
    static let splashPad = CGSize(width: 1180, height: 820)
    static let splashCover = CGSize(width: 466, height: 678)
    static let splashInside = CGSize(width: 951, height: 669)

    /// The moments the splash stands at: the disc in, the ring filled, just open, well open, and nearly past the
    /// corners.
    static let splashMoments = [0.36, 0.94, 1.10, 1.30, 1.46]

    /// Where a first page has its mark's disc on a Mac and on an iPhone, and a live Mac's dot in the sidebar.
    static let splashMacMark = SplashLanding(
      kind: .label,
      disc: EchoLayout.disc(in: CGRect(x: 372, y: 132, width: 116, height: 116))
    )
    static let splashPhoneMark = SplashLanding(
      kind: .label,
      disc: EchoLayout.disc(in: CGRect(x: 126, y: 211, width: 150, height: 150))
    )
    static let splashDot = SplashLanding(kind: .live, disc: CGRect(x: 57, y: 157, width: 6, height: 6))

    /// The splash standing at each moment in a room, over a page's ground, in light and dark.
    @MainActor static func splashStills(in room: CGSize, landing: SplashLanding, rides: Bool = false) -> some View {
      ScrollView([.horizontal, .vertical]) {
        LightAndDark {
          VStack(spacing: Spacing.l) {
            ForEach(splashMoments, id: \.self) { moment in
              SplashDrawing(time: moment, landing: landing, rides: rides)
                .background(Colors.page)
                .frame(width: room.width, height: room.height)
            }
          }
        }
      }
    }

    /// The splash as it plays over the main window.
    @MainActor static var splashOnMac: some View {
      MainView(state: mainHome) { _ in
      } picture: {
        wallpaper
      }
      .splash(.runs)
      .frame(width: mainSize.width, height: mainSize.height)
    }

    /// The splash as it plays over the home in a room.
    @MainActor static func splash(in room: CGSize) -> some View {
      MobileMainView(state: atHome(mobileHome, macs: homeMacs)) { _ in
      } picture: {
        EmptyView()
      } recorder: {
        EmptyView()
      } camera: {
        EmptyView()
      } live: {
        EmptyView()
      }
      .splash(.runs)
      .frame(width: room.width, height: room.height)
    }
  }
#endif
