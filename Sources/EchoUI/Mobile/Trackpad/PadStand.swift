import SwiftUI

/// What stands on the trackpad's place under the picture, the pad itself or a card on it: where the window's state
/// stands the pad, or while a pinch moves past Fit where ``PadRoom`` stands it at the pinch's zoom, so it shrinks and
/// grows back with the fingers at each refresh, not only as the zoom settles; a pinch that leaves it no room puts it
/// away until the zoom settles.
struct PadStand<Content: View>: View {
  /// The pad's frame in the picture's room, as the window's state stands it.
  let deck: CGRect
  /// The picture's room.
  let room: CGSize
  /// The shown display's shape, which a pinch fits the picture by; nil where a pinch doesn't move the pad, as under
  /// the watching card.
  let display: CGSize?
  /// The top of what stands on a keyboard at the room's foot; nil while no keyboard is up.
  let cover: CGFloat?
  /// The halves a fold across the room makes; nil for none.
  var halves: FoldHalves?
  /// What stands there, given the pad's room.
  @ViewBuilder let content: Content
  @Environment(\.livePinch) private var pinch

  var body: some View {
    if let pad = shown {
      content
        .frame(width: pad.width, height: pad.height)
        .offset(x: pad.minX, y: pad.minY)
    }
  }

  // The pad as it shows: where a moving pinch splits the room, which may leave it no room; where no pinch moves, or
  // the room has no split for one, where the state stands it.
  private var shown: CGRect? {
    guard let split = pinching else {
      return deck
    }
    return split.pad
  }

  // The room as a moving pinch splits it; nil while none moves, and where the room has no pad at Fit to split.
  private var pinching: (picture: CGRect, pad: CGRect?)? {
    guard let zoom = pinch?.zoom, let display else {
      return nil
    }
    return PadRoom.split(in: room, display: display, zoom: zoom, cover: cover, halves: halves)
  }
}

#if DEBUG
  #Preview("Where the window stands it, light and dark") {
    let deck = CGRect(x: .zero, y: .zero, width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
    LightAndDark {
      PadStand(deck: deck, room: deck.size, display: nil, cover: nil) {
        TrackpadSurface(places: PadPlacesState())
      }
      .frame(width: deck.width, height: deck.height, alignment: .topLeading)
      .padding()
      .background(Colors.page)
    }
  }
#endif
