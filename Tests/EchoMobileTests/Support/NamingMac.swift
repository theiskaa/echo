import EchoLink
import EchoTestSupport
import EchoWire
import Testing

/// The Mac's side of a visit that names its windows as it is asked: it answers the viewer's probes, and hands on what
/// else the viewer asks, in order. Only for a link nothing else reads the Mac's side of.
@MainActor
final class NamingMac {
  private let link: EchoLink.Link
  private let asked: AsyncStream<ControlMessage>

  init(_ link: EchoLink.Link) {
    self.link = link
    let (asked, ask) = AsyncStream<ControlMessage>.makeStream()
    self.asked = asked
    link.answer(other: { ask.yield($0) }, closed: { ask.finish() })
  }

  /// Names `windows` once the viewer asks what can be opened here.
  ///
  /// - Parameter windows: The windows, front to back.
  /// - Returns: What it asked.
  /// - Throws: When the link ended first.
  func name(_ windows: [MacWindow]) async throws -> ThingsWanted {
    let wanted = try await next { if case .thingsWanted(let wanted) = $0 { wanted } else { nil } }
    try await link.control.send(.things(MacThings(ask: wanted.ask, firstOf: windows, apps: ["Mail", "Numbers"])))
    return wanted
  }

  /// The next window whose picture the viewer asks for.
  ///
  /// - Returns: What it asked.
  /// - Throws: When the link ended first.
  func pictureWanted() async throws -> WindowPictureWanted {
    try await next { if case .windowPictureWanted(let wanted) = $0 { wanted } else { nil } }
  }

  /// Answers that a window has no picture.
  ///
  /// - Parameter wanted: What the viewer asked.
  /// - Throws: When the link ended.
  func answer(_ wanted: WindowPictureWanted) async throws {
    try await link.control.send(.windowPicture(WindowPicture(answering: wanted, jpeg: .init())))
  }

  /// The next thing the viewer opens.
  ///
  /// - Returns: What it sent.
  /// - Throws: When the link ended first.
  func opened() async throws -> OpenThing {
    while true {
      if case .open(let thing) = try await link.input.receive() {
        return thing
      }
    }
  }

  private func next<Wanted>(_ read: (ControlMessage) -> Wanted?) async throws -> Wanted {
    for await message in asked {
      if let wanted = read(message) {
        return wanted
      }
    }
    return try #require(nil, "the viewer never asked")
  }
}
