#if DEBUG
  import Foundation

  /// A debug build launched to show a Mac as an ask from outside the window would: `-glance recent` asks for the Mac
  /// opened last, and `-glance <choice id>` for the paired Mac with that id, so the ask's path can be run with nothing
  /// of the system's in the way. Read once from the launch's arguments alone, so nothing kept in the defaults can ask,
  /// and taken once, so a scene made again in the same launch asks for nothing.
  struct GlancePin: Equatable {
    /// What the launch asks for.
    let ask: GlanceAsk

    /// The launch's pin, until the window takes it.
    static var current = GlancePin(
      arguments: UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
    )

    /// The pin a launch's arguments ask for.
    ///
    /// - Parameter arguments: The launch's arguments, by name; nil when they ask for no Mac.
    init?(arguments: [String: Any]) {
      guard let asked = arguments["glance"] as? String else {
        return nil
      }
      ask = asked == "recent" ? .recent : .mac(choiceID: asked)
    }
  }
#endif
