import EchoUI

/// When the home's card of the Mac open here wants a small still of the visit's picture. One is made at once, and
/// again at each beat, while the card is in sight in an active scene with no sheet over the home and the visit shows
/// a live picture; three times slower while the device saves. With the card out of sight, under a sheet, in a scene
/// that isn't active, or while the visit reconnects, none is made and the last one stays, so nothing is timed then.
/// The last one stays only while the scene did: what its hiding emptied is not made again of a paused picture, so a
/// card that reconnects as the app comes back shows the Mac's icon until the picture is live. With no visit let in,
/// before its first picture, and while a message stands in the picture's place there is none: the Mac's icon stands
/// there, never an old picture. Pure.
nonisolated struct HomeLive: Equatable {
  /// What a visit has in its picture's place.
  enum Picture: Equatable {
    /// A picture the Mac goes on drawing.
    case live
    /// Its last picture, while the visit reconnects.
    case paused
  }

  /// What the card's still does.
  enum Still: Equatable {
    /// One is made now, and again each time this long has passed if a new picture was drawn since.
    case fresh(every: Duration)
    /// None is made, and the last one stays.
    case held
    /// There is none.
    case gone
  }

  /// How long passes between two stills. Scaling a 5K picture to a phone's tile took 2.3 ms at the median and 3.0 ms
  /// at the 95th percentile over 60 runs on an M5 Pro Mac, off the main actor, and handing the picture over held the
  /// render queue's lock for 42 ns at the median. What it costs an iPad or an iPhone, and a visit's frames there, is
  /// unmeasured.
  static let beat = Duration.seconds(1)
  /// How long passes between two while the device saves energy: a third of the stills, unmeasured on a device.
  static let savingBeat = beat * 3

  /// Whether the view says the card is in sight.
  var cardInSight = false
  /// Whether the scene is active.
  var sceneActive = false
  /// Whether Settings or another sheet is over the home.
  var covered = false
  /// What the visit has in its picture's place; nil with no visit let in, before its first picture, and while a
  /// message stands there.
  var picture: Picture?
  /// Whether the device saves energy.
  var saving = false

  /// What the card's still does now.
  var still: Still {
    guard let picture else {
      return .gone
    }
    guard picture == .live, cardInSight, sceneActive, !covered else {
      return .held
    }
    return .fresh(every: saving ? Self.savingBeat : Self.beat)
  }

  /// What a visit the Mac let in has in its picture's place.
  ///
  /// - Parameter chrome: The visit as its window draws it.
  /// - Returns: A live picture, a paused one, or nil for none.
  static func picture(_ chrome: ViewerChromeState) -> Picture? {
    guard chrome.hasPicture, chrome.message == nil else {
      return nil
    }
    return chrome.dimmed ? .paused : .live
  }
}
