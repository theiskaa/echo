import EchoFront
import EchoUI

/// What the person chose in the window: the row whose page shows, the visit they stepped aside from, the Mac whose name
/// and icon they change, what they typed on the page for adding a Mac, the scan sheet, and which of the list and the
/// page is in front or shows.
nonisolated struct SelectionFacts {
  /// The row the person chose, if any.
  var chosen: Chosen?
  /// The opening of the visit the person last stepped aside from to another page (``VisitShown/opening``), if any.
  var aside: Int?
  /// A Mac's name and icon while they are changed, from its row, its page or in Settings, if they are.
  var editing: MacEdit?
  /// A Mac's Tailscale name or address as typed on the page for adding a Mac.
  var typed = ""
  /// What the window shows of scanning a Mac's code.
  var scan = ScanFacts()
  /// Which is in front while the window is one column wide, the list of Macs or the page.
  var front = MobileFront.list
  /// What the system's sidebar button, or the system laying the two out, last made of the list and the page while the
  /// window has room for both.
  var columns = MobileColumnsChoice()
}
