#if os(iOS)
  import Testing

  @testable import EchoMobile
  @testable import EchoUI

  @MainActor
  struct StagePictureRingTests {
    @Test("the ring shows while controlling and through a pause that brings control back, and not while watching")
    func ringFollowsTheChoice() {
      var watching = PreviewStates.controlling
      watching.mode = .watching
      #expect(StagePicture.rings(PreviewStates.controlling))
      #expect(StagePicture.rings(PreviewStates.paused))
      #expect(!StagePicture.rings(watching))
      #expect(!StagePicture.rings(nil))
    }
  }
#endif
