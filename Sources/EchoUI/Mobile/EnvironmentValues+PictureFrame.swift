import SwiftUI

extension EnvironmentValues {
  /// Where the picture stands in the view in the picture card's slot, which spans the card's whole room so that what
  /// fingers do in the room around the picture reaches it: the picture's frame there, risen clear of a keyboard. Nil
  /// outside a card, where the view is the picture.
  @Entry public var pictureFrame: CGRect?
}
