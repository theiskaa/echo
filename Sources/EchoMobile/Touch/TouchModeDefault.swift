import CoreGraphics
import EchoUI

/// The way a finger points on a Mac the person never picked one for: the way they chose for every such Mac in Settings,
/// Trackpad until they choose (``TouchMode/preferred(kept:)``), or, while they leave it to Echo with Automatically, the
/// way the picture's room says. A room taller than wide with room for the trackpad under the picture at Fit
/// (``DeckRule``) opens in Trackpad, so an upright iPad has the phone's pad under the picture; any other room opens in
/// Touch where its shorter side leaves a finger room for the Mac's targets, and in Trackpad where it doesn't. What the
/// room says is worked out the first time a visit asks with the room that way up, and kept for the visit while it
/// stays that way up, so a keys row coming or going or a window resized never changes it, while a turn does. It asks
/// the room, never the device, so every iPad's full window comes out Trackpad upright and Touch sideways, a phone's and
/// a folded Duo's Trackpad either way, and a window made very small in Stage Manager Trackpad, as its targets are small
/// too. The person's pick for the Mac always wins. Pure.
nonisolated struct TouchModeDefault {
  /// The shorter side, in points, from which a room opens in Touch: under every iPad's full window, 744 on an iPad
  /// mini, and over every phone's, 440 at most.
  private static let roomy: CGFloat = 600

  // What the room said upright, and sideways, as each was first worked out in the visit.
  private var upright: TouchMode?
  private var sideways: TouchMode?

  /// The mode for this visit, in its room as it is now.
  ///
  /// - Parameters:
  ///   - room: The picture's room, in points.
  ///   - display: The size of the display whose picture shows, in any unit; nil until the Mac says it.
  ///   - picked: The person's pick for this Mac, if they made one.
  ///   - preferred: The way the person chose in Settings for every Mac they picked none for; nil for the room's.
  /// - Returns: The mode; nil while an upright room roomy enough for Touch waits for the display's shape, which says
  ///   whether the trackpad has room under the picture.
  mutating func mode(room: PictureRoom, display: CGSize?, picked: TouchMode?, preferred: TouchMode?) -> TouchMode? {
    if let picked {
      return picked
    }
    if let preferred {
      return preferred
    }
    let whole = room.whole
    guard whole.height > whole.width else {
      let mode = sideways ?? Self.byTargets(whole)
      sideways = mode
      return mode
    }
    if let upright {
      return upright
    }
    let byTargets = Self.byTargets(whole)
    guard byTargets == .touch else {
      upright = byTargets
      return byTargets
    }
    guard let display, display.width > 0, display.height > 0 else {
      return nil
    }
    let picture = PictureFit.frame(display: display, in: room.fitting, top: true)
    let mode = DeckRule.frame(in: room.fitting, picture: picture) == nil ? byTargets : .trackpad
    upright = mode
    return mode
  }

  // Touch where the room's shorter side leaves a finger room for the Mac's targets, Trackpad where it doesn't.
  private static func byTargets(_ room: CGSize) -> TouchMode {
    min(room.width, room.height) >= roomy ? .touch : .trackpad
  }
}
