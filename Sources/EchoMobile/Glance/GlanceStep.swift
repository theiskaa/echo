#if DEBUG
  import EchoUI

  /// What the window does for a ``GlanceAsk``, as ``GlanceRule`` says.
  nonisolated enum GlanceStep: Equatable, Sendable {
    /// Nothing yet: the ask is kept, and settled again once the scene is active and the paired Macs are read.
    case wait
    /// Nothing, ever: the ask waited too long to still be the person's, and is kept no longer.
    case drop
    /// The visit under way comes in front; nothing is dialed.
    case show
    /// The home comes in front, under the sheet for adding a Mac.
    case add
    /// The home comes in front; nothing is opened.
    case home
    /// The Mac's page comes in front, the visit under way going on behind it; nothing is ended and nothing dialed.
    case page(choiceID: String)
    /// The Mac is opened, as its row's Open opens it, at `scale` once its picture draws where one is given.
    case open(choiceID: String, scale: ViewerScale?)
  }
#endif
