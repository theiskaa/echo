import CoreGraphics
import EchoModel

@testable import EchoFront

/// A steady line typed into a phone's view of the picture, as the stage keeps the caret in sight: 8-point characters,
/// each told as the Mac tells its caret, ten a second, a little apart up and down and in height, each looked at
/// against where the view is going (``CaretMove``) and followed on the spring (``FollowSpring``) stepped at 120 Hz.
struct TypedLine {
  /// The view's moves for each hundred characters typed, from the first that moved it.
  var moves: Double = .zero
  /// How often the view turned back the way it came.
  var reversals = 0
  /// How many refreshes showed the caret out of sight.
  var hidden = 0

  /// Types the line.
  ///
  /// - Parameter look: The sizes over the picture, which say where the caret may go.
  /// - Returns: What the view did.
  static func type(look: PictureLook) -> TypedLine {
    let picture = CGSize(width: 4_000, height: 1_000)
    let room = CGSize(width: 402, height: 300)
    let frame: CGFloat = 1.0 / 120
    let characters = 400
    var typed = TypedLine()
    var spring: FollowSpring?
    var resting = CGPoint.zero
    var last: CGRect?
    var first: Int?
    var moves = 0
    var heading: CGFloat = .zero
    for character in 0..<characters {
      let nudge: CGFloat = character.isMultiple(of: 2) ? .zero : 0.5
      let caret = CGRect(x: 100 + 8 * CGFloat(character), y: 500 + nudge, width: 2, height: 16 + nudge)
      let going = spring?.target ?? resting
      let shown = CGRect(origin: going, size: room)
      if let moved = CaretMove.shown(keeping: caret, after: last, in: shown, picture: picture, look: look) {
        first = first ?? character
        moves += 1
        if var following = spring {
          following.aim(at: moved)
          spring = following
        } else {
          spring = FollowSpring(from: resting, to: moved, response: 0.3)
        }
      }
      last = caret
      for _ in 0..<12 {
        guard var following = spring else {
          continue
        }
        let rests = following.step(by: frame)
        let way = following.velocity.x
        if way != .zero, heading != .zero, (way > 0) != (heading > 0) {
          typed.reversals += 1
        }
        heading = way == .zero ? heading : way
        if caret.maxX > following.position.x + room.width || caret.minX < following.position.x {
          typed.hidden += 1
        }
        resting = following.position
        spring = rests ? nil : following
      }
    }
    typed.moves = Double(moves) * 100 / Double(characters - (first ?? .zero))
    return typed
  }
}
