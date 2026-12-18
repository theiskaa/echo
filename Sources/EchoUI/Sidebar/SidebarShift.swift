/// How the sidebar's mode moves from one to the next, for ``SidebarSplit``: the mode drawn now, the mode it last came
/// to rest in, whether its content shows, and which change is the newest, so what an earlier change left to finish
/// does nothing once a newer one came. A change slides; where nothing may slide, under Reduce Motion or in full
/// screen, it fades: hiding fades the content out before the card takes its room at once, showing makes room at once
/// and fades the content in. Pure: the view runs each step on its own animation.
struct SidebarShift: Equatable {
  /// How a change moves.
  enum Way: Equatable {
    /// The sidebar's edge slides to the mode (``slide(_:)``), then the mode is rested in (``rest(_:)``).
    case slide
    /// The content fades out (``fadeOut()``), then the mode is drawn and rested in at once (``settle(_:)``).
    case fadeOut
    /// The mode is drawn and rested in at once (``settle(_:)``), then the content fades in (``fadeIn()``).
    case fadeIn
  }

  /// A change under way: the mode it goes to, how, and which change it is.
  struct Change: Equatable {
    /// The mode it goes to.
    let mode: SidebarMode
    /// How it moves.
    let way: Way
    // Which change it is, counted from the first.
    fileprivate let generation: Int
  }

  /// The mode drawn now.
  private(set) var drawn: SidebarMode
  /// The mode the sidebar last came to rest in.
  private(set) var rested: SidebarMode
  /// Whether its content shows, which only a fade hides.
  private(set) var showsContent: Bool
  // How many changes began.
  private var generation = 0

  /// The sidebar at rest in `mode`.
  ///
  /// - Parameter mode: The mode.
  init(_ mode: SidebarMode) {
    drawn = mode
    rested = mode
    showsContent = mode != .hidden
  }

  /// A change to `mode` begins, calling off what an earlier one left to finish. One that slides shows the content at
  /// once.
  ///
  /// - Parameters:
  ///   - mode: The mode it goes to.
  ///   - slides: Whether it may slide: not under Reduce Motion, or in full screen, where a visit starting or ending
  ///     moves between two layouts that don't slide into each other.
  /// - Returns: The change, which its steps are given.
  mutating func begin(_ mode: SidebarMode, slides: Bool) -> Change {
    generation += 1
    let way: Way = slides ? .slide : mode == .hidden ? .fadeOut : .fadeIn
    if way == .slide {
      showsContent = true
    }
    return Change(mode: mode, way: way, generation: generation)
  }

  /// A slide's move: the mode is drawn.
  ///
  /// - Parameter change: The change.
  mutating func slide(_ change: Change) {
    drawn = change.mode
  }

  /// A slide came to rest: the mode is rested in, unless a newer change came meanwhile.
  ///
  /// - Parameter change: The change.
  mutating func rest(_ change: Change) {
    guard change.generation == generation else {
      return
    }
    rested = change.mode
  }

  /// The content fades out.
  mutating func fadeOut() {
    showsContent = false
  }

  /// The content fades in.
  mutating func fadeIn() {
    showsContent = true
  }

  /// The mode is drawn and rested in at once: before a fade in, and once a fade out is over unless a newer change came
  /// meanwhile.
  ///
  /// - Parameter change: The change.
  mutating func settle(_ change: Change) {
    guard change.way == .fadeIn || change.generation == generation else {
      return
    }
    drawn = change.mode
    rested = change.mode
  }
}
