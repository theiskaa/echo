import AppKit

/// A cursor as this Mac tells it apart from AppKit's own: its hot spot and its image's bytes. Several share a size and
/// a hot spot (the arrow, not allowed, copy and the contextual menu), so both are needed.
struct CursorPrint: Hashable {
  let hotSpot: CGPoint
  let image: Data

  /// The cursor's print; nil when its image holds no bitmap, as one drawn in code may not.
  ///
  /// - Parameter cursor: The cursor.
  @MainActor
  init?(_ cursor: NSCursor) {
    guard let bitmap = cursor.image.representations.first as? NSBitmapImageRep, let image = bitmap.tiffRepresentation
    else {
      return nil
    }
    hotSpot = cursor.hotSpot
    self.image = image
  }
}
