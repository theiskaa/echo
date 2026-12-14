import Testing

@testable import EchoViewer

struct SoundRouteTests {
  @Test("a local network gets the richest profile, a tailnet less, cellular mono, and an unknown way the poor path's")
  func profiles() {
    #expect(SoundRoute.profile(interface: .wifi, overTailnet: false) == .local)
    #expect(SoundRoute.profile(interface: .other, overTailnet: true) == .tailnet)
    #expect(SoundRoute.profile(interface: .cellular, overTailnet: true) == .cellular)
    #expect(SoundRoute.profile(interface: nil, overTailnet: nil) == .poorPath)
  }
}
