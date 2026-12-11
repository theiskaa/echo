#if DEBUG && os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI

  /// The window's root in a debug build launched as a sample (``SampleLaunch``): the sample drawn with no controller,
  /// so it reads no key and dials nothing, for the kind of device it runs on, with the keyboard the launch asks for
  /// and, where it asks for one, a live stage over the sample's picture.
  struct SampleRoot: View {
    /// The launch.
    let sample: SampleLaunch
    /// The kind of device it runs on.
    let kind: DeviceKind
    // The live stage's pane, made once as it first shows, and kept here, as the stage holds its pane weakly.
    @State private var pane: StagePane?
    // What draws pictures on the live stage, and measures its frames, while the launch asks for them.
    @State private var feed: SampleFeed?
    @State private var meter: FrameMeter?

    var body: some View {
      MobileGallery(
        name: sample.name,
        device: device,
        width: sample.width,
        compact: sample.compact,
        screen: sample.screen.map { $0 == "black" ? Color.black : Color.white },
        shape: sample.shape,
        typing: sample.keyboard == "YES",
        stage: stage,
        scale: pane?.scale ?? .fit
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
            watching: sample.watch
          )
          pane = made
          if sample.frames {
            feed = SampleFeed(layer: made.metalLayer)
            feed?.start()
            meter = FrameMeter()
            meter?.start()
          }
        }
      }
    }

    // The device the samples are drawn for: the one it runs on.
    private var device: SampleDevice {
      switch kind.here {
      case .iPhone: .iPhone
      case .iPad, .mac: .iPad
      }
    }

    @ViewBuilder private var stage: some View {
      if let pane {
        StagePicture(pane: pane)
      }
    }
  }
#endif
