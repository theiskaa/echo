#if os(iOS)
  import Testing

  @testable import EchoMobile

  @MainActor
  struct DeviceSignalsLiveTests {
    @Test("the device's own signals tell a first reading once its network's path has come", .timeLimit(.minutes(1)))
    func firstReading() async {
      var readings = DeviceSignals.live
        .follow()
        .makeAsyncIterator()
      #expect(await readings.next() != nil)
    }
  }
#endif
