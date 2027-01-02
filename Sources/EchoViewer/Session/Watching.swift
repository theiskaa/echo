import EchoLink
import EchoWire

/// A connected Mac, as the viewer shows it: each fact the Mac reports kept on its own, so a later notice never hides
/// an earlier one that still holds.
public struct Watching: Equatable, Sendable {
  /// Its name.
  public var name: String
  /// The key it let this viewer in with, a paired Mac's by then; nil for one made without a link.
  public var key: KeyHash?
  /// The kind of interface the link to it went over as it connected; nil where the link can't say.
  public var interface: LinkInterface?
  /// The address the link to it was reached at; nil where the link can't say.
  public var reachedAt: String?
  /// The typical round trip lately, once measured.
  public var roundTrip: Duration?
  /// The display shown, once the Mac has told which it has.
  public var display: DisplayInfo?
  /// Every display the Mac has.
  public var displays: [DisplayInfo] = []
  /// The picture the Mac sends now: its display and size in pixels.
  public var stream: StreamStarted?
  /// Whether its screen is locked.
  public var locked = false
  /// Whether the person there allowed this device to unlock it from its lock screen, as it said while locked; never
  /// once it unlocked.
  public var mayUnlock = false
  /// Whether this device may type the password at its lock screen now: it is locked, the person there allowed it, and
  /// it still lets this device control it, which typing the password needs.
  public var unlockable: Bool {
    locked && mayUnlock && control == .allowed
  }
  /// Whether its lid is closed with nothing keeping it awake, so its screen is off and it sleeps and locks within
  /// seconds of any wake, as it said; until it says it no longer is.
  public var lidClosed = false
  /// Whether it lets this viewer control it.
  public var control = ControlLeave.allowed
  /// Whether it posts typing that waited out a stall where only this viewer's own input moved its focus since, as it
  /// said; one from before drops all of it.
  public var typesLate = false
  /// Why it can't show its picture, until a picture starts: Screen Recording off, or a failure.
  public var pictureProblem: Notice?
  /// Whether this Mac couldn't decode the picture it sends, until a key frame decodes, or, where no picture drew
  /// though asked for again, until one draws.
  public var cantDecode = false
  // Whether no picture drew though the window asked for it again, so a key frame decoded but never drawn leaves the
  // picture as unseen as before.
  private var noneDrew = false
  /// Whether a frame of this session has been drawn, so the window shows the picture only once there is one.
  public var pictureShown = false
  /// The display the picture last drawn is of, once one of a picture the Mac started has drawn: input that lands at a
  /// place goes only while it is the display asked for.
  public var drawnDisplay: UInt32?
  /// The generation of the picture drawn last, whose start may come after it: the display it is of is known from then.
  public var drawnGeneration: UInt32?
  /// Whether the picture was asked for again, until it starts or fails again.
  public var retrying = false
  /// Whether something was copied there that macOS there wouldn't let Echo read, until a copy made there comes.
  public var clipboardNotAllowed = false
  /// Whether files were copied there that Echo there couldn't read, or more than a transfer carries.
  public var filesUnreadable = false
  /// Whether the person there ended the session.
  public var ended = false
  /// Whether it ended because another account came in front there, as it said just before.
  public var otherAccount = false
  /// Whether the shared Mac has stopped answering for a moment, as when it sleeps or drops off the network: the
  /// picture is paused until it answers, or the link ends.
  public var silent = false
  /// Whether its replies come late, held up by a silence of over a second that ended before it paused the picture:
  /// until one comes as quickly as ever, what the shared Mac said meanwhile is still to be heard. It may have taken
  /// what was typed over that silence for too late to post.
  public var repliesLate = false
  /// The picture's recent rates and times, once frames flow.
  public var stats: StatsSummary?
  /// Whether the person hears the Mac: off in every new session until they ask.
  public var sound = SoundStanding.off
  /// The profile the Mac set sound up in, while it is set up or plays; nil otherwise.
  public var soundProfile: SoundProfile?
  /// What the sound playing here has done so far, while the stats show and sound plays.
  public var soundCounts: SoundCounts?
  /// Whether the screen here should stay lit, as the session's ``AwakeRule`` says: always false under the activities,
  /// which keep the display awake instead.
  public var screenAwake = false

