import SwiftUI

/// The glass of a card of the keys, which turns into what stands there while the person talks to type and back
/// (``TalkGlass``): the same glass throughout, so nothing goes and comes. The keys fade out as it starts to move and a
/// talk's piece comes in on it, both inside it, as a container of glass draws its glass over what has none. The keys
/// stay the same views where they stood, take no touch and are passed by VoiceOver meanwhile. With Reduce Motion the
/// glass is in its new place at once and what it holds only fades.
struct TalkCard<Piece: View>: ViewModifier {
  /// The talk; nil while the person doesn't talk.
  let talk: TalkState?
  /// Where the piece stands, from the card's corner; nil where it takes the whole card.
  let place: CGRect?
  /// How far from there the piece starts, and the keys end the other way, so both ride on the glass
  /// (``TalkStand/way(_:)``).
  var way = CGSize.zero
  /// The glass's corner radius.
  let radius: CGFloat
  /// Whether it lies on the Mac's picture, with a ground under its glass (``FullScreenGround``).
  var onPicture = false
  @ViewBuilder let piece: (TalkState) -> Piece
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .modifier(rides(talk == nil ? .zero : CGSize(width: -way.width, height: -way.height)))
      .opacity(talk == nil ? 1 : 0)
      .allowsHitTesting(talk == nil)
      .accessibilityHidden(while: talk != nil)
      .overlay(alignment: .topLeading) {
        ZStack(alignment: .topLeading) {
          if let talk {
            piece(talk)
              .frame(width: place?.width, height: place?.height)
              .padding(.leading, place?.minX ?? .zero)
              .padding(.top, place?.minY ?? .zero)
              .transition(arrival)
          }
        }
        .modifier(rides(talk == nil ? way : .zero))
      }
      .animation(talk == nil ? Motion.cardFills : Motion.cardEmpties, value: talk == nil)
      .glassEffect(.regular, in: glass)
      // Always there, so it moves with the glass where Echo's keyboard brings the two over the picture.
      .background {
        FullScreenGround(glass: glass)
          .opacity(onPicture ? 1 : 0)
      }
      .animation(reduceMotion ? nil : Motion.rowMorph, value: talk == nil)
  }

  private var glass: TalkGlass {
    TalkGlass(place: place, radius: radius, moved: talk == nil ? 0 : 1)
  }

  // Moves what the card holds as its glass moves, on the same spring, or not at all with Reduce Motion.
  private func rides(_ by: CGSize) -> TalkRide {
    TalkRide(by: reduceMotion ? .zero : by, talks: talk != nil)
  }

  // The piece coming into focus on the moving glass, and gone at once as the keys come back.
  private var arrival: AnyTransition {
    .asymmetric(
      insertion: (reduceMotion ? AnyTransition(.opacity) : AnyTransition(.blurReplace))
        .animation(Motion.cardFills),
      removal: AnyTransition(.opacity)
        .animation(Motion.cardEmpties)
    )
  }
}
