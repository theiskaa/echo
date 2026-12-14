import EchoLink
import EchoTestSupport
import EchoWire
import Testing

/// What a viewer does and reads of the shared Mac's sound in a session test.
enum SoundViewer {
  /// Asks for a profile, or for none.
  static func want(_ request: UInt32, _ profile: SoundProfile?, on viewer: Link) async throws {
    try await viewer.control.send(.soundWanted(try #require(SoundWanted(request: request, profile: profile))))
  }

  /// Says it is ready for a setup.
  static func ready(_ request: UInt32, epoch: UInt32, on viewer: Link) async throws {
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: request, epoch: epoch))))
  }

  /// The next sound answer, skipping other messages.
  static func answer(on viewer: Link) async throws -> SoundState {
    try await SessionFixture.next(on: viewer) { message in
      guard case .sound(let state) = message else {
        return nil
      }
      return state
    }
  }

  /// Asks and readies once answered configured for that ask and epoch: the listening answer is left to read.
  static func listen(_ request: UInt32, epoch: UInt32, on viewer: Link) async throws {
    try await want(request, .local, on: viewer)
    let configured = try await answer(on: viewer)
    guard case .configured(let setup) = configured.answer else {
      Issue.record("asked \(request), the Mac answered \(String(describing: configured))")
      return
    }
    #expect(configured.request == request)
    #expect(setup.epoch == epoch)
    #expect(await viewer.datagrams.open())
    try await ready(request, epoch: epoch, on: viewer)
  }

  /// Waits for the lock's notice.
  static func notice(_ notice: Notice, on viewer: Link) async throws {
    _ = try await SessionFixture.next(on: viewer) { $0 == .notice(notice) ? true : nil }
  }
}
