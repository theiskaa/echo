/// How files sent from a picker go, by where the visit stands, where the person chose sent files go, and whether the
/// Mac keeps files sent so. Saved files never touch the Mac's pointer, so they go as the visit stands, watching or
/// controlling; placed files land under the pointer, which only a person in control moves, so while watching Echo takes
/// control for them first, where the person sees it. Nothing goes where control couldn't be taken by hand. Pure.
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
  ///   - keeps: Whether the Mac keeps files sent so; nil while not known.
  /// - Returns: How they go.
  package static func route(_ standing: PaletteStanding, sent: SentFiles, keeps: Bool?) -> SendRule {
    guard !refuses(standing) else {
      return .refused
    }
    if sent.keeps, keeps == true {
      return .save
    }
    return standing == .controlling ? .place : .takeThenPlace
  }

  /// Whether nothing is sent where the visit stands: before the Mac let this device in, while the link is tried again,
  /// and while it is locked, lets this device only watch or lacks Accessibility.
  ///
  /// - Parameter standing: Where the visit stands.
  /// - Returns: Whether nothing goes.
  package static func refuses(_ standing: PaletteStanding) -> Bool {
    switch standing {
    case .watching, .controlling: false
    case .opening, .reconnecting, .locked, .watchOnly, .needsAccessibility: true
    }
  }
}
