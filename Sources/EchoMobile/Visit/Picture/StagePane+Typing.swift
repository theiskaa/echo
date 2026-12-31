import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

extension StagePane {
  /// The person moved the view by hand, zooming to a zoom or panning: the caret isn't followed until they type, and
  /// the zoom to type takes it in (``TypingZoom/personMoved(to:fit:typing:caret:)``).
  ///
  /// - Parameter value: The zoom they came to; nil for a pan.
  func movedByHand(to value: CGFloat?) {
    caretFollow.handMoved()
    if value == nil {
      windowAim.panned()
    } else {
      windowTimer?.cancel()
      windowAim.zoomedByHand()
    }
    guard let fit else {
      return
    }
    let kept = typingZoom.zoom
    typingZoom.personMoved(to: value, fit: fit, typing: input.typing, caret: caretHeight)
    if typingZoom.zoom != kept {
      events.keepTypingZoom(typingZoom.zoom)
    }
  }

  /// The visit ends, or another display shows, and the zoom to type with it, as if the person put the keyboard away:
  /// the zoom and the middle from before come back at once, before the zoom is kept for the display, so the zoom kept
  /// is the person's own, the next visit's keyboard zooms afresh, and nothing comes back on a display it wasn't of.
  func endTypingZoom() {
    if let back = typingZoom.keyboardWent(byPerson: true) {
      take(back.zoom, middle: back.middle)
    }
  }

  /// The scale the visit is left at: the person's own, from before a zoom to type they haven't moved since.
  var ownScale: ViewerScale {
    guard !restsFilling else {
      return .fit
    }
    return typingZoom.moved ? scale : typingZoom.before?.zoom.scale ?? scale
  }

  /// Zoom to Type was turned off: a zoom to type that holds ends as if the keyboard were put away, back to the zoom and
  /// the middle from before unless the person zoomed or panned meanwhile, and the caret is no longer followed. The
  /// keyboard stays as it is.
  func zoomToTypeOff() {
    if fit != nil, let back = typingZoom.keyboardWent(byPerson: true) {
      zoomTyping(back.zoom, about: back.middle ?? Self.centre, middle: back.middle)
    }
  }

  /// Follows the input for the zoom to type and the caret: Echo's keyboard coming or going over the picture while
  /// controlling, and what goes to the Mac.
  func followTyping() {
    let follower = StageFollower(
      controlChanged: { [weak self] _ in self?.keyboardChanged() },
      keysChanged: { [weak self] in self?.keyboardChanged() },
      sent: { [weak self] message, held in self?.sent(message, held: held) }
    )
    input.follow(for: self, follower)
  }

  /// The caret the Mac told: a zoomed view follows it while the person types (``CaretFollow``); an app that tells none
  /// is never followed.
  ///
  /// - Parameter region: The caret; nil where the app won't say.
  func caretHeard(_ region: Region?) {
    if region != nil {
      input.clickAim.forget()
    }
    caret = region.map { PictureParts.share($0) }
    lookAgainAtCaret()
  }

  /// The caret the view keeps in sight now: the last the Mac told, else, for an app that tells none, the field-sized
  /// box about the last click once typing started soon after it (``ClickAim``), while zoomed and the person types
  /// without their hand pausing it (``CaretFollow``); nil otherwise, as for a caret off its field's window, one the app
  /// moves by itself, typing long after a click, or with Zoom to Type off.
  var followedCaret: CGRect? {
    caretFollow.follows(at: input.elapsed()) ? zoomedCaret : nil
  }

  // What a zoomed view would keep in sight; nil at Fit, with Zoom to Type off, with nothing to aim at, or with a
  // window just opened, whose focus moves nothing.
  private var zoomedCaret: CGRect? {
    zoomsToType && zoom != .fit && !input.clickAim.openedWindow ? aimedCaret : nil
  }

  /// How tall the caret the Mac told is, in its points, which the zoom to type reads the text's size by; nil where the
  /// app tells none or the display's size isn't known.
  var caretHeight: CGFloat? {
    TypingZoom.caretHeight(caret, on: points)
  }

  /// What the zoom to type aims at: the caret the Mac told, else the box about the click typing started soon after.
  var aimedCaret: CGRect? {
    caret ?? input.clickAim.box(on: points)
  }

  /// Whether the room Echo's keyboard takes at the picture's foot is still to change as it comes or goes
  /// (``TypingZoom/roomComing(keyboardUp:keyboard:floating:)``).
  var keyboardRoomComing: Bool {
    TypingZoom.roomComing(keyboardUp: keyboardUp, keyboard: room?.keyboard ?? .zero, floating: floating != nil)
  }

  /// The room the picture shows in changed, or Echo's keyboard floats elsewhere over it: with the keyboard up the caret
  /// is kept in sight, however long ago the person typed, unless they moved the view or the app moves it by itself.
  func roomChangedAtCaret() {
    if keyboardUp, caretFollow.allows(at: input.elapsed()), let caret = zoomedCaret {
      stage.followCaret(caret)
    } else {
      lookAgainAtCaret()
    }
  }

