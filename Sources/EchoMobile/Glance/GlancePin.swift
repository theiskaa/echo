#if DEBUG
  import Foundation

  /// A debug build launched to show a Mac as an ask from outside the window would: `-glance recent` asks for the Mac
  /// opened last, and `-glance <choice id>` for the paired Mac with that id, so the ask's path can be run with nothing
  /// of the system's in the way. Read once from the launch's arguments alone, so nothing kept in the defaults can ask.
  struct GlancePin {
    /// What the launch asks for.
    let ask: GlanceAsk

    /// The launch's pin, if it asked for one.
    static let current: GlancePin? = {
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      let asked = arguments["glance"] as? String
      return asked.map { GlancePin(ask: $0 == "recent" ? .recent : .mac(choiceID: $0)) }
    }()
  }
#endif
