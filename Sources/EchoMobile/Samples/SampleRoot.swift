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
    // The keys row as Customize Keys arranges it.
    @State private var keyRow = KeyRowChoice()
    // Whether the sample's visit controls its Mac now, as it opened and as Watch or Control switched it since.
    @State private var controlling: Bool?
    // The live stage's pad's corner: on the side the launch asks, and whether it was used since.
    @State private var places = PadPlacesState()

    var body: some View {
      MobileGallery(
        name: sample.name,
        device: device,
        width: sample.width,
        compact: sample.compact,
        screen: sample.screen.map { $0 == "black" ? Color.black : Color.white },
        shape: sample.shape,
        typing: sample.keyboard == "YES",
        acts: sample.acts,
        stage: pane.map { StagePicture(pane: $0, controlling: controls) },
        live: pane.map { LiveStillView(still: $0.still) },
        sight: { inSight in
          cardInSight = inSight
          wantStill(of: pane, inSight: inSight)
        },
        scale: pane?.scale ?? .fit,
        between: pane?.zoomStanding.between ?? false,
        shownHeight: pane?.shownHeight,
        zoomedPad: pane?.zoomedPad,
        zoomMoves: pane?.zoomMoves ?? false,
        pad: pane.map { pane in
          let input = pane.input
          let step = input.practising ? input.lessonStep : nil
          let lesson = step.map { TrackpadLessonPresenter.state($0, mac: StageSample.mac) }
          let note = input.padLocked && lesson == nil ? MobileWords.dragLocked : nil
          return (room: input.roomIsTrackpad, lesson: lesson, places: places, note: note)
        },
        lift: pane?.lift,
        skip: { pane?.input.skipLesson() },
        ask: { pane?.ask($0) },
        keyboard: { pane?.input.toggleKeyboard() },
        keys: { _ in },
        editors: [
          .row: KeyRowEditorPresenter.state(keyRow),
          .sides: KeyRowEditorPresenter.sides(keyRow, tools: .trailing),
        ],
        edit: { keyRow = KeyRowEditing.apply($0, to: keyRow, at: $1) },
        mode: { mode in
          controlling = mode == .controlling
          if let pane {
            StageSample.show(mode, on: pane)
          }
        }
      ) { room in
        pane?.room(room)
      }
      .environment(\.livePinch, pane?.livePinch)
      .environment(\.fullScreenPull, pane?.pull)
      .modifier(KeyRowSliding())
      .background(alignment: .topLeading) {
        if sample.keyboard == "YES" {
          KeyboardProbe()
        } else if sample.keyboard == "cycle" {
          KeyboardProbe(cycles: true)
        }
      }
      .task {
        if sample.sideways {
          turn()
        }
        if sample.keyboard == "other" {
          ForeignKeyboard.comesUp()
        }
        if pane == nil, let pointing = stagePointing {
          let made = StageSample.pane(
            pointing: pointing,
            shape: sample.shape,
            device: kind,
            watching: !controls,
            caret: sample.caret,
            switching: sample.switching,
            slow: sample.slow
          )
          pane = made
          made.zoomsToType = sample.zoomsToType
          let side = PadPlacesState(leftHanded: sample.left)
          places = side
          made.events.padPlaces = { side }
          made.events.usedPlace = { [weak made] place in
            let used = places.using(place)
            places = used
            made?.events.padPlaces = { used }
          }
          if sample.lesson {
            made.input.startLesson()
          }
          if let cursor = sample.cursor {
            made.showPointer(cursor)
          }
          if let held = sample.held {
            hold(held, on: made)
          }
          if let finger = sample.finger {
            rest(finger)
          }
          wantStill(of: made, inSight: cardInSight)
          if sample.frames {
            feed = SampleFeed(layer: made.metalLayer)
            feed?.start()
          }
        }
      }
    }

    // Turns the window on its side, as a device held so does.
    private func turn() {
      for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
      }
    }

    // How fingers point on the live stage the launch asks for, nil inside for as the room says; nil for no stage.
    private var stagePointing: TouchMode?? {
      guard let stage = sample.stage else {
        return nil
      }
      guard stage != Self.automatically else {
        return .some(nil)
      }
      guard let mode = TouchMode(rawValue: stage) else {
        return nil
      }
      return .some(mode)
    }

    // What the launch says for a live stage whose fingers point as the room says.
    private static let automatically = "automatically"

    // Whether the live stage controls its Mac: as Watch or Control last switched the sample, or as it launched.
    private var controls: Bool {
      controlling ?? !(sample.watch || MobileGallery<EmptyView, EmptyView>.watches(sample.name))
    }

    // The live stage's still is made while the sample's card is in sight, as a visit's is.
    private func wantStill(of pane: StagePane?, inSight: Bool) {
      let live = HomeLive(cardInSight: inSight, sceneActive: true, covered: false, picture: .live, saving: false)
      pane?.still.want(live.still)
    }

    // A drag's button is left down on the live stage's pad with no finger, once the stage follows its input: by the
    // drag lock, as VoiceOver's Start Drag leaves it, or through a grace long enough to see.
    private func hold(_ held: String, on pane: StagePane) {
      // Unstructured: waits for the stage to stand over the sample, then leaves the button down for good.
      Task {
        try? await Task.sleep(for: Self.holdAfter)
        let input = pane.input
        if held == Self.locked {
          input.startDrag(in: Self.unit, at: .seconds(CACurrentMediaTime()))
          return
        }
        var drag = PadDrag()
        drag.committed()
        _ = drag.lifted(locks: false, at: .seconds(CACurrentMediaTime()) + Self.slowGrace)
        input.padDrag = drag
      }
    }

    // A finger rests in the middle of the live stage's pad once it stands, one that drags as the launch asks, or the
    // drawn pointer goes under a corner of the glass.
    private func rest(_ finger: String) {
      // Unstructured: waits for the stage to stand over the sample, then leaves the finger's mark on its pad.
      Task {
        try? await Task.sleep(for: Self.holdAfter)
        for stage in StageView.shown() {
          if finger == Self.corner {
            stage.pointInCorner()
          } else {
            stage.restFinger(dragging: finger == Self.dragging)
          }
        }
      }
    }

    // What the launch says for a finger that drags.
    private static let dragging = "drag"
    // What the launch says for the drawn pointer under a round corner of the glass.
    private static let corner = "corner"
    // What the launch says for a drag the lock holds.
    private static let locked = "locked"
    // How long the stage is given to stand before a drag is left held on it.
    private static let holdAfter = Duration.seconds(2)
    // How much longer the sample's grace runs than a real one, so its ring can be seen.
    private static let slowGrace = Duration.seconds(120)
    // A picture one point each way.
    private static let unit = CGSize(width: 1, height: 1)

    // The device the samples are drawn for: the one it runs on, with fingers pointing as the launch asks.
    private var device: SampleDevice {
      let here: SampleDevice =
        switch kind.here {
        case .iPhone: .iPhone
        case .iPad, .mac: .iPad
        }
      guard let pointing = sample.pointing.flatMap(TouchMode.init(rawValue:)) else {
        return here
      }
      return here.pointing(trackpad: pointing == .trackpad)
    }

  }
#endif
