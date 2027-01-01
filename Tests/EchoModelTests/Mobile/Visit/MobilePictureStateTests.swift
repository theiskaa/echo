import CoreGraphics
import Testing

@testable import EchoModel

struct MobilePictureStateTests {
  private let display = CGSize(width: 1512, height: 982)

  // What a visit from iOS shows round Studio's picture while it watches, nothing drawn over the picture.
  private let watched = ViewerChromeState(
    name: "Studio",
    status: "Watching",
    screenLabel: "Studio’s screen",
    dot: .live,
    hasPicture: true,
    mode: .watching,
    canControl: true,
    watch: "Watch",
    control: "Control",
    stats: "Stats",
    fit: "Fit",
    actual: "100%",
    scale: .fit,
    modeLabel: "Watch or control",
    watchHelp: "Watch  ⌘Esc",
    controlHelp: "Control  ⌘Esc",
    scaleLabel: "Picture size",
    controlsMenu: "View",
    fullScreen: "Full Screen",
    fullScreenSymbol: "arrow.up.left.and.arrow.down.right",
    displays: [DisplayChoice(id: 1, name: "Built-in Retina Display")],
    shownDisplay: 1,
    showsStats: false,
    trailing: "Disconnect",
    message: nil,
    reconnecting: nil,
    reconnectingDetail: nil,
    note: nil,
    controlNote: ControlNote(lead: "Your keys and clicks go to Studio", keys: "⌘ /", tail: "gives back"),
    statsLines: []
  )

  // A picture at `scale`.
  private func picture(_ scale: ViewerScale = .fit) -> MobilePictureState {
    var chrome = watched
    chrome.scale = scale
    return MobilePictureState(shape: scale == .fit ? display : nil, chrome: chrome)
  }

  @Test("at Fit the picture rests at Fit, and at Actual Size zoomed")
  func rests() {
    let fit = picture()
    #expect(fit.restsAtFit)
    #expect(!fit.restsZoomed)
    let actual = picture(.actual)
    #expect(!actual.restsAtFit)
    #expect(actual.restsZoomed)
  }

  @Test("a pinch on its way rests neither at Fit nor zoomed, and once it settles it rests zoomed")
  func pinch() {
    var pinched = picture()
    pinched.shownHeight = 400
    pinched.zoomMoves = true
    #expect(!pinched.restsAtFit)
    #expect(!pinched.restsZoomed)
    pinched.zoomMoves = false
    #expect(pinched.restsZoomed)
    var moving = picture(.actual)
    moving.zoomMoves = true
    #expect(!moving.restsZoomed)
  }

  @Test("a pinch moves the pad by the room's shape only while the room is a trackpad, at Fit and past it")
  func pinchShape() {
    var fit = picture()
    #expect(fit.pinchShape == nil)
    fit.trackpadRoom = true
    #expect(fit.pinchShape == display)
    var past = picture(.actual)
    past.trackpadRoom = true
    #expect(past.pinchShape == nil)
    past.zoomedPad = ZoomedPad(display: CGSize(width: 800, height: 600), zoom: 2)
    #expect(past.pinchShape == CGSize(width: 800, height: 600))
  }

  @Test("the pad's marks show only on the trackpad the person controls with, its lesson not on it")
  func marksPad() {
    var state = picture()
    #expect(!state.marksPad)
    state.trackpadRoom = true
    #expect(state.marksPad)
    state.lesson = TrackpadLessonState(
      gesture: .move,
      line: "Slide one finger to move the pointer",
      short: "Slide to move",
      note: "Just practice: typing still reaches Studio.",
      skip: "Skip",
      progress: "Step 1 of 7"
    )
    #expect(!state.marksPad)
    state.lesson = nil
    let cards = KeyRowCards(left: [], middle: [], right: [])
    state.watching = WatchingBarState(note: "", padTitle: "", padLine: "", take: "", cards: cards, actions: "")
    #expect(!state.marksPad)
  }

  // What the pad says of a visit whose own note is `note`, under the control note where `control` is set.
  private func said(
    _ note: String?,
    control: String? = nil,
    tip: KeyRowTip? = nil,
    _ change: (inout MobilePictureState) -> Void = { _ in }
  ) -> NoteCardState? {
    var state = picture()
    state.chrome.note = note
    if let control {
      state.chrome.controlNote.lead = control
      state.showsControlNote = true
    }
    change(&state)
    return state.noteCard(tip: tip)
  }

  private let missed = KeyRowTip(NoteCardState(title: "Not pasted", words: "Why"), action: .pasteMacCopy)
  private let advice = KeyRowTip(NoteCardState(words: "How"), isAdvice: true)

  @Test("the pad says one note at a time: what the keys did, then the control note, then the visit's own")
  func oneNote() {
    #expect(said("Own", control: "Control", tip: missed) == missed.note)
    #expect(said("Own", control: "Control") == NoteCardState(words: "Control"))
    #expect(said("Own") == NoteCardState(words: "Own"))
    #expect(said(nil) == nil)
  }

  @Test("a tip that only advises gives way to what just happened, but not to the note that the device is hot")
  func adviceGivesWay() {
    #expect(said("Own", tip: advice) == NoteCardState(words: "Own"))
    #expect(said(nil, control: "Control", tip: advice) == NoteCardState(words: "Control"))
    #expect(said("Hot", tip: advice) { $0.chrome.noteSaysHeat = true } == advice.note)
    #expect(said("Hot") { $0.chrome.noteSaysHeat = true } == NoteCardState(words: "Hot"))
  }

  @Test("the note of files dragged over the picture stays off the pad, as they drop on the picture")
  func droppingStaysOnThePicture() {
    #expect(said("Drop to send to Studio") { $0.chrome.dropping = true } == nil)
  }
}
