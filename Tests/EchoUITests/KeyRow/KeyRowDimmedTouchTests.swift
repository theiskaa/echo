import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct KeyRowDimmedTouchTests {
  // Where the row's keys stand.
  enum Place: CaseIterable {
    case underPicture
    case rail
    case tools
  }

  private static let size = CGSize(width: 400, height: 400)

  @Test(
    "a finger on the row's cards is told while their keys are dimmed, and not once they take it",
    arguments: Place.allCases
  )
  func told(place: Place) {
    #expect(touched(place, enabled: false) == [.touchedDimmed])
    let taken = touched(place, enabled: true)
    #expect(!taken.contains(.touchedDimmed))
  }

  // What the row tells of a finger that lands on its cards.
  private func touched(_ place: Place, enabled: Bool) -> [KeyRowEvent] {
    var state = PreviewStates.keyRow
    state.isEnabled = enabled
    let feed = KeyRowPressFeed()
    var events: [KeyRowEvent] = []
    let row = keys(place, state) { events.append($0) }
      .frame(width: Self.size.width, height: Self.size.height)
      .environment(\.keyRowPressFeed, feed)
    let renderer = ImageRenderer(content: row)
    _ = renderer.cgImage
    events = []
    let y =
      switch place {
      case .underPicture: Self.size.height / 2
      case .rail: KeyRowLayout.key
      case .tools: Self.size.height - KeyRowLayout.key
      }
    feed.land("finger", at: CGPoint(x: Self.size.width / 2, y: y))
    return events
  }

  @ViewBuilder private func keys(
    _ place: Place,
    _ state: KeyRowState,
    send: @escaping (KeyRowEvent) -> Void
  ) -> some View {
    switch place {
    case .underPicture: KeyRow(state: state, send: send)
    case .rail:
      KeyRail(
        state: state,
        side: .leading,
        panelWidth: Self.size.width,
        filesTop: Self.size.height,
        arrowsHeld: false,
        send: send
      )
    case .tools: RailTools(state: state, arrowsHeld: false, send: send)
    }
  }
}
