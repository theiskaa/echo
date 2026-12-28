import SwiftUI

extension Colors {
  /// The window's own ground, which the sidebar stands on.
  static let groundRecessed = adaptive(light: PlatformColor(hex: 0xF2F2F4), dark: PlatformColor(hex: 0x18181A))
  /// The card.
  static let card = adaptive(light: .white, dark: PlatformColor(hex: 0x1F1F22))
  /// A page's ground: the card on the Mac, and on iOS the window's own ground, which a page stands on with no card.
  static let page = Platform.pick(mac: card, mobile: groundRecessed)
  #if os(iOS)
    /// The ground of a page of lists on iOS, the home, a Mac's page, Add a Device and Settings: the system's grouped
    /// background. A visit keeps ``page``.
    static let listGround = Color(uiColor: .systemGroupedBackground)
    /// A group of rows or a card on ``listGround``: the system's second grouped level.
    static let listCard = Color(uiColor: .secondarySystemGroupedBackground)
  #else
    /// The ground of a page of lists: on the Mac, a page's own.
    static let listGround = page
    /// A group of rows or a card on ``listGround``: on the Mac, the card.
    static let listCard = card
  #endif
  /// The ground of the list of Macs beside a visit on iOS: what the system's glass draws over ``page``, plain, so the
  /// picture under the list never tints the Macs' names.
  static let sidebar = adaptive(light: PlatformColor(hex: 0xE3E6ED), dark: PlatformColor(hex: 0x22262C))
  /// A card on a visit's page on iOS, such as the steps to do on the Mac, and on the home's list beside a page: white
  /// on a light grey and a lift above a dark one, where a list's card is the ground's own colour.
  static let visitCard = adaptive(light: .white, dark: .white.withAlphaComponent(0.1))
  /// The field a locked Mac's password is typed in: a soft grey on the Mac's white card and a faint lift on its dark
  /// one, and on iOS a card on the visit's page.
  static let unlockField = Platform.pick(
    mac: adaptive(light: PlatformColor(hex: 0xF5F5F7), dark: .white.withAlphaComponent(0.06)),
    mobile: visitCard
  )
  /// The arrow inside it while nothing is typed, which sends nothing yet.
  static let unlockArrowIdle = adaptive(light: .black.withAlphaComponent(0.06), dark: .white.withAlphaComponent(0.08))
  /// The field's edge.
  static let unlockFieldEdge = Platform.pick(mac: controlStroke, mobile: groupStroke)
  /// Under a pairing code in a message: a soft fill on the Mac's card, and on iOS the card's own face, a tile on the
  /// page's ground.
  static let codeBox = Platform.pick(mac: fillSoft, mobile: card)
  /// The card's edge.
  static let cardStroke = adaptive(
    light: .black.withAlphaComponent(0.08),
    dark: .white.withAlphaComponent(0.07),
    strong: .secondaryLabelColor
  )
  /// The card while another Mac's picture is on it, in either appearance.
  static let cardOnStage = Color(hex: 0x18191D)
  /// The card's edge while a picture is on it.
  static let cardStrokeOnStage = adaptive(
    light: .white.withAlphaComponent(0.07),
    dark: .white.withAlphaComponent(0.07),
    strong: .white.withAlphaComponent(0.55)
  )
  /// The header's words on the dark card, as words on the picture.
  static let inkOnStage = overlayText
  /// The header's state on the dark card.
  static let inkSecondaryOnStage = inkOnStage.opacity(0.55)
  /// A sidebar row's selection.
  static let selection = adaptive(light: .white, dark: .white.withAlphaComponent(0.12))
  /// The selection's fine rim.
  static let selectionStroke = adaptive(light: .black.withAlphaComponent(0.06), dark: .white.withAlphaComponent(0.06))
  /// The selection's shadow, in light only.
  static let selectionShadow = adaptive(light: .black.withAlphaComponent(0.1), dark: .clear)
  /// A sidebar row under the pointer.
  static let rowHover = adaptive(
    light: .black.withAlphaComponent(0.035),
    dark: .white.withAlphaComponent(0.035),
    strong: PlatformColor(fillPressed)
  )
  /// A sidebar row or a round button while pressed.
  static let controlPressed = adaptive(light: .black.withAlphaComponent(0.11), dark: .white.withAlphaComponent(0.16))
  /// A round glyph button under the pointer.
  static let glyphHover = adaptive(light: .black.withAlphaComponent(0.05), dark: .white.withAlphaComponent(0.08))
  /// A round button while pressed, on the dark card.
  static let controlPressedOnStage = Color.white.opacity(0.16)
  /// A round glyph button under the pointer, on the dark card.
  static let glyphHoverOnStage = Color.white.opacity(0.1)
  /// The sidebar toggle's ring.
  static let toggleStroke = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.12))
  /// The sidebar toggle's ring on the dark card.
  static let toggleStrokeOnStage = Color.white.opacity(0.16)
  /// A glyph's ink: the toggle's and the gear's.
  static let glyph = adaptive(light: PlatformColor(hex: 0x5A5A5F), dark: PlatformColor(hex: 0xAEAEB2))
  /// The toggle's ink on the dark card.
  static let glyphOnStage = Color.white.opacity(0.82)
  /// The shadow of the sidebar shown over the card.
  static let raisedShadow = adaptive(light: .black.withAlphaComponent(0.16), dark: .black.withAlphaComponent(0.5))
  /// The shadow under a picture that is a card on the page's ground, in either appearance.
  static let cardShadow = Color.black.opacity(0.13)
  /// Over the card's stage while the switch prompt asks.
  static let scrim = Color.black.opacity(0.3)
  /// A device drawn large on a Mac's page.
  static let device = Color(hex: 0x8E8E93)
  /// The dashed ring round "Pair…"'s glyph.
  static let pairRing = Color(platform: .tertiaryLabelColor)
}
