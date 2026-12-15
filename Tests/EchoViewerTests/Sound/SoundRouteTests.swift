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

  @Test("a metered network is asked mono, and Low Data Mode while Echo saves for it the least, whatever the way")
  func network() {
    let metered = SoundNetwork(metered: true)
    let lowData = SoundNetwork(metered: true, lowData: true)
    #expect(SoundRoute.profile(interface: .wired, overTailnet: false, network: metered) == .cellular)
    #expect(SoundRoute.profile(interface: .wifi, overTailnet: true, network: metered) == .cellular)
    #expect(SoundRoute.profile(interface: .wired, overTailnet: false, network: lowData) == .lowData)
    #expect(
      SoundRoute.profile(interface: .cellular, overTailnet: nil, network: SoundNetwork(lowData: true)) == .lowData
    )
  }

  @Test("an hour of sound costs its bit rate and each packet's 80 bytes: 36 MB on cellular, 29 MB in Low Data")
  func hourCost() {
    #expect(SoundRoute.bytesPerHour(.local) == 72_000_000)
    #expect(SoundRoute.bytesPerHour(.tailnet) == 50_400_000)
    #expect(SoundRoute.bytesPerHour(.cellular) == 36_000_000)
    #expect(SoundRoute.bytesPerHour(.lowData) == 28_800_000)
  }
}
