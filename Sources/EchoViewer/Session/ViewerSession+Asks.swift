import EchoLink
import EchoWire

// What the front end asks of the session.
extension ViewerSession {
  /// Draws the picture into a sink, such as a window's renderer; its owner then says its size with ``resize(_:)``.
  ///
  /// - Parameter renderer: Where pictures are drawn.
  public func show(with renderer: PictureSink) async {
    await playback.use(renderer, drawn: drawnHere)
  }

  /// Draws the newest picture again, as once the front end lets its generation through to the screen.
  public nonisolated func redraw() async {
    await playback.redraw(drawn: drawnHere)
  }

  /// Sends the person's input to the shared Mac, in order, on the input lane with the acknowledgements, stamped with
  /// when it was queued, so the shared Mac can drop what waited out a stall; a pointer move still waiting is replaced
  /// by a newer one, and while moves keep coming they are paced to the screen's refresh, the newest going, always
  /// ahead of what is sent after it (``MovePacing``).
  ///
  /// - Parameter input: A key, pointer, click, scroll or let go.
  public nonisolated func send(_ input: InputMessage) {
    if case .letGo = input {
      letGoes.withLock { $0.letGo() }
    }
    outbox.put(input.stamped(now()))
  }

  /// Whether the shared Mac's word that a let go sent nothing copied answers the newest let go sent, so a bring asked
  /// with a newer one still waits. Read where the word is acted on, as a let go may go between its coming and then.
  ///
  /// - Parameter nothing: The word.
  /// - Returns: Whether it answers the newest.
  public nonisolated func answersNewest(_ nothing: NothingCopied) -> Bool {
    letGoes.withLock { $0.answers(nothing) }
  }

  /// The pointer's motion ended, as a finger lifted off a trackpad on the glass: a move waiting for the screen's next
  /// refresh goes now, so the last true point is never late.
  public nonisolated func movesEnded() {
    outbox.flush()
  }

  /// Sends a held key's repeat, its key going down again, as ``send(_:)`` does, but for one rule: a repeat still
  /// waiting when a newer one or the key's up is sent goes no more, so a stalled link never brings a burst of them.
  ///
  /// - Parameter key: The key going down again.
  public nonisolated func sendRepeat(_ key: Key) {
    let message = InputMessage.key(key)
    outbox.put(message.stamped(now()), isRepeat: true)
  }

  /// The person asked for the picture again after it stopped: the window says it is connecting until the picture
  /// starts or stops again, so the button never looks dead, and at most ``retryLasts``, after which what kept it away
  /// shows again, as a Mac with no display to show has nothing to answer. The window then sends its size, which
  /// restarts it there. An ask while one waits, or with nothing to try again, is the same ask: it changes nothing, so
  /// the problem the first set aside still comes back.
  public func retryPicture() {
    let problem = watching?.pictureProblem
    let cantDecode = watching?.cantDecode == true
    guard watching?.retrying == false, problem != nil || cantDecode else {
      return
    }
    retry(problem: problem, cantDecode: cantDecode)
    publish()
  }

  /// The shared Mac's picture failed, which shows; but for one asked for before the Mac listed its displays, which
  /// fails while none of them is on. The picture paused then stands until the Mac lists one, when it is asked for
  /// again: at most ``retryLasts`` while the Mac lists nothing at all, and as long as it takes once it said it has no
  /// display now, as it goes on looking, and each new size of the window fails there. A second failure meanwhile that
  /// no new size brought shows: the Mac can't list them either.
  func pictureFailed() {
    let ofViewport = asks.withLock { $0.failed() }
    guard goesByBefore, watching?.retrying == false || listsNone && ofViewport else {
      watching?.note(.pictureFailed)
      return
    }
    retry(problem: .pictureFailed, cantDecode: false)
  }

  /// The shared Mac listed its displays: a picture that failed may come now, so the one last asked for is asked for
  /// again, which the Mac answers with its start, or with the failure again.
  ///
  /// - Parameter displays: The displays.
  func listed(_ displays: Displays) {
    let failed = watching?.pictureProblem == .pictureFailed
    let waited = goesByBefore && watching?.retrying == true
    watching?.describe(displays)
    guard !displays.list.isEmpty else {
      return
    }
    goesByBefore = false
    if waited {
      retry(problem: .pictureFailed, cantDecode: false)
    }
    if failed || waited {
      asks.withLock { $0.askAgain() }
      asked.say()
    }
  }

