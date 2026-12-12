#if DEBUG && os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI

  /// The window's root in a debug build launched as a sample (``SampleLaunch``): the sample drawn with no controller,
  /// so it reads no key and dials nothing, for the kind of device it runs on, with the keyboard the launch asks for
  /// and, where it asks for one, a live stage over the sample's picture, whose own still stands on the home's card
  /// while the card is in sight.
  struct SampleRoot: View {
    /// The launch.
    let sample: SampleLaunch
    /// The kind of device it runs on.
    let kind: DeviceKind
    // The live stage's pane, made once as it first shows, and kept here, as the stage holds its pane weakly.
    @State private var pane: StagePane?
    // What draws pictures on the live stage, while the launch asks for them.
    @State private var feed: SampleFeed?
    // Whether the home's card of the open Mac is in sight, as the sample last said.
    @State private var cardInSight = false

    var body: some View {
      MobileGallery(
        name: sample.name,
        device: device,
        width: sample.width,
        compact: sample.compact,
        screen: sample.screen.map { $0 == "black" ? Color.black : Color.white },
        shape: sample.shape,
        typing: sample.keyboard == "YES",
        stage: pane.map { StagePicture(pane: $0) },
        live: pane.map { LiveStillView(still: $0.still) },
        sight: { inSight in
          cardInSight = inSight
          wantStill(of: pane, inSight: inSight)
        },
        scale: pane?.scale ?? .fit,
        presses: pane?.padPresses ?? 0,
        ask: { pane?.ask($0) }
      ) { room in
        pane?.room(room)
      }
      .background(alignment: .topLeading) {
        if sample.keyboard == "YES" {
          KeyboardProbe()
        }
      }
      .task {
        if sample.keyboard == "other" {
          ForeignKeyboard.comesUp()
        }
        if pane == nil, let pointing = sample.stage.flatMap(TouchMode.init(rawValue:)) {
          let made = StageSample.pane(
            pointing: pointing,
            shape: sample.shape,
            device: kind,
            watching: sample.watch || MobileGallery<EmptyView, EmptyView>.watches(sample.name),
            caret: sample.caret
          )
          pane = made
          wantStill(of: made, inSight: cardInSight)
          if sample.frames {
            feed = SampleFeed(layer: made.metalLayer)
            feed?.start()
          }
        }
      }
    }

    // The live stage's still is made while the sample's card is in sight, as a visit's is.
    private func wantStill(of pane: StagePane?, inSight: Bool) {
      let live = HomeLive(cardInSight: inSight, sceneActive: true, covered: false, picture: .live, saving: false)
      pane?.still.want(live.still)
    }

    // The device the samples are drawn for: the one it runs on.
    private var device: SampleDevice {
      switch kind.here {
      case .iPhone: .iPhone
      case .iPad, .mac: .iPad
      }
    }

  }
#endif
