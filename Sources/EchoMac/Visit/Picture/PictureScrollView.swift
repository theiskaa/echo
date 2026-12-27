import AppKit

/// The scroll view the picture moves in, its scroll bars over the picture also on a Mac that always shows them. Beside
/// it they would take 17 points of its room the moment it is larger than the room, after the zoom and the place it
/// scrolls to were worked out from all of it.
final class PictureScrollView: NSScrollView {
  // AppKit sets the system's choice here each time that changes.
  override var scrollerStyle: NSScroller.Style {
    get { super.scrollerStyle }
    set { super.scrollerStyle = .overlay }
  }
}
