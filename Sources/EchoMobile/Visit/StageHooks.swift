import EchoFront
import EchoUI

/// What the stage asks of the window it is in, as a visit goes on and as the person uses its picture.
struct StageHooks {
  /// A press landed on the picture while something covers it, so the list of Macs over it can go.
  var uncover: () -> Void = {}
  /// The palette's key went down while controlling.
  var openPalette: () -> Void = {}
  /// A finger slid a side of full screen in to its place, or back out.
  var slid: (StageStand.Side, _ isOut: Bool) -> Void = { _, _ in }
  /// A finger touched the Mac in full screen.
  var touched: () -> Void = {}
  /// A pinch asked for the picture smaller than fills the glass in full screen.
  var pinchedOut: () -> Void = {}
  /// Something was clicked or typed at a Mac only watched, which goes nowhere.
  var triedWatched: () -> Void = {}
  /// A visit moved on or learned which paired Mac it is at, so the paired Macs can be read again.
  var visitChanged: () -> Void = {}
  /// A paired Mac's tailnet's Macs were kept, so a look can ask them while the visit goes on.
  var heardTailnet: () -> Void = {}
}