  // Sets what kept the picture away aside while it is asked for again, until an answer or ``retryLasts``.
  private func retry(problem: Notice?, cantDecode: Bool) {
    watching?.retry()
    retries &+= 1
    let retry = retries
    // Unstructured: the wait for the Mac's answer, which acts only while it is the latest and still unanswered.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Self.retryLasts)) != nil else {
        return
      }
      await self?.retryLasted(retry, problem: problem, cantDecode: cantDecode)
    }
  }

  /// No picture drew here though the window asked the Mac for it again, a few times: the window says this device
  /// can't show the picture, with Try Again, as when decoding gave up, until a picture draws. Nothing while the Mac has
  /// no display on: it has sent none to draw.
  public func pictureNeverDrew() {
    guard !listsNone else {
      return
    }
    watching?.neverDrew()
    publish()
  }

  // Whether the Mac said it has no display on, in a session that carries on a paused picture, and has started no
  // picture since.
  private var listsNone: Bool {
    goesByBefore && watching?.displays.isEmpty == true
  }

  // The newest ask for the picture again had no answer in time: what kept it away shows again, with its button.
  private func retryLasted(_ retry: Int, problem: Notice?, cantDecode: Bool) {
    guard retry == retries, !listsNone, watching?.retryLapsed(problem: problem, cantDecode: cantDecode) == true else {
      return
    }
    publish()
  }

  /// The window's size changed; the newest size is sent, in order, numbered one higher than the one before in this
  /// session, so the Mac's start for it says it answers it.
  ///
  /// - Parameter viewport: The display and the pixels the window now shows it in.
  /// - Returns: Its number, which the Mac's start for it says.
  @discardableResult
  public nonisolated func resize(_ viewport: Viewport) -> UInt32 {
    let ask = asks.withLock { $0.resize(viewport) }
    asked.say()
    return ask
  }

  /// Asks the shared Mac for at most this many new pictures a second from now on, as when this device runs warm or
  /// saves energy. The newest stands, and a capped session says so before its first viewport, so the Mac's picture
  /// starts capped. A session never given a cap tells the Mac none while its picture can be seen.
  ///
  /// - Parameter cap: The most new pictures a second; 60 is no cap at all.
  public nonisolated func cap(_ cap: FrameCap) {
    asks.withLock { $0.cap(cap) }
    asked.say()
  }

  /// Asks the shared Mac for where its focus is, or stops asking, as while the person controls it from a device whose
  /// on-screen keyboard follows the Mac's text fields. The newest stands, and a session that wants it says so before
  /// its first viewport. A session never asked tells the Mac nothing.
  ///
  /// - Parameter wanted: True to ask, false to stop.
  public nonisolated func wantFocus(_ wanted: Bool) {
    asks.withLock { $0.wantFocus(wanted) }
    asked.say()
  }

  /// Asks the shared Mac what can be opened there by name, once it is known to read the ask, as a Mac from before the
  /// second welcome would end the session on it. The newest stands; a Mac that names nothing never answers.
  ///
  /// - Parameter wanted: The ask, its number one higher than the one before.
  public nonisolated func askThings(_ wanted: ThingsWanted) {
    asks.withLock { $0.askThings(wanted) }
    asked.say()
  }

  /// Asks the shared Mac for the icon of an app it named in this session. The newest stands.
  ///
  /// - Parameter wanted: The app.
  public nonisolated func askIcon(_ wanted: AppIconWanted) {
    asks.withLock { $0.askIcon(wanted) }
    asked.say()
  }

  /// Asks the shared Mac for the picture of a window it named in this session. The newest stands, so the next is asked
  /// for once one came.
  ///
  /// - Parameter wanted: The window, and the size its picture shows at.
  public nonisolated func askPicture(_ wanted: WindowPictureWanted) {
    asks.withLock { $0.askPicture(wanted) }
    asked.say()
  }

  /// Lets the screen sleep once the picture has been still this long, from the next time the screen is judged: only
  /// under ``AwakeRule/screen(quietAfter:)``, in place of the rule's own time. Under the activities it changes nothing.
  ///
  /// - Parameter quiet: How long a still picture keeps the screen lit.
  public nonisolated func sleepScreen(after quiet: Duration) {
    asks.withLock { $0.screenQuiet = quiet }
  }

  /// Whether the stats show, so they are published only then; they are worked out and logged every second either way.
  ///
  /// - Parameter shown: Whether they show.
  public nonisolated func showStats(_ shown: Bool) {
    asks.withLock { $0.showsStats = shown }
  }

  /// How much of the picture can be seen: while the window is minimised or covered, the shared Mac is asked for fewer
  /// pictures, which are decoded but not drawn, and this Mac's display may sleep; once it is back the newest one is
  /// drawn, and as many come as before.
  ///
  /// - Parameter sight: How much can be seen.
  public nonisolated func showPicture(_ sight: PictureSight) {
    if asks.withLock({ $0.see(sight) }) {
      sights.say(sight != .unseen)
      asked.say()
    }
  }

  /// The viewer is leaving: frames that still come while its link winds down are dropped as they arrive, never decoded
  /// or drawn, and none asks for a key frame, as a device that left for the background may have no decoder to give.
  public nonisolated func stopPicture() {
    asks.withLock { $0.decodes = false }
  }

  /// What counts the data the link the session runs on carries, from its dial to its end and after: nil until the Mac
  /// lets this one in.
  public nonisolated var tally: LinkTally? {
    counting.withLock { $0 }
  }
}
