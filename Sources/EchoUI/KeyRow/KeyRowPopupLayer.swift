import SwiftUI

/// Over keys, what their presses pop up (``KeyRowPopups``): a pressed key's callout above it, centred over it or, near
/// an end of what holds the keys, lined up with the key's outer side; and the arrows' dial where the window has room
/// for it (``KeyRowLayout/dialPlace(over:row:above:onRail:)``). None takes a touch, and VoiceOver reads the key itself.
struct KeyRowPopupLayer: ViewModifier {
  /// Whether the keys stand on a rail beside a sideways picture.
  var onRail = false
  /// How far over the keys a fold they stand right under reaches (``PictureRoom/crease``), which each stands clear of.
  var crease: CGFloat = 0

  func body(content: Content) -> some View {
    content
      .overlayPreferenceValue(KeyRowPopups.self) { popups in
        GeometryReader { room in
          ForEach(popups, id: \.key) { shown in
            popup(shown, in: room)
          }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      }
  }

  @ViewBuilder private func popup(_ popup: KeyRowPopup, in room: GeometryProxy) -> some View {
    let key = room[popup.anchor]
    switch popup.kind {
    case .callout(let cap):
      let stand = KeyRowLayout.popupStand(over: key, row: room.size.width)
      pinned(alignment: stand.alignment, at: CGPoint(x: stand.x, y: key.minY - KeyRowLayout.lift - crease)) {
        KeyRowCallout(cap: cap)
      }
    case .dial(let lit, let count, let knob, let leaves):
      let above = room.frame(in: KeyRowLayout.room).minY + key.minY
      let place = KeyRowLayout.dialPlace(over: key, row: room.size.width, above: above, crease: crease, onRail: onRail)
      pinned(alignment: place.alignment, at: place.point) {
        ArrowDial(
          lit: lit,
          count: count,
          knob: knob,
          leaves: leaves,
          side: place.side,
          from: Self.nearest(place.alignment)
        )
      }
    }
  }

  // The point of a popup standing with its `alignment` at the key that is nearest the key.
  private static func nearest(_ alignment: Alignment) -> UnitPoint {
    switch alignment {
    case .bottomLeading: .bottomLeading
    case .bottomTrailing: .bottomTrailing
    case .leading: .leading
    case .trailing: .trailing
    default: .bottom
    }
  }

  // A popup with its side `alignment` at `point`.
  private func pinned(alignment: Alignment, at point: CGPoint, @ViewBuilder _ popup: () -> some View) -> some View {
    Color.clear
      .frame(width: .zero, height: .zero)
      .overlay(alignment: alignment, content: popup)
      .position(point)
  }
}
