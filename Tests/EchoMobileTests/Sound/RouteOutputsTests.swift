#if os(iOS)
  import AVFAudio
  import Testing

  @testable import EchoViewer

  /// Which of an iPhone's or iPad's routes play to the person alone: here, as EchoViewer's own tests run on a Mac.
  struct RouteOutputsTests {
    @Test("only a route whose every output is headphones or AirPods plays to the person alone")
    func personal() {
      #expect(RouteOutputs.isPersonal([.headphones]))
      #expect(RouteOutputs.isPersonal([.bluetoothA2DP]))
      #expect(!RouteOutputs.isPersonal([.builtInSpeaker]))
      #expect(!RouteOutputs.isPersonal([.HDMI]))
      #expect(!RouteOutputs.isPersonal([.headphones, .builtInSpeaker]))
      #expect(!RouteOutputs.isPersonal([]))
    }
  }
#endif
