import Testing

@testable import EchoViewer

struct SoundRouteTests {
  @Test(
    "a cable gets the richest profile, Wi-Fi 20 ms packets, a tailnet less, cellular mono, and an unknown way the poor path's"
  )
  func profiles() {
    #expect(SoundRoute.profile(interface: .wired, overTailnet: false) == .local)
    #expect(SoundRoute.profile(interface: .wifi, overTailnet: false) == .tailnet)
    #expect(SoundRoute.profile(interface: .other, overTailnet: true) == .tailnet)
    #expect(SoundRoute.profile(interface: .cellular, overTailnet: true) == .cellular)
    #expect(SoundRoute.profile(interface: nil, overTailnet: nil) == .poorPath)
  }
}
