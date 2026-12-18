#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  struct TrackpadLessonFitTests {
    // A room the lesson is drawn in: on the pad or in the card over the picture, the text size, and the Mac's display
    // where it fills less than the room.
    struct Room: CustomTestStringConvertible, Sendable {
      let size: CGSize
      let onPad: Bool
      let text: DynamicTypeSize
      var display: CGSize?

      var testDescription: String {
        let shown = display.map { " showing \(Int($0.width))×\(Int($0.height))" } ?? ""
        return "\(onPad ? "pad" : "card") \(Int(size.width))×\(Int(size.height))\(shown) at \(text)"
      }

      // What the lesson is offered: the pad, or the card's frame over the picture's foot.
      var offered: CGSize {
        guard !onPad else {
          return size
        }
        let picture = PictureFit.frame(display: display ?? size, in: size, top: true)
        return TrackpadLessonLayout.card(picture: picture, in: size, foot: MainLayout.hintBottom).size
      }
    }

    // The rooms the lesson was seen to overflow, an upright phone's least pad, a phone's picture sideways and a zoomed
    // one, then the same at the largest text, an upright iPad's pad, and a tall Mac's narrow picture on a phone held
    // sideways at the largest text.
    static let rooms = [
      Room(size: CGSize(width: 386, height: 260), onPad: true, text: .large),
      Room(size: CGSize(width: 250, height: 165), onPad: false, text: .large),
      Room(size: CGSize(width: 397, height: 226), onPad: false, text: .accessibility3),
      Room(size: CGSize(width: 386, height: 260), onPad: true, text: .accessibility5),
      Room(size: CGSize(width: 397, height: 226), onPad: false, text: .accessibility5),
      Room(size: CGSize(width: 250, height: 165), onPad: false, text: .accessibility5),
      Room(size: CGSize(width: 804, height: 420), onPad: true, text: .large),
      Room(
        size: CGSize(width: 700, height: 185),
        onPad: false,
        text: .accessibility5,
        display: CGSize(width: 1080, height: 1920)
      ),
    ]

    @Test(
      "each step of the lesson stands some way whose every word, whole and unshrunk, and Skip on one line fit its room",
      arguments: rooms
    )
    @MainActor
    func fits(_ room: Room) {
      let offered = room.offered
      let look: TrackpadLessonLayout.Look = room.onPad ? .pad : .card
      for lesson in PreviewStates.trackpadLessons {
        let view = TrackpadLessonView(lesson: lesson, look: look) {}
        // Each way at its words' full height, as the lesson weighs it: one that fits is drawn with no word cut.
        let whole = TrackpadLessonLayout.fits(look)
          .first { fit in
            let face = view.face(fit)
              .fixedSize(horizontal: false, vertical: true)
            let size = measure(face, room.text, in: offered)
            return size.width <= offered.width + Self.slack && size.height <= offered.height + Self.slack
          }
        #expect(whole != nil, "no way fits \(lesson.gesture) whole")
        let drawn = measure(view, room.text, in: offered)
        #expect(drawn.width <= offered.width + Self.slack, "\(lesson.gesture) is \(drawn.width) wide")
        #expect(drawn.height <= offered.height + Self.slack, "\(lesson.gesture) is \(drawn.height) tall")
      }
    }

    // The size a view asks for at a text size, offered the room.
    @MainActor
    private func measure(_ view: some View, _ text: DynamicTypeSize, in room: CGSize) -> CGSize {
      UIHostingController(rootView: view.environment(\.dynamicTypeSize, text))
        .sizeThatFits(in: room)
    }

    // Half a point, for rounding.
    private static let slack: CGFloat = 0.5
  }
#endif