  /// The caret followed is looked at again, as the Mac told it or a zoom to type came to rest: the view moves the least
  /// that keeps it in sight, and nothing where it shows already.
  func lookAgainAtCaret() {
    if let caret = followedCaret {
      stage.followCaret(caret)
    }
  }

  /// Echo's keyboard comes, goes or changes height over `duration` seconds, as it tells: the zoom to type moves on the
  /// spring it moves on from now, and one under way takes it as the room it leaves comes.
  ///
  /// - Parameter duration: How long it takes, in seconds; none for at once, which changes nothing.
  func keyboard(moves duration: Double) {
    if duration > 0 {
      keyboardTime = duration
      keyboardRests = elapsed() + .seconds(duration)
    }
  }

  /// How much longer Echo's keyboard, and the pad that rides it, take to come to rest, in seconds; a whole rise while
  /// the keyboard is still to tell its room.
  var keyboardSettles: Double {
    guard !keyboardRoomComing else {
      return TypingZoom.roomWait + (keyboardTime ?? Motion.zoomSettle)
    }
    return max(.zero, (keyboardRests - elapsed()) / .seconds(1))
  }

  /// Echo's keyboard floats over the window there, or no longer does: a caret followed is looked at again, so a
  /// keyboard moved over it moves the view, and one moved beside it moves nothing.
  ///
  /// - Parameter frame: Where, in the window's coordinates; nil while it is docked or down.
  func keyboard(floatsOver frame: CGRect?) {
    guard frame != floating else {
      return
    }
    floating = frame
    if frame != nil {
      roomChangedAtCaret()
    }
  }

  /// Echo's keyboard goes from over the picture: put away by the person, or as they took Watch or left, the zoom to
  /// type ends; as focus left a field, which says so here before it puts the keyboard away, it holds.
  ///
  /// - Parameter byPerson: Whether the person put it away, rather than focus leaving a field.
  func keyboardWent(byPerson: Bool) {
    guard keyboardUp else {
      return
    }
    mapAsked = false
    keyboardUp = false
    if byPerson {
      input.clickAim.forget()
    }
    if fit != nil, let back = typingZoom.keyboardWent(byPerson: byPerson) {
      zoomTyping(back.zoom, about: back.middle ?? Self.centre, middle: back.middle)
    }
  }

  // Echo's keyboard came over the picture while controlling, and the zoom to type begins unless Zoom to Type is off,
  // or went by the person. A pause control comes back from leaves both, as the keyboard stays up over it, and so does a
  // look elsewhere, which it comes back from.
  private func keyboardChanged() {
    guard input.keyboardAsked else {
      keyboardWent(byPerson: true)
      return
    }
    guard !keyboardUp, input.typing else {
      return
    }
    keyboardUp = true
    caretFollow.keyboardCame(at: input.elapsed())
    input.clickAim.typed(at: input.elapsed())
    zoomToType()
  }

  // The zoom to type begins, unless Zoom to Type is off or the picture is on its way to a window.
  private func zoomToType() {
    guard zoomsToType, !goesToWindow, let fit else {
      return
    }
    // As large as only fills the room is its Fit, which comes back as the ordinary page's too.
    let shown = restsFilling ? .fit : zoom
    if let window = windowTypedIn {
      typingZoom.wentToWindow(shown, middle: window.isPanned ? middle : window.middle, typing: true)
      return
    }
    let click = input.clickAim.place ?? place
    let steady = caretFollow.strays(at: input.elapsed()) ? nil : caret
    let anchor = TypingZoom.anchor(caret: steady, click: click, pointer: input.pointerPoint(in: Self.unit))
    if let target = typingZoom.keyboardCame(over: shown, middle: middle, fit: fit, caret: caretHeight) {
      leaveWindow()
      zoomTyping(target, about: anchor, middle: anchor)
    }
  }

  // Zooms to type, or back from it, on the stage's settle spring, which a settle under way is sent on by; not at all
  // while fingers hold the stage's zoom, so the zoom never changes under them and is theirs once let go; at once with
  // no stage.
  private func zoomTyping(_ target: PictureZoom, about anchor: CGPoint, middle: CGPoint?) {
    // The keyboard says why it zooms, so no zoom hint shows.
    answered(stage.zoom(target, anchor, .typing), target, middle: middle)
  }

  // Something went to the Mac, which the caret's rule hears of. As the person typed, where the Mac names no caret, the
  // place clicked just before is kept in sight, as no caret heard moves the view there.
  private func sent(_ message: InputMessage, held: Modifiers) {
    caretFollow.sent(message, held: held, at: input.elapsed())
    if CaretFollow.acts(message) {
      input.clickAim.acted()
    }
    guard CaretFollow.isTyping(message, held: held) else {
      return
    }
    input.clickAim.typed(at: input.elapsed())
    if caret == nil {
      lookAgainAtCaret()
    }
  }

  // A picture one point each way, whose points are shares.
  static let unit = CGSize(width: 1, height: 1)
}