  /// Creates the state of a Mac just connected.
  ///
  /// - Parameters:
  ///   - name: Its name.
  ///   - key: The key it let this viewer in with.
  ///   - interface: The kind of interface the link to it went over.
  ///   - reachedAt: The address the link to it was reached at.
  public init(name: String, key: KeyHash? = nil, interface: LinkInterface? = nil, reachedAt: String? = nil) {
    self.name = name
    self.key = key
    self.interface = interface
    self.reachedAt = reachedAt
  }

  /// Whether the Mac's sound may play beside its picture: only while a display's picture runs, not while there is
  /// none, it is tried again, the Mac's screen is locked, its picture stopped or this Mac can't decode it, it has gone
  /// quiet, or the session ended. The speaker itself shows only once the picture is drawn.
  public var soundMayPlay: Bool {
    display != nil && !retrying && !locked && pictureProblem == nil && !cantDecode && !silent && !ended
  }

  /// The shared Mac answers as quickly as ever: no silence, nor anything it held up, lasts any longer.
  public mutating func answers() {
    silent = false
    repliesLate = false
  }

  /// Takes in a notice from the Mac.
  public mutating func note(_ notice: Notice) {
    switch notice {
    case .locked:
      locked = true
      mayUnlock = false
    case .unlocked:
      locked = false
      mayUnlock = false
    case .screenRecordingOff, .pictureFailed:
      pictureProblem = notice
      retrying = false
    case .accessibilityOff:
      control = .needsAccessibility
    case .watchOnly:
      control = .watchOnly
    case .controlBack:
      control = .allowed
    case .clipboardNotAllowed:
      clipboardNotAllowed = true
    case .filesUnreadable:
      filesUnreadable = true
    case .ended:
      ended = true
    }
  }

  /// The Mac told which displays it has; the first is shown until another is chosen, and the shown one takes its new
  /// size when its mode changes.
  ///
  /// - Parameter displays: Its displays.
  public mutating func describe(_ displays: Displays) {
    describe(displays.list)
  }

  // As above, of displays already read, as those the visit's session before was told.
  mutating func describe(_ displays: [DisplayInfo]) {
    self.displays = displays
    // The shown display as it is now, so a new mode there reshapes the window; the first when it's gone.
    display = displays.first { $0.id == display?.id } ?? displays.first
  }

  /// A picture started, of the display it names, so any earlier problem with it is over. The Mac's input goes to that
  /// display now, so none lands at a place until a picture of this start's own generation draws, as one may have
  /// before its start came; never by a picture of an earlier start, even of the same display.
  ///
  /// - Parameter started: The stream that started.
  public mutating func pictureStarted(_ started: StreamStarted) {
    pictureProblem = nil
    retrying = false
    stream = started
    drawnDisplay = drawnGeneration == started.generation ? started.display : nil
    display = displays.first { $0.id == started.display } ?? display
  }

  /// This Mac gave up decoding the picture.
  public mutating func couldntDecode() {
    cantDecode = true
    retrying = false
  }

  /// No picture drew though the window asked for it again, a few times: as when this Mac gave up decoding, until a
  /// picture draws.
  public mutating func neverDrew() {
    couldntDecode()
    noneDrew = true
  }

  /// A key frame decoded again, so the picture shows, unless none drew before, which only a picture drawn undoes.
  public mutating func pictureDecoded() {
    cantDecode = noneDrew
  }

  /// A picture drew: one that never drew before shows now.
  public mutating func pictureDrew() {
    if noneDrew {
      noneDrew = false
      cantDecode = false
    }
  }

  /// The person asked for the picture again: any problem is set aside while it is asked for.
  public mutating func retry() {
    pictureProblem = nil
    cantDecode = false
    noneDrew = false
    retrying = true
  }
}
