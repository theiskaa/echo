/// Everything a visit shows round and over the picture: in the card's header, over the picture, and in its place.
public struct ViewerChromeState: Equatable, Sendable {
  /// The other Mac's name and the state under it.
  public var name: String
  /// Where it stands.
  public var status: String
  /// What VoiceOver calls the picture, which it values by ``status``: "Studio's screen".
  public var screenLabel: String
  /// The colour of the state's dot.
  public var dot: ViewerDot
  /// Whether the picture's controls show: they come back with the picture.
  public var hasPicture: Bool
  /// Watching or controlling.
  public var mode: ViewerMode
  /// Whether Control can be chosen: not while the other Mac lets this one only watch.
  public var canControl: Bool
  /// Whether control comes back by itself with the paused picture, as the person was controlling when it paused;
  /// The control shortcut then gives it back for good.
  public var controlReturns = false
  /// What the person chose, which Watch · Control shows: Control while control comes back with the paused picture,
  /// though nothing goes until it does.
  public var chosen: ViewerMode {
    controlReturns ? .controlling : mode
  }
  /// "Watch".
  public var watch: String
  /// "Control".
  public var control: String
  /// "Stats", the stats button's name.
  public var stats: String
  /// "Show Stats", or "Hide Stats" while they show, among a menu's items on the Mac.
  public var statsItem = ""
  /// "Fit".
  public var fit: String
  /// "100%".
  public var actual: String
  /// Fit or 100%.
  public var scale: ViewerScale
  /// Whether the zoom is between Fit and 100%, or past it, so the scale's choices show neither chosen.
  public var between = false
  /// The scale's choice as drawn: none between the stops.
  public var shownScale: ViewerScale? {
    between ? nil : scale
  }
  /// What VoiceOver calls Watch · Control.
  public var modeLabel: String
  /// What the pointer resting on Watch shows.
  public var watchHelp: String
  /// What the pointer resting on Control shows.
  public var controlHelp: String
  /// What the one button for Watch and Control tells of itself where a narrow bar shows it: the mode it switches to
  /// and the shortcut, or why it is greyed out.
  public var modeHint = ""
  /// What VoiceOver calls Fit · 100%.
  public var scaleLabel: String
  /// The menu the controls fold into where the bar has no room for them, named as the menu bar's menu that holds them.
  public var controlsMenu: String
  /// The full-screen button's name: "Full Screen", or "Exit Full Screen" while in it.
  public var fullScreen: String
  /// The full-screen button's symbol: into full screen, or out of it.
  public var fullScreenSymbol: String
  /// The other Mac's displays to choose from, when it has more than one.
  public var displays: [DisplayChoice]
  /// "Display", which names the list of them in the menu the controls fold into.
  public var displayMenu = ""
  /// The id of the one of `displays` shown; nil without a choice.
  public var shownDisplay: UInt32?
  /// "Always Open on This Display", under the list of them.
  public var alwaysOpenItem = ""
  /// Whether the Mac always opens on the display shown.
  public var opensOnShown = false
  /// The shown display's name, when there is a choice.
  public var shownDisplayName: String? {
    displays.first { $0.id == shownDisplay }?.name
  }
  /// Whether the stats show.
  public var showsStats: Bool
  /// The toolbar's button: Disconnect, Cancel or Close; nil for none, as once the visit has ended and the message has
  /// its own Close.
  public var trailing: String?
  /// What fills the window when there is no picture.
  public var message: ViewerMessage?
  /// Whether the picture is drawn dimmed, as it is paused and isn't live.
  public var dimmed = false
  /// The chip over a paused picture, once it has been paused a while.
  public var reconnecting: String?
  /// The line under the chip.
  public var reconnectingDetail: String?
  /// A note at the bottom of the picture, such as why Control is greyed out.
  public var note: String?
  /// Whether ``note`` says the device is warm or hot, which the card its mark opens says too.
  public var noteSaysHeat = false
  /// The control note, shown as control begins.
  public var controlNote: ControlNote
  /// The stats card's rows; none while the card is hidden.
  public var statsLines: [StatsLine]
  /// The same stats for the pad under an iOS picture; nil on a Mac, and while they are hidden.
  public var padStats: PadStatsState?
  /// Files going to the other Mac, or just gone; nil for none.
  public var transfer: CornerCardState?
  /// What the card's action sends: Bring for files waiting, Share… for files saved here, Send Again
  /// for files that failed.
  public var transferAction = ViewerEvent.bringFiles
  /// Whether files dragged over the picture would go there if let go: the picture's edge lights.
  public var dropping = false
  /// The mark beside the state while the device saves; nil while it saves nothing. A Mac's header draws none.
  public var saving: SavingMarkState?
  /// The card that mark opens; nil with no mark.
  public var savingCard: SavingCardState?
  /// The speaker at the picture's top right; nil while there is no picture to hear.
  public var sound: SoundButtonState?
  /// Whether the note sits above the corner card, which takes its place at the bottom.
  public var noteRaised: Bool {
    transfer != nil
  }

  /// Creates the state.
  public init(
    name: String,
    status: String,
    screenLabel: String,
    dot: ViewerDot,
    hasPicture: Bool,
    mode: ViewerMode,
    canControl: Bool,
    watch: String,
    control: String,
    stats: String,
    fit: String,
    actual: String,
    scale: ViewerScale,
    modeLabel: String,
    watchHelp: String,
    controlHelp: String,
    scaleLabel: String,
    controlsMenu: String,
    fullScreen: String,
    fullScreenSymbol: String,
    displays: [DisplayChoice],
    shownDisplay: UInt32?,
    showsStats: Bool,
    trailing: String?,
    message: ViewerMessage?,
    reconnecting: String?,
    reconnectingDetail: String?,
    note: String?,
    controlNote: ControlNote,
    statsLines: [StatsLine]
  ) {
    self.name = name
    self.status = status
    self.screenLabel = screenLabel
    self.dot = dot
    self.hasPicture = hasPicture
    self.mode = mode
    self.canControl = canControl
    self.watch = watch
    self.control = control
    self.stats = stats
    self.fit = fit
    self.actual = actual
    self.scale = scale
    self.modeLabel = modeLabel
    self.watchHelp = watchHelp
    self.controlHelp = controlHelp
    self.scaleLabel = scaleLabel
    self.controlsMenu = controlsMenu
    self.fullScreen = fullScreen
    self.fullScreenSymbol = fullScreenSymbol
    self.displays = displays
    self.shownDisplay = shownDisplay
    self.showsStats = showsStats
    self.trailing = trailing
    self.message = message
    self.reconnecting = reconnecting
    self.reconnectingDetail = reconnectingDetail
    self.note = note
    self.controlNote = controlNote
    self.statsLines = statsLines
  }
}
