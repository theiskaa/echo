#if os(macOS)
  import Testing

  @testable import EchoUI

  struct MacPermissionStateLookTests {
    @Test("VoiceOver calls a permission's row what a click on it does, and one that is on by its words")
    func called() {
      let rows = PreviewStates.introductionPermissions[2].state
      #expect(rows[0].called == "Accessibility, Allowed, So your other devices can click and type here.")
      #expect(rows[1].called == "Allow Screen Recording…")
      #expect(rows[1].words.hasPrefix("Screen & System Audio Recording, "))
    }

    @Test("a permission that isn't on or the one to do now is drawn quieter, passed over or yet to come")
    func dimmed() {
      let samples = PreviewStates.introductionPermissions
      #expect(samples[0].state.map(\.isDimmed) == [false, true])
      #expect(samples[2].state.map(\.isDimmed) == [false, false])
      #expect(samples[4].state.map(\.isDimmed) == [true, false])
    }
  }
#endif
