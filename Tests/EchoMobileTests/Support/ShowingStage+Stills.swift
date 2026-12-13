import EchoTestSupport

@testable import EchoMobile

extension ShowingStage {
  /// What the stage's view does for `pane` as each generation is placed, without its view: the still before stands
  /// and the layer hides behind it, and the generation's first picture drawn fades the layer back in, which `reveals`
  /// counts.
  ///
  /// - Parameters:
  ///   - pane: The pane.
  ///   - reveals: Counts each time the layer comes back.
  /// - Returns: The stage.
  @MainActor
  static func stills(of pane: StagePane, reveals: Recorder<Int>) -> ShowingStage {
    ShowingStage(
      standStill: { [weak pane] image, region in
        if let pane {
          pane.stills.stand(image, region: region, over: pane.metalLayer)
        }
        return .zero
      },
      firstDrawn: { [weak pane] in
        if let pane {
          pane.stills.firstDrawn(in: pane.metalLayer)
          reveals.record(reveals.all.count + 1)
        }
      },
      stillsGone: { [weak pane] in
        if let pane {
          pane.stills.forget(over: pane.metalLayer)
        }
      }
    )
  }
}
