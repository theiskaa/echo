#if os(macOS)
  import AppKit

  extension ClipboardCopy {
    /// The copy as it goes: a picture of another kind made a PNG, losing nothing, off the main actor, as a large one
    /// takes a while; ``unusable(_:)`` when it can't be read. Anything else is as it was.
    ///
    /// - Returns: The copy.
    @concurrent public func asPNG() async -> ClipboardCopy {
      guard case .picture(let bytes) = self, !HeldPicture.isPNG(bytes) else {
        return self
      }
      let picture = NSBitmapImageRep(data: bytes)
      guard let png = picture?.representation(using: .png, properties: [:]) else {
        Log.clipboard.info("A picture that couldn't be read stays on this Mac")
        return .unusable(.unreadable)
      }
      return .picture(png)
    }
  }
#endif
