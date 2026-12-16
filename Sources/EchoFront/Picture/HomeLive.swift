import EchoUI

/// When the home's card of the Mac open here wants a small still of the visit's picture. One is made at once, and
/// again at each beat, while the card is in sight in an active scene with no sheet over the home and the visit shows
/// a live picture; three times slower while the device saves. With the card out of sight, under a sheet, in a scene
/// that isn't active, or while the visit reconnects, none is made and the last one stays, so nothing is timed then.
/// The last one stays only while the scene did: what its hiding emptied is not made again of a paused picture, so a
/// card that reconnects as the app comes back shows the Mac's icon until the picture is live. With no visit let in,
/// before its first picture, and while a message stands in the picture's place there is none: the Mac's icon stands
/// there, never an old picture. Pure.
package struct HomeLive: Equatable {
  /// What a visit has in its picture's place.
  package enum Picture: Equatable {
    /// A picture the Mac goes on drawing.
    case live
    /// Its last picture, while the visit reconnects.
    case paused
  }

  /// What the card's still does.
  package enum Still: Equatable {
    /// One is made now, and again each time this long has passed if a new picture was drawn since.
    case fresh(every: Duration)
    /// None is made, and the last one stays.
    case held
    /// There is none.
    case gone
  }

  /// How long passes between two stills. A starting value, not measured on a device. On an M5 Pro Mac, scaling a 5K
  /// picture to a phone's tile took 2.3 ms at the median and 3.0 ms at the 95th percentile over 60 runs, off the main
  /// actor, and handing the picture over held the render queue's lock for 42 ns at the median.
  package static let beat = Duration.seconds(1)
  /// How long passes between two while the device saves energy: a third of the stills. A starting value, not
  /// measured on a device.
  package static let savingBeat = beat * 3

  /// Whether the view says the card is in sight.
  package var cardInSight = false
  /// Whether the scene is active.
  package var sceneActive = false
  /// Whether Settings or another sheet is over the home.
  package var covered = false
  /// What the visit has in its picture's place; nil with no visit let in, before its first picture, and while a
  /// message stands there.
  package var picture: Picture?
  /// Whether the device saves energy.
  package var saving = false

  /// Creates the rule.
  ///
  /// - Parameters:
  ///   - cardInSight: Whether the view says the card is in sight.
  ///   - sceneActive: Whether the scene is active.
  ///   - covered: Whether Settings or another sheet is over the home.
  ///   - picture: What the visit has in its picture's place; nil for nothing.
  ///   - saving: Whether the device saves energy.
  package init(
    cardInSight: Bool = false,
    sceneActive: Bool = false,
    covered: Bool = false,
    picture: Picture? = nil,
    saving: Bool = false
  ) {
    self.cardInSight = cardInSight
    self.sceneActive = sceneActive
    self.covered = covered
    self.picture = picture
    self.saving = saving
  }

  /// What the card's still does now.
  package var still: Still {
    guard let picture else {
      return .gone
    }
    guard picture == .live, cardInSight, sceneActive, !covered else {
      return .held
    }
    return .fresh(every: saving ? Self.savingBeat : Self.beat)
  }

  /// What a visit has in its picture's place for a still: nothing until the Mac lets it in, nor once it ended.
  ///
  /// - Parameter visit: The visit, if any.
  /// - Returns: A live picture, a paused one, or nil for none.
  package static func picture(of visit: VisitShown?) -> Picture? {
    guard let visit, visit.letIn, !visit.ended else {
      return nil
    }
    return picture(visit.chrome)
  }

  /// What a visit the Mac let in has in its picture's place.
  ///
  /// - Parameter chrome: The visit as its window draws it.
  /// - Returns: A live picture, a paused one, or nil for none.
  package static func picture(_ chrome: ViewerChromeState) -> Picture? {
    guard chrome.hasPicture, chrome.message == nil else {
      return nil
    }
    return chrome.dimmed ? .paused : .live
  }
}
