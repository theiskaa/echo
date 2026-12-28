/// How files sent from a picker go, by where the visit stands and where the person chose sent files go. Saved files
/// never touch the Mac's pointer, so they go as the visit stands, watching or controlling, and only ever saved: a Mac
/// that keeps none ends them unsent (``EchoLink/FileEnd/notKept``) rather than placing them. Placed files land under
/// the pointer, which only a person in control moves, so while watching Echo takes control for them first, where the
/// person sees it. Nothing goes where control couldn't be taken by hand. Pure.
package enum SendRule: Equatable, Sendable {
  /// Saved in the Mac's Downloads, in Echo, and placed nowhere; control stays as it is.
  case save
  /// Placed where the person works, as they control the Mac.
  case place
  /// Control is taken first, then they are placed.
  case takeThenPlace
  /// Nothing goes, as the visit stands.
  case refused

  /// How files picked now go.
  ///
  /// - Parameters:
  ///   - standing: Where the visit stands.
  ///   - sent: Where the person chose sent files go.
  /// - Returns: How they go.
  package static func route(_ standing: PaletteStanding, sent: SentFiles) -> SendRule {
    guard !refuses(standing) else {
      return .refused
    }
    if sent.keeps {
      return .save
    }
    return standing == .controlling ? .place : .takeThenPlace
  }

  /// Whether nothing is sent where the visit stands: before the Mac let this device in or sent its picture, while the
  /// link is tried again, and while it is locked, lets this device only watch or lacks Accessibility.
  ///
  /// - Parameter standing: Where the visit stands.
  /// - Returns: Whether nothing goes.
  package static func refuses(_ standing: PaletteStanding) -> Bool {
    switch standing {
    case .watching, .controlling: false
    case .opening, .noPicture, .reconnecting, .locked, .watchOnly, .needsAccessibility: true
    }
  }
}
