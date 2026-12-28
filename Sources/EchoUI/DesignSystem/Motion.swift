import SwiftUI

/// Motion: at once, or a short fade on one strong ease-out curve. No zoom, bounce or slide on the picture. Keyboard
/// toggles answer at once; a segmented choice's highlight glides on a spring to show where the choice went.
public enum Motion {
  /// The strong ease-out every fade uses: fast to start, gentle to land.
  public static let curve = (0.23, 1.0, 0.32, 1.0)
  /// The panel's fade as it closes.
  public static let panelClose = 0.1
  /// The panel's and the sidebar's rows coming, going and changing, with what they push and the panel's height
  /// following them.
  public static let panelChange = 0.2
  /// The corner card coming, going, or changing shape around its next message as its words cross-fade, in one
  /// animation: as long as a window easing to its new frame, long enough to follow, short enough that its words never
  /// wait.
  public static let cardReshape = windowFit
  /// A row lighting under the pointer, and letting go.
  static let lightIn = 0.06
  static let lightOut = 0.15
  /// A card (the prompt, the banner) coming in.
  public static let cardIn = 0.15
  /// A card going out, a little faster.
  public static let cardOut = 0.1
  /// A window easing to a new frame, as the permission guide's dock does.
  public static let windowFit = 0.25
  /// The glyph settling to full after breathing.
  public static let glyphSettle = 0.2
  /// A change of state on the card: a message giving way to the picture.
  public static let crossFade = 0.15
  /// The pad's corner fading to nearly nothing once first used: slow, so it is seen to go.
  static let placeFade = 0.6
  /// One breath of the glyph while connecting, in seconds.
  public static let breath = 1.2
  /// The glyph's dimmest while breathing.
  public static let breatheLow = 0.35
  /// The glyph and the viewer's connecting mark, held still with Reduce Motion on.
  public static let breatheStill = 0.6
  /// The glyph while sharing is on but this Mac isn't shared: dim and still, as an item that can't do its work.
  public static let glyphNotShared = 0.35
  /// A segmented choice's highlight gliding to the chosen segment, as Watch to Control or Fit to 100%: a spring with a
  /// touch of give, long enough to see it travel. The input itself changes at once, only the highlight moves.
  static let segmentSlide = Animation.spring(duration: 0.35, bounce: 0.12)
  /// A key of the keys row giving as the finger lands: short enough to be seen in a quick tap.
  static let keyDown = Animation.easeOut(duration: 0.06)
  /// The key coming back up as the finger lifts, with a little give.
  static let keyUp = Animation.spring(duration: 0.32, bounce: 0.45)
  /// The rails beside a sideways picture going quiet: slowly and evenly, so it draws no eye.
  static let railRest = Animation.easeInOut(duration: 1.2)
  /// The arrows' joystick's knob following a finger: a quick spring that keeps up and never jumps.
  static let knobFollow = Animation.interactiveSpring(response: 0.12, dampingFraction: 0.86)
  /// The knob going back to the middle as the finger lifts, within the dial's going.
  static let knobReturn = Animation.spring(duration: 0.15, bounce: 0.2)
  /// The arrows' dial coming up as a finger lands on the arrows: grown out of the key on a short spring with a little
  /// give, so it never snaps into place.
  static let dialIn = Animation.spring(duration: 0.2, bounce: 0.2)
  /// How large the dial is as it starts to grow out of the key and as it has gone back, of its size.
  static let dialFrom = 0.6
  /// How long the dial takes to go back into the key as the finger lifts, and how: quick, so it is out of the way for
  /// the next flick.
  static let dialOut = 0.15
  static let dialLeave = Animation.easeOut(duration: dialOut)
  /// The dial's side lighting again as a held arrow repeats: from how bright, and how long to full, within the gap
  /// between a Mac's repeats at its standard pace, 90 ms; and how long a side takes to go out.
  static let arrowBlink = 0.5
  static let arrowIn = 0.08
  static let arrowOut = 0.1
  /// The control ring going out; it comes in at once with the control it shows on a Mac, and on a spring on iOS
  /// (``modeChange``).
  static let ringOut = strong(ringOutDuration)
  /// How long the control ring takes to go out.
  static let ringOutDuration = 0.12
  /// The control note coming in.
  static let noteIn = strong(0.15)
  /// How long the banner holds after a session starts or changes, before it fades: long enough to read and reach Stop;
  /// the glyph goes on showing the session, and the panel has Stop.
  public static let bannerHold = Duration.seconds(5)
  /// How long the control note holds.
  public static let noteHold = Duration.milliseconds(2400)
  /// The control note going out.
  static let noteOut = strong(noteFade)
  // How long the control note takes to fade, in seconds.
  private static let noteFade = 0.3
  /// How long a line waits to take the control note's place, as the note fades.
  public static let noteGap = Duration.seconds(noteFade)
  /// How long the scan sheet says a read wasn't an Echo code, before it says how to scan again.
  public static let scanNote = Duration.seconds(2)
  /// How long the prompt holds after its request ran out, saying so, before it fades.
  public static let promptRanOut = Duration.seconds(2)
  /// One crossing of Echo's mark while connecting, in seconds: the disc and the ring trading places.
  static let markSwap = 0.9
  /// The touch of give as the mark's parts land in their new places.
  static let markSwapBounce = 0.12
  /// How long the mark rests at each end before crossing back, in seconds.
  static let markHold = 0.5
  /// How small a tick starts as it comes in: from a little under its size, never from nothing.
  static let markFrom = 0.8
  /// A tick landing once a permission is on: a spring with a little give, the one mark that overshoots, as it answers
  /// something the person did.
  static let tickIn = Animation.spring(duration: 0.3, bounce: 0.2)
  /// How far a key swings to either side while another is dragged in Customize Keys, as the Home Screen's apps do:
  /// measured there on iOS 27.0.
  static let jiggle = Angle.degrees(1.7)
  /// How long a jiggling key takes from one side to the other, in seconds, each its own: 0.13 measured there.
  static let jiggleSwing = 0.12...0.14
  /// A jiggling key coming to rest upright.
  static let jiggleRest = strong(0.25)
  /// Before iOS 27, how long nothing is heard of a dragged key, which what it is over hears of on every frame, before
  /// it counts as let go, and as long again before its place fills. By then the system has taken it back there, in
  /// 0.38 s, and its copy covers the place until 1.28 s, as measured on iOS 26.5.
  static let dragSilence = Duration.milliseconds(200)

  /// A number changing in place, as the prompt's countdown: its digits roll to the new one.
  static let numberChange = strong(0.25)

  /// The strong curve over `duration` seconds, for SwiftUI.
  ///
  /// - Parameter duration: The duration in seconds.
  /// - Returns: The animation.
  public static func strong(_ duration: Double) -> Animation {
    .timingCurve(curve.0, curve.1, curve.2, curve.3, duration: duration)
  }
}
