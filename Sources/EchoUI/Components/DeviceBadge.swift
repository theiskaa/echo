import SwiftUI

/// The Mac a viewer state or a page is about, drawn as its kind, thin, or on a tile where its figure has one, with what
/// happened as a small badge on its corner, cut out of the Mac by a ring of the ground behind it. Hidden from
/// VoiceOver: the title beside it says what happened.
struct DeviceBadge: View {
  let device: String
  let badge: ViewerBadge?
  let figure: DeviceFigure
  let ground: Color
  let faded: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the Mac.
  ///
  /// - Parameters:
  ///   - device: The Mac's SF Symbol, such as "macstudio" or "laptopcomputer".
  ///   - badge: What happened, or nil for no badge.
  ///   - figure: The sizes it is drawn at.
  ///   - ground: What it stands on, which the badge's ring is drawn in.
  ///   - faded: Whether the Mac is drawn faded, as a row's for a Mac out of reach; its badge never is.
  init(device: String, badge: ViewerBadge?, figure: DeviceFigure, ground: Color, faded: Bool = false) {
    self.device = device
    self.badge = badge
    self.figure = figure
    self.ground = ground
    self.faded = faded
  }

  var body: some View {
    mac
      .overlay(alignment: .bottomTrailing) {
        if let badge {
          Image(systemName: badge.symbol)
            .font(.system(size: figure.badgeIcon, weight: .bold))
            .foregroundStyle(badge.tone.ink)
            .contentTransition(badgeChange)
            .frame(width: figure.badge, height: figure.badge)
            .background(badge.tone.fill, in: Circle())
            .background {
              Circle()
                .fill(ground)
                .padding(-figure.ring)
            }
            .offset(figure.offset)
        }
      }
      .accessibilityHidden(true)
  }

  // The Mac on its tile, or thin on its own.
  @ViewBuilder private var mac: some View {
    if let corner = figure.tileCorner {
      Tile(
        symbol: device,
        side: figure.device.width,
        iconSize: figure.tileIcon,
        shape: .square,
        corner: corner,
        foreground: faded ? Colors.resting : .primary
      )
    } else {
      Image(systemName: device)
        .resizable()
        .scaledToFit()
        .fontWeight(.thin)
        .foregroundStyle(Colors.secondaryLabel)
        .opacity(faded ? MainLayout.dimmed : 1)
        .frame(width: figure.device.width, height: figure.device.height)
    }
  }

  // A badge that changes, as waiting becoming ended, swaps its symbol in place; with Reduce Motion it cross-fades.
  private var badgeChange: ContentTransition {
    reduceMotion ? .opacity : .symbolEffect(.replace)
  }
}

#if DEBUG
  @MainActor private func badgeSamples(on ground: Color) -> some View {
    HStack(spacing: Spacing.xxxl) {
      DeviceBadge(
        device: "macstudio",
        badge: ViewerBadge(symbol: "stop.fill", tone: .ended),
        figure: .message,
        ground: ground
      )
      DeviceBadge(
        device: "laptopcomputer",
        badge: ViewerBadge(symbol: "exclamationmark", tone: .waiting),
        figure: .message,
        ground: ground
      )
      DeviceBadge(
        device: "laptopcomputer",
        badge: ViewerBadge(symbol: "checkmark", tone: .ready),
        figure: .page,
        ground: Colors.card
      )
    }
    .padding(Spacing.xxxl)
    .background(ground)
  }

  #Preview("Ended, waiting and ready") {
    badgeSamples(on: Colors.card)
  }

  #Preview("Ended, waiting and ready, dark") {
    badgeSamples(on: Colors.cardOnStage)
      .preferredColorScheme(.dark)
  }
#endif
