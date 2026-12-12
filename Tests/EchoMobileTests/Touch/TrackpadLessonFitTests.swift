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

    @Test("each step of the lesson fits the room it stands in at every text size, Skip with it", arguments: rooms)
    @MainActor
    func fits(_ room: Room) {
      // The card stands clear of the picture's foot.
      let offered = room.onPad ? room.size.height : room.size.height - MainLayout.hintBottom
      for lesson in PreviewStates.trackpadLessons {
        let view = TrackpadLessonView(lesson: lesson, look: room.onPad ? .pad : .card) {}
          .environment(\.dynamicTypeSize, room.text)
        let size = UIHostingController(rootView: view)
          .sizeThatFits(in: CGSize(width: room.size.width, height: offered))
        #expect(size.width <= room.size.width + Self.slack, "\(lesson.gesture) is \(size.width) wide")
        #expect(size.height <= offered + Self.slack, "\(lesson.gesture) is \(size.height) tall")
      }
    }

    // Half a point, for rounding.
    private static let slack: CGFloat = 0.5
  }
#endif
