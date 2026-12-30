import SwiftUI

/// A window of the Mac's on its card, one button: its top in a picture with its app's icon and its name under it, or,
/// with no picture, the icon beside its name over its app's. The one in front there is ringed, as the Mac's picture is
/// while controlled, or tinted. It tells the pixels its picture shows at as it comes into sight, and as it goes. Until
/// its picture comes, or where the Mac has none of it, its app's icon stands there.
struct WindowTile: View {
  let window: WindowCardState.Window
  /// The picture's height; zero for none.
  let picture: CGFloat
  /// Its whole height.
  let line: CGFloat
  let width: CGFloat
  /// An icon's height under a picture, as scaled.
  let icon: CGFloat
  let send: (WindowCardEvent) -> Void
  // This tile among those of its window: turning the device makes another before this one goes.
  @State private var id = UUID()
  @Environment(\.displayScale) private var scale
  @Environment(\.colorScheme) private var scheme
  @Environment(WindowPictures.self) private var pictures: WindowPictures?

  var body: some View {
    Button {
      send(.open(window.id))
    } label: {
      Group {
        if picture > .zero {
          pictured
        } else {
          named
        }
      }
      .frame(width: width, height: line)
      .contentShape(Rectangle())
    }
    .buttonStyle(WindowTileStyle(tinted: window.isFront && picture == .zero))
    .accessibilityLabel(window.title)
    .accessibilityValue(window.app)
    .accessibilityAddTraits(window.isFront ? .isSelected : [])
    .onChange(of: pixels, initial: true) { _, pixels in
      send(.sees(window.id, pixels, tile: id))
    }
    .onDisappear {
      send(.loses(window.id, tile: id))
    }
  }

  // What its picture takes of the glass; none where it shows none.
  private var pixels: CGSize {
    guard picture > .zero else {
      return .zero
    }
    let across = width * scale
    let down = picture * scale
    return CGSize(width: across.rounded(), height: down.rounded())
  }

  private var pictured: some View {
    VStack(alignment: .leading, spacing: WindowCardLayout.captionGap) {
      Color.clear
        .frame(height: picture)
        .overlay(alignment: .top) { top }
        .clipShape(shape)
        .overlay {
          shape.strokeBorder(Colors.windowEdge, lineWidth: WindowCardLayout.edge)
        }
        .overlay {
          if window.isFront {
            ring
              .modifier(WindowCardFade(apart: true))
          }
        }
      HStack(spacing: WindowCardLayout.captionGap) {
        appIcon(icon)
        Text(window.title)
          .font(Typography.rowCommandName)
          .lineLimit(1)
      }
      .frame(height: icon)
      .modifier(WindowCardFade(apart: true))
    }
  }

  @ViewBuilder private var top: some View {
    let image = pictures?.images[window.id]
    ZStack(alignment: .top) {
      if let image {
        Image(decorative: image, scale: scale)
          .resizable()
          .interpolation(.high)
          .scaledToFill()
          .transition(.opacity)
      } else {
        Colors.fillPressed
          .overlay { appIcon(WindowCardLayout.nameIcon) }
          .transition(.opacity)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: image == nil)
  }

  // Round the picture and never on it.
  private var ring: some View {
    let out = ViewerLayout.ring + WindowCardLayout.ringGap
    return RoundedRectangle(cornerRadius: WindowCardLayout.corner + out, style: .continuous)
      .strokeBorder(Color.accentColor, lineWidth: ViewerLayout.ring)
      .padding(-out)
  }

  private var named: some View {
    HStack(spacing: Spacing.s) {
      appIcon(WindowCardLayout.nameIcon)
      VStack(alignment: .leading, spacing: .zero) {
        Text(window.title)
          .font(Typography.rowLastCommand)
        Text(window.app)
          .font(Typography.keyName)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .lineLimit(1)
      Spacer(minLength: .zero)
    }
  }

  // The app's icon, its place kept until it comes.
  private func appIcon(_ side: CGFloat) -> some View {
    ZStack {
      if let icon = window.icon {
        Image(decorative: icon, scale: scale)
          .resizable()
          .interpolation(.high)
          .transition(.opacity)
      }
    }
    .frame(width: side, height: side)
    .animation(Motion.strong(Motion.crossFade), value: window.icon == nil)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: WindowCardLayout.corner, style: .continuous)
  }
}

#if DEBUG
  #Preview("The one in front and another, with a picture, before it comes, and by name, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ForEach([true, false], id: \.self) { comes in
          tiles(picture: 90, line: 117)
            .environment(comes ? PreviewStates.windowPictures : WindowPictures())
        }
        tiles(picture: .zero, line: WindowCardLayout.nameLine)
      }
      .padding()
    }
  }

  @MainActor private func tiles(picture: CGFloat, line: CGFloat) -> some View {
    VStack(spacing: WindowCardLayout.gap) {
      ForEach(PreviewStates.windowCard.windows.prefix(2)) { window in
        WindowTile(window: window, picture: picture, line: line, width: 166, icon: WindowCardLayout.icon) { _ in }
      }
    }
  }
#endif
