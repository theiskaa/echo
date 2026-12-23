import AppKit

/// A drag from another app over one of Echo's views, as AppKit tells a view of it.
@MainActor
final class HeldDrag: NSObject, NSDraggingInfo {
  let draggingSequenceNumber: Int
  let draggingLocation: NSPoint
  let draggingPasteboard: NSPasteboard
  let draggingDestinationWindow: NSWindow? = nil
  let draggingSource: Any? = nil
  let draggingSourceOperationMask = NSDragOperation.copy
  let draggedImageLocation = NSPoint.zero
  let draggedImage: NSImage? = nil
  let springLoadingHighlight = NSSpringLoadingHighlight.none
  var draggingFormation = NSDraggingFormation.default
  var animatesToDestination = false
  var numberOfValidItemsForDrop = 1

  /// Creates the drag.
  ///
  /// - Parameters:
  ///   - number: Its own number.
  ///   - place: Where it is in the window.
  ///   - pasteboard: What it carries.
  init(_ number: Int, at place: NSPoint, carrying pasteboard: NSPasteboard) {
    draggingSequenceNumber = number
    draggingLocation = place
    draggingPasteboard = pasteboard
  }

  func slideDraggedImage(to screenPoint: NSPoint) {}

  func enumerateDraggingItems(
    options enumOpts: NSDraggingItemEnumerationOptions,
    for view: NSView?,
    classes classArray: [AnyClass],
    searchOptions: [NSPasteboard.ReadingOptionKey: Any],
    using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void
  ) {}

  func resetSpringLoading() {}
}
