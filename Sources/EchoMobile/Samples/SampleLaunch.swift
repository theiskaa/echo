#if DEBUG
  import CoreGraphics
  import EchoWire
  import Foundation

  /// A debug build launched to draw one of the window's sample states in place of the app, read from the launch's
  /// arguments (``MobileConfiguration``): `-sample <name>` names the sample, `-width <points>` draws it that wide, as
  /// in a narrower window, `-compact YES` as one column wide,
  /// `-keyboard YES` brings the keyboard up over it, `-keyboard cycle` up and down every few seconds, or `-keyboard
  /// other` another app's, `-screen white` or `-screen
  /// black` shows the Mac's screen all white or all black, `-shape 16:9` or `-shape 1.54` gives the Mac's screen that
  /// shape, its width to its height, and `-stage touch` or `-stage trackpad` stands a live stage over the sample's
  /// picture, controlling a Mac that isn't there, fingers pointing so, or as the room says with `-stage
  /// automatically`, or only watching it with `-watch YES`; with
  /// `-frames YES` pictures keep landing on it as from a stream, and with `-caret YES` focus goes into a stand-in text
  /// field on it whose caret moves as the person types, and with `-zoomToType NO` too, the stage doesn't zoom to type
  /// or follow it, as with Zoom to Type off; with `-lesson YES` the trackpad's lesson runs on it, and with `-left YES`
  /// its pad's corner stands on the left, with `-switch YES` the Mac it shows has two displays of one size, each kept
  /// at 100% about its own middle, and the stage switches between them every few seconds, and with `-slow YES` its
  /// stand-in Mac answers three times slower, as over a slow link, and with `-cursor copy`, or another of the Mac's
  /// pointer shapes by its number on the wire, its drawn pointer takes that shape. `-held grace` or `-held locked`
  /// leaves a drag's button down on its pad with no finger, through a grace that runs out slowly enough to see, or as
  /// the drag lock holds it. `-finger down` rests a finger in the middle of its pad, and `-finger drag` one that drags;
  /// `-finger corner` puts the drawn pointer under a round corner of the glass.
  /// `-pointing trackpad` or `-pointing touch` draws the sample as fingers point so on the device, whatever its own
  /// way. `-sideways YES` turns the device on its side. A narrower window is approximate: the sample is narrowed inside
  /// the device's whole window.
  struct SampleLaunch {
    /// The sample's name.
    let name: String
    /// How wide it is drawn, in points; nil for the window's width.
    let width: CGFloat?
    /// Whether it is drawn one column wide.
    let compact: Bool
    /// Whether the keyboard comes up over it: "YES" for one of Echo's own, "cycle" for one that comes and goes, "other"
    /// for another app's.
    let keyboard: String?
    /// The Mac's screen as one colour, "white" or "black"; nil for the sample's own picture.
    let screen: String?
    /// The size in pixels of a Mac's screen of the shape asked for; nil for the sample's own.
    let shape: CGSize?
    /// How fingers point on a live stage over the picture, "touch", "trackpad" or "automatically"; nil for no stage.
    let stage: String?
    /// Whether the live stage only watches the Mac, rather than controls it.
    let watch: Bool
    /// Whether pictures keep landing on the live stage.
    let frames: Bool
    /// Whether focus goes into a stand-in text field on the live stage, whose caret moves as the person types.
    let caret: Bool
    /// Whether the live stage zooms to type and follows the caret, as with Zoom to Type on.
    let zoomsToType: Bool
    /// Whether the trackpad's lesson runs on the live stage.
    let lesson: Bool
    /// Whether the live stage's pad has its corner on the left.
    let left: Bool
    /// Whether the live stage switches between two displays of one size every few seconds.
    let switching: Bool
    /// Whether the live stage's stand-in Mac answers three times slower.
    let slow: Bool
    /// The shape the live stage's drawn pointer takes; nil for the arrow.
    let cursor: PointerShape?
    /// How fingers point in the sample, "trackpad" or "touch"; nil for the device's own way.
    let pointing: String?
    /// How the live stage's pad holds a drag's button with no finger, "grace" or "locked"; nil for not at all.
    let held: String?
    /// The finger the live stage's pad shows resting in its middle, "down" or "drag"; nil for none.
    let finger: String?

    /// What the sample does by itself, one after another, as "control,windows,windows,watch", so its motion can be
    /// filmed; none for nothing.
    let acts: [String]
    /// Whether the device is turned on its side as it launches.
    let sideways: Bool

    /// The sample a launch's arguments ask for.
    ///
    /// - Parameter arguments: The launch's arguments, by name; nil when they name no sample.
    init?(arguments: [String: Any]) {
      guard let name = arguments["sample"] as? String else {
        return nil
      }
      self.name = name
      width = (arguments["width"] as? String)
        .flatMap(Double.init)
        .map { CGFloat($0) }
      compact = arguments["compact"] as? String == "YES"
      keyboard = arguments["keyboard"] as? String
      screen = arguments["screen"] as? String
      shape = (arguments["shape"] as? String)
        .flatMap { Self.screen(shaped: $0) }
      stage = arguments["stage"] as? String
      watch = arguments["watch"] as? String == "YES"
      frames = arguments["frames"] as? String == "YES"
      caret = arguments["caret"] as? String == "YES"
      zoomsToType = arguments["zoomToType"] as? String != "NO"
      lesson = arguments["lesson"] as? String == "YES"
      left = arguments["left"] as? String == "YES"
      switching = arguments["switch"] as? String == "YES"
      slow = arguments["slow"] as? String == "YES"
      cursor = (arguments["cursor"] as? String)
        .flatMap { Self.cursor(named: $0) }
      pointing = arguments["pointing"] as? String
      held = arguments["held"] as? String
      finger = arguments["finger"] as? String
      let told = arguments["acts"] as? String ?? ""
      acts = told.split(separator: ",")
        .map(String.init)
      sideways = arguments["sideways"] as? String == "YES"
    }

    // The copy's and the link's pointers by name, any shape by its number on the wire.
    private static func cursor(named name: String) -> PointerShape? {
      switch name {
      case "copy": .copy
      case "link": .link
      default:
        UInt8(name)
          .flatMap(PointerShape.init(rawValue:))
      }
    }

    // How many pixels down a screen of the shape asked for is taken to be.
    private static let shapeHeight = 1000.0

    /// The size in pixels of a screen in a shape, 1,000 pixels down.
    ///
    /// - Parameter words: The shape, as its width to its height, "16:9", or the one over the other, "1.54".
    /// - Returns: The size; nil for words that are no shape.
    static func screen(shaped words: String) -> CGSize? {
      let parts = words.split(separator: ":", omittingEmptySubsequences: false)
        .map { Double($0) }
      guard parts.count <= 2, let across = parts.first ?? nil, let down = parts.count == 2 ? parts[1] : 1,
        across > 0, down > 0
      else {
        return nil
      }
      let width = across / down * shapeHeight
      return CGSize(width: width.rounded(), height: shapeHeight)
    }
  }
#endif
