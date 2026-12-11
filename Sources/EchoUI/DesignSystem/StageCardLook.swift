import SwiftUI

/// The picture's card as a front end's stage draws it itself, round what shows of the picture as a zoom moves it: the
/// card's face, edge and shadow as ``PictureCard`` has them, for a stage that draws without SwiftUI.
public enum StageCardLook {
  /// The card's face under the picture.
  public static let ground = Palette.card
  /// Its hairline edge, over the picture.
  public static let edge = Palette.cardStroke
  /// How wide its edge is.
  public static let edgeWidth = ControlLayout.hairline
  /// Its shadow on the page's ground.
  public static let shadow = Elevation.card.color
  /// How far its shadow spreads, as a layer's shadow radius.
  public static let shadowRadius = Elevation.card.radius
  /// How far its shadow falls below it.
  public static let shadowDrop = Elevation.card.y
}
