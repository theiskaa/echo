import SwiftUI

extension Motion {
  /// The standard ease, gentle at both ends and quicker to start, which the window's fades use.
  static let ease = (0.25, 0.1, 0.25, 1.0)
  /// The curve a page or the header's controls come in on, landing gently.
  static let arrive = (0.22, 0.9, 0.3, 1.0)
  /// The sidebar hiding or showing, the card's edge and the header's inset with it, and the sidebar sliding over the
  /// card: no bounce, and pressed again mid-way it turns back from where it is. On iOS the keys row comes and goes on
  /// it, the picture's card gliding to its new fit with the row. The main window moves on the same spring
  /// (``slideSpring``).
  static let slide = Animation.spring(slideSpring)
  /// How long the sidebar slides, which the window growing to a picture's shape takes too, so the two read as one.
  public static let slideDuration = 0.35
  /// How long the picture's room on iOS stays as it is, once the keys row came or went, before the Mac is told the
  /// picture's new size: twice the row's glide (``slideDuration``). By then the picture rests in its new fit, a spring
  /// of 0.35 s having less than a hundredth of a point left of the 56 pt the row moves it; and a row that a key hides
  /// and the next touch brings back within it tells the Mac nothing, as every size told starts its picture afresh.
  public static let roomSettle = Duration.seconds(slideDuration * 2)
  /// The most a page waits for the clock to leave the bar's row, as on a folded iPhone Duo, before it comes anyway, and
  /// the home's buttons for it to come there (``PageTurn``): about four times the longest it took to leave over ten
  /// openings, 23 to 39 ms with a median of 26 (folded iPhone Duo simulator, iOS 27.2), and not measured on a device.
  static let clockTurnsWithin = Duration.milliseconds(150)
  /// The most the clock stays hidden after the person went back, where the system doesn't say that the page has gone
  /// (``PageTurn``): about twice what the page takes to slide away, 514 to 530 ms over ten ways back (folded iPhone Duo
  /// simulator, iOS 27.2). A page held by a finger isn't counted, as the home is in front only once that lets go.
  static let pageLeavesWithin = Duration.seconds(1)
  /// How long the picture's zoom takes to come to rest, once let go or asked for, on springs with no bounce, in
  /// seconds, for a long move, as from Fit to 100% or on to where a flick lands: at 0.4 s a zoom from rest was 82% of
  /// its way in 200 ms and a move to twice the size rested at 588 ms; at 0.34 s it is 88% there in 200 ms and rests at
  /// 522 ms, quicker within the 0.3 to 0.4 s a zoom's spring is usually given, and still slow enough to follow.
  public static let zoomSettle = 0.34
  /// How long a short settle takes, in seconds, as a snap onto Fit or 100% from near it, back from past an end, or a
  /// small correction: a snap of 8% rests at 327 ms on it where it took 482 ms on the long move's 0.4 s, and no
  /// quicker, so it never reads as a jump. A settle between the two takes a response between.
  public static let zoomSnap = 0.26
  /// How long a move of the picture's view on iOS that no finger drives takes, as the caret kept in sight, on a spring
  /// with no bounce, in seconds; a new target while it moves redirects it from its own speed.
  public static let follow = 0.3
  /// How long the zoom hint takes to fade out, as the control note does.
  public static let zoomHintOut = 0.3
  /// The most a new part of the Mac's picture on iOS waits for the pictures that sharpen its key frame before it takes
  /// the place of the sharp picture before it, once its first picture is drawn.
  public static let sharpenWait = Duration.milliseconds(400)
  /// The most a new part of the Mac's picture on iOS waits for its first picture to land before the Mac is asked for
  /// the picture again, which it starts with a key frame: well past the time a Mac takes to answer a new part, so a
  /// part still waiting then lost its first picture on the way, or the picture never drew.
  public static let firstPictureWait = Duration.milliseconds(1500)
  /// The most a zoom out on the Mac past the picture showing, with no picture of the whole display under it, waits at
  /// the edge of what that picture covers for a picture of the part it asked for before it goes on anyway: an edge
  /// showing a moment beats a zoom that never comes to rest. As long as a new part waits for its first picture before
  /// the Mac is asked again.
  public static let zoomOutHold = Duration.milliseconds(1500)
  /// How long a finger panning the picture on iOS rests before what shows is asked of the Mac, as if it had lifted.
  public static let fingerRest = Duration.milliseconds(150)
  /// A visit switching between watching and controlling on iOS, as one move: the bar's button morphing to the other
  /// symbol, where the Mac stands under its name, the card under the picture giving way to the trackpad or coming back,
  /// and the control ring's edge settling onto the picture, all on this one spring with a little give. A spring takes
  /// over from wherever the last one stood, so a switch back halfway turns round without a jump. Nothing the person
  /// waits on waits for it: control starts or stops at once.
  public static let modeChange = Animation.spring(duration: 0.4, bounce: 0.22)
  /// The watching bar turning into the keys row as the switch begins control, and back as it ends: the mode's spring's
  /// time with no give, so the glass never swings past the row's edges it shares, and a switch back halfway turns
  /// round from wherever it stands.
  static let rowMorph = Animation.spring(duration: 0.4, bounce: 0)
  /// Watch · Control's highlight gliding to the choice: on the Mac a segment's glide of its own; on iOS none, as it
  /// moves in the switch's own transaction (``modeSwitch``), with the card, the bar's words and the ring as one.
  static let modeSegment: Animation? = Platform.pick(mac: segmentSlide, mobile: nil)
  /// The one transaction a visit's switch between watching and controlling is published in, so everything it moves
  /// starts together on the mode's spring: on iOS; on the Mac none, where each part keeps its own.
  public static let modeSwitch: Animation? = Platform.pick(mac: nil, mobile: modeChange)
  /// Whether Watch · Control's highlight fades to the choice with Reduce Motion, as everything else the switch moves
  /// does on iOS; on the Mac it moves at once.
  static let modeSegmentFades = Platform.pick(mac: false, mobile: true)
  /// One state giving way to the next in its place, as connecting to how it ended or a row's spinner to its info
  /// button: the old fades out as the new fades in, and what changes size settles with them, on one move as long as a
  /// card's reshape (``cardReshape``).
  static let stateChange = strong(cardReshape)
  /// What every change takes under Reduce Motion: a fade, never a slide or a rise.
  static let reduced = Animation.easeOut(duration: reducedDuration)
  /// How long a change takes under Reduce Motion: a fade.
  public static let reducedDuration = 0.2
  /// The picture fading in as it first arrives: opacity only, never a zoom. Quick, as it is what the person waits for:
  /// 97 percent of it shows after 100 ms (worked out from the curve).
  static let pictureIn = strong(0.2)
  /// The same where the sidebar slides away as the picture arrives: as long as that slide, so the picture doesn't stand
  /// there whole while its room still grows.
  static let pictureInWithSlide = eased(0.45)
  /// The card's ground darkening as the picture arrives, and lightening as the visit ends.
  static let cardGround = eased(0.4)
  /// The header's words and the toggle's ink turning with the card's ground.
  static let headerInk = eased(0.35)
  /// A page, the header's controls or the prompt's card coming in, with a small rise.
  static let stageIn = Animation.timingCurve(arrive.0, arrive.1, arrive.2, arrive.3, duration: 0.35)
  /// A button answering a finger or a pointer on it, as it is pressed and as it is let go (``HeldScale``).
  static let press = eased(0.1)
  /// How large a button that gives as it is pressed is while it is held, of its size: seen under a thumb, and a step
  /// short of a toy's. Picked by eye, not measured.
  static let held: CGFloat = 0.97
  /// A pressed fill easing back once it is let go; it lands at once as it is pressed.
  static let pressRelease = Animation.easeOut(duration: 0.12)
  /// One ring of the connecting mark, from small and faint to wide and gone.
  static let ringPulse = 1.6
  /// How far apart the three rings start.
  static let ringStagger = 0.53
  /// The rings' curve: quick to leave the mark, slow to fade.
  static let ringCurve = UnitCurve.bezier(
    startControlPoint: UnitPoint(x: 0.2, y: 0.7),
    endControlPoint: UnitPoint(x: 0.3, y: 1)
  )
  /// The control hint: in with a rise, held, then out; 4.2 s in all.
  static let hintIn = 0.5
  static let hintHold = 2.86
  static let hintOut = 0.84
  /// How long the control hint plays, from coming in to gone.
  public static let hintLength = Duration.seconds(hintIn + hintHold + hintOut)
  /// The keys row's scrolling middle showing once that it scrolls: a short ease one key toward the keys waiting, after
  /// a moment for the row to settle in, and the same back.
  static let nudge = Animation.easeInOut(duration: 0.35)
  /// How long the row stands still before the middle shows it scrolls.
  static let nudgeDelay = 0.6
  /// How long a tip about the keys stays, long enough to read its two lines and reach its button.
  public static let tipLength = Duration.seconds(12)
  /// A tap's ring growing and fading where the finger landed, in seconds: quick, as it answers the tap.
  public static let ring = 0.35

  /// A row or a round button lighting under the pointer: quickly as it arrives, a little slower as it leaves.
  ///
  /// - Parameter isHovered: Whether the pointer is over it now.
  /// - Returns: The animation for that change.
  static func hover(_ isHovered: Bool) -> Animation {
    .easeOut(duration: isHovered ? 0.12 : 0.2)
  }

  /// The standard ease (``ease``) over `duration` seconds.
  ///
  /// - Parameter duration: The duration in seconds.
  /// - Returns: The animation.
  static func eased(_ duration: Double) -> Animation {
    .timingCurve(ease.0, ease.1, ease.2, ease.3, duration: duration)
  }
}
