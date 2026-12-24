import SwiftUI

/// The menu bar panel's sizes.
public enum PanelLayout {
  /// Its width.
  public static let width: CGFloat = 300
  /// Its gap below the menu bar.
  public static let below: CGFloat = 6
  // Two lines, as in a macOS menu: every text and icon starts on one, the row padding in; a lit row's edges and the
  // dividers sit on the other, at the inset, so the highlight lines up with them. The highlight's corners are the
  // panel's less the inset, so the two curves run parallel.
  static let inset: CGFloat = 6
  static let rowPadding = ControlLayout.macRowInset
  static let row = ControlLayout.macRow
  static let menuRow: CGFloat = 28
  static let icon = ControlLayout.macRowIcon
  static let sectionGap: CGFloat = 6
  static let headerPadding: CGFloat = 8
  /// How far a row coming in travels.
  static let rowEntrance: CGFloat = -4
  static let rowGap = ControlLayout.macRowGap
  static let shortcutTracking: CGFloat = 0.5
  /// Around the empty list's block: room above its tile, a little less below its button.
  static let emptyPadding = EdgeInsets(top: 14, leading: 16, bottom: 12, trailing: 16)
  /// Around a callout, inside the panel's inset: its edges stand on a lit row's, as in the sidebar.
  static let calloutMargin = EdgeInsets(top: 2, leading: 0, bottom: 6, trailing: 0)
  /// The callout's warning symbol, drawn 16 pt wide.
  static let calloutSymbol: CGFloat = 13
  /// The mark's height in the menu bar.
  public static let glyph: CGFloat = 13
  /// The In use capsule's height.
  public static let glyphCapsule: CGFloat = 18
  /// The mark's height in the In use capsule.
  public static let glyphCapsuleMark: CGFloat = 11
  /// The room either side of the mark in the In use capsule.
  public static let glyphCapsulePadding: CGFloat = 6
}
