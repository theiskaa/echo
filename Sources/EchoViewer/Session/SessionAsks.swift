import EchoWire

/// What the front end asked of a session, each set from the app without waiting and read by the session's tasks:
/// what the shared Mac is still to be told of how this viewer wants its picture, against what the Mac holds, and what
/// the window shows now. A cap or focus wanted leaves before the viewport given after it, so a capped session's
/// picture starts capped, and the same one again isn't told twice. Each viewport given is numbered, one higher than the
/// one before, so the Mac's start says which it answers; one asked for again keeps its number.
struct SessionAsks {
  // The cap while the picture can't be seen, the lowest there is. What comes is still decoded, so the newest picture
  // shows at once as the window comes back. On the link bench 10 s of a video in a covered window took 602 pictures,
  // 3.4 MB and 4.1 s of both Macs' processors at 60 a second, against 154, 2.0 MB and 3.0 s at 15.
  private static let unseen = FrameCap.fifteen

  private var viewport: Viewport?
  // The number of the last viewport given in this session.
  private var asked: UInt32 = 0
  // The last viewport the shared Mac was told in this session.
  private var told: Viewport?
  // How many viewports the shared Mac was told and hasn't failed to show. Fewer may be left to fail than this, as a
  // newer one takes the place of one that waits there.
  private var unfailed = 0
  private var cap = FrameCap.sixty
  private var focus: Bool?
  // The cap the shared Mac holds in this session: 60 until it is told another.
  private var capTold = FrameCap.sixty
  // Whether the shared Mac was told focus is wanted in this session: none is until it is.
  private var focusTold = false
  // The newest ask for what can be opened there by name, waiting to go.
  private var things: ThingsWanted?
  // The newest ask for an app's icon, waiting to go: only of a Mac that answered.
  private var icon: AppIconWanted?
  // The newest ask for a window's picture, waiting to go: only of a Mac that answered.
  private var picture: WindowPictureWanted?
  // Whether the Mac welcomed again: until it does it isn't asked what can be opened there.
  private var welcomedAgain = false

  /// Whether the stats show: they are published only then, though they are worked out and logged every second.
  var showsStats = false
  /// How much of the picture can be seen.
  private(set) var sight = PictureSight.seen
  /// Whether frames are still decoded: not once the viewer is leaving.
  var decodes = true
  /// How long a still picture keeps the screen lit, once the app gave another time than the rule's own.
  var screenQuiet: Duration?

  /// The window's size changed: the newest stands, numbered one higher than the one before; the same viewport as the
  /// last given, asked for again, as when its picture is slow to come, keeps that one's number, so its start, whenever
  /// it comes, still answers it.
  ///
  /// - Parameter viewport: The display and the pixels the window now shows it in.
  /// - Returns: Its number, which the Mac's start for it says.
  @discardableResult
  mutating func resize(_ viewport: Viewport) -> UInt32 {
    var numbered = viewport
    if let last = self.viewport ?? told {
      numbered.ask = last.ask
      if numbered == last {
        self.viewport = last
        return asked
      }
    }
    asked &+= 1
    numbered.ask = asked
    self.viewport = numbered
    return asked
  }

  /// The picture is asked for again: the last viewport told goes again, unless a newer one waits.
  mutating func askAgain() {
    viewport = viewport ?? told
  }

  /// The shared Mac said its picture failed.
  ///
  /// - Returns: Whether it may be for a viewport it was told; if not, it is something else there, as its displays.
  mutating func failed() -> Bool {
    defer { unfailed = max(0, unfailed - 1) }
    return unfailed > 0
  }

  /// At most this many new pictures a second are wanted from now on: the newest stands.
  ///
  /// - Parameter cap: The most new pictures a second.
  mutating func cap(_ cap: FrameCap) {
    self.cap = cap
  }

  /// Where the Mac's focus is is wanted, or no longer: the newest stands.
  ///
  /// - Parameter wanted: Whether it is.
  mutating func wantFocus(_ wanted: Bool) {
    focus = wanted
  }

  /// What can be opened there by name is asked for: the newest stands.
  ///
  /// - Parameter wanted: The ask, by its number.
  mutating func askThings(_ wanted: ThingsWanted) {
    things = wanted
  }

  /// An app's icon is asked for: the newest stands.
  ///
  /// - Parameter wanted: The app, as the Mac named it in this session.
  mutating func askIcon(_ wanted: AppIconWanted) {
    icon = wanted
  }

  /// A window's picture is asked for: the newest stands.
  ///
  /// - Parameter wanted: The window, as the Mac named it in this session.
  mutating func askPicture(_ wanted: WindowPictureWanted) {
    picture = wanted
  }

  /// The Mac welcomed again, as only one that drops what it doesn't read does.
  mutating func welcomeAgain() {
    welcomedAgain = true
  }

  /// How much of the picture can be seen may have changed.
  ///
  /// - Parameter sight: How much.
  /// - Returns: Whether that changed.
  mutating func see(_ sight: PictureSight) -> Bool {
    defer { self.sight = sight }
    return sight != self.sight
  }

  /// The next thing to tell the Mac, taken just before it is sent so the newest stands: the cap, the lowest while the
  /// picture itself can't be seen, then whether focus is wanted, each when it isn't what the Mac holds, then the
  /// viewport, if a new one waits, then what can be opened there by name, then an app's icon, then a window's picture.
  /// The Mac holds it from now. While a drop's place is held, a viewport of another display than the Mac was told
  /// waits, the newest standing.
  ///
  /// - Parameter holdingDisplay: Whether a drop's offer at a place waits for its answer; not unless said.
  /// - Returns: The message, nil when nothing new waits that may go.
  mutating func next(holdingDisplay: Bool = false) -> ControlMessage? {
    let cap = sight == .seen ? cap : Self.unseen
    if cap != capTold {
      capTold = cap
      return .frameCap(cap)
    }
    if let focus, focus != focusTold {
      focusTold = focus
      return .focusWanted(FocusWanted(focus))
    }
    if let viewport, !holdingDisplay || told.map({ $0.display == viewport.display }) ?? true {
      self.viewport = nil
      told = viewport
      unfailed += 1
      return .viewport(viewport)
    }
    if welcomedAgain, let wanted = things {
      things = nil
      return .thingsWanted(wanted)
    }
    if let wanted = icon {
      icon = nil
      return .appIconWanted(wanted)
    }
    if let wanted = picture {
      picture = nil
      return .windowPictureWanted(wanted)
    }
    return nil
  }
}
