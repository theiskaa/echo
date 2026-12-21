@testable import EchoHost

extension InputPoster {
  @MainActor
  static func exercise(_ poster: InputPoster, _ post: (InputPoster) async throws -> Void) async throws {
    async let working: Void = poster.work()
    try await post(poster)
    poster.finish()
    await working
  }
}
