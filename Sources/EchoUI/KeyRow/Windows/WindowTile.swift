import SwiftUI

/// A window of the Mac's on its card, one button: its top in a picture with its app's icon and its name under it, or,
/// with no picture, the icon beside its name over its app's, a long name on two lines, alone where both don't fit. The
/// one in front there is ringed, as the Mac's picture is while controlled, or tinted. It tells the pixels its picture
/// is wanted at as it comes into sight, and as it goes. Its picture (``WindowTilePicture``) is drawn apart, so one
/// that comes draws that alone again.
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

  // What its picture is asked for at; none where it shows none.
  private var pixels: CGSize {
    picture > .zero ? WindowCardLayout.pixels(CGSize(width: width, height: picture), scale: scale) : .zero
  }

  private var pictured: some View {
    VStack(alignment: .leading, spacing: WindowCardLayout.captionGap) {
      Color.clear
        .frame(height: picture)
        .overlay(alignment: .top) { WindowTilePicture(window: window) }
        .clipShape(shape)
        .background {
          shape
            .fill(Colors.paletteCard)
            .shadow(color: Colors.padCardShade, radius: WindowCardLayout.tileShade, y: WindowCardLayout.tileShadeDrop)
        }
        .overlay {
          shape.strokeBorder(Colors.windowEdge, lineWidth: WindowCardLayout.edge)
        }
        .overlay {
          ring
            .opacity(window.isFront ? 1 : 0)
        }
      HStack(alignment: .top, spacing: WindowCardLayout.captionGap) {
        WindowTileIcon(icon: window.icon, side: icon)
        WholeWords(words: window.title)
          .font(Typography.rowCommandName)
          .lineLimit(caption > icon ? 2 : 1)
          .multilineTextAlignment(.leading)
          .frame(minHeight: icon)
      }
      .frame(height: caption, alignment: .top)
    }
  }

  // The name's room under the picture: its icon's height, or two lines'.
  private var caption: CGFloat {
    line - picture - WindowCardLayout.captionGap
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
      WindowTileIcon(icon: window.icon, side: WindowCardLayout.nameIcon)
      ViewThatFits(in: .vertical) {
        VStack(alignment: .leading, spacing: .zero) {
          name
          Text(window.app)
            .font(Typography.keyName)
            .foregroundStyle(Colors.secondaryLabel)
            .lineLimit(1)
        }
        name
      }
      Spacer(minLength: .zero)
    }
  }

  private var name: some View {
    Text(window.title)
      .font(Typography.rowLastCommand)
      .lineLimit(2)
      .multilineTextAlignment(.leading)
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
