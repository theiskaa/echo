#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  struct TrackpadLessonFitTests {
    // A room the lesson is drawn in: on the pad or in the card over the picture, and the text size.
    struct Room: CustomTestStringConvertible, Sendable {
      let size: CGSize
      let onPad: Bool
      let text: DynamicTypeSize

      var testDescription: String {
        "\(onPad ? "pad" : "card") \(Int(size.width))×\(Int(size.height)) at \(text)"
      }
    }

    // The rooms the lesson was seen to overflow, an upright phone's least pad, a phone's picture sideways and a zoomed
    // one, then the same at the largest text, and an upright iPad's pad.
    static let rooms = [
      Room(size: CGSize(width: 386, height: 260), onPad: true, text: .large),
      Room(size: CGSize(width: 250, height: 165), onPad: false, text: .large),
      Room(size: CGSize(width: 397, height: 226), onPad: false, text: .accessibility3),
      Room(size: CGSize(width: 386, height: 260), onPad: true, text: .accessibility5),
      Room(size: CGSize(width: 397, height: 226), onPad: false, text: .accessibility5),
      Room(size: CGSize(width: 250, height: 165), onPad: false, text: .accessibility5),
      Room(size: CGSize(width: 804, height: 420), onPad: true, text: .large),
    ]

    @Test(
      "each step of the lesson stands some way whose every word, whole and unshrunk, and Skip on one line fit its room",
      arguments: rooms
    )
    @MainActor
    func fits(_ room: Room) {
      // The card stands clear of the picture's foot.
      let offered = CGSize(
        width: room.size.width,
        height: room.onPad ? room.size.height : room.size.height - MainLayout.hintBottom
      )
      let look: TrackpadLessonView.Look = room.onPad ? .pad : .card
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
