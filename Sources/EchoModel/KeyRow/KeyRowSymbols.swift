/// The system symbols the keys row's keys show, one for every key Apple draws one for, in one place for the row's
/// presenter and its previews.
public enum KeyRowSymbols {
  /// Escape.
  public static let escape = "escape"
  /// Tab, ⇥.
  public static let tab = "arrow.right.to.line"
  /// Space, ␣.
  public static let space = "space"
  /// Return, ↩.
  public static let returnKey = "return"
  /// ⌃.
  public static let control = "control"
  /// ⌥.
  public static let option = "option"
  /// ⌘.
  public static let command = "command"
  /// ⇧.
  public static let shift = "shift"
  /// ⌦.
  public static let forwardDelete = "delete.right"
  /// Home, to the top.
  public static let home = "arrow.up.to.line"
  /// End, to the bottom.
  public static let end = "arrow.down.to.line"
  /// ⌫.
  public static let delete = "delete.left"
  /// The left arrow.
  public static let left = "arrow.left"
  /// The right arrow.
  public static let right = "arrow.right"
  /// The up arrow.
  public static let up = "arrow.up"
  /// The down arrow.
  public static let down = "arrow.down"
  /// A solid square, cut to the bars that make ⇞ and ⇟ of an arrow.
  package static let solid = "square.fill"
  /// More, which swaps the middle's keys for the shortcut keys: four squares, as a grid of more keys.
  package static let more = "square.grid.2x2"
  /// The arrows' joystick, on its key and in the Large Content Viewer: a ring, a dot at its middle and an arrowhead
  /// toward each edge.
  package static let arrows = "dot.arrowtriangles.up.right.down.left.circle"
  /// Paste: a clipboard drawn in outline, as light as the row's other symbols.
  public static let paste = "clipboard"
  /// Touch, how fingers point: where they tap.
  public static let touchMode = "hand.point.up.left"
  /// Trackpad, how fingers point: moving a pointer.
  public static let trackpadMode = "rectangle.and.hand.point.up.left"
  /// The soft keyboard.
  public static let keyboard = "keyboard"
  /// The keys row along the picture's foot, shown or hidden: a strip at a screen's foot, apart from the keyboard's
  /// symbol beside it in a menu.
  public static let keysRow = "rectangle.bottomthird.inset.filled"
  /// Insert, the typing row's ↑ circle, where Messages sends.
  package static let insert = "arrow.up"
  /// Insert and Return, the typing row's ↩ circle.
  package static let insertAndReturn = "arrow.turn.down.left"
  /// Discard on a line kept apart over the typing field.
  package static let discard = "xmark"
  /// Discard at the start of the typing field.
  package static let clear = "xmark.circle.fill"
  /// The microphone, which hears the person talk.
  package static let microphone = "mic"
  /// The end of a talk that types the words.
  package static let done = "checkmark"
  /// The soft keyboard, put away.
  public static let hideKeyboard = "keyboard.chevron.compact.down"
  /// Switch Apps: an app's square with a way to each side, apart from Copy's two pages.
  public static let switchApps = "arrow.left.arrow.right.square"
  /// The card of the Mac's windows, on its key, its button and its menu item: one window over another.
  public static let windows = "rectangle.on.rectangle"
  /// Last Window: a window with the way back in it, framed as Switch Apps is.
  public static let lastWindow = "arrow.uturn.backward.square"
  /// Spotlight.
  public static let spotlight = "magnifyingglass.circle"
  /// Mission Control.
  public static let missionControl = "rectangle.3.group"
  /// The front app's windows.
  public static let appWindows = "macwindow.stack"
  /// Show Desktop.
  public static let showDesktop = "menubar.dock.rectangle"
  /// Apps.
  public static let apps = "square.grid.3x3"
  /// Notification Center.
  public static let notificationCenter = "bell.badge"
  /// The desktop on the left.
  public static let desktopLeft = "rectangle.lefthalf.inset.filled.arrow.left"
  /// The desktop on the right.
  public static let desktopRight = "rectangle.righthalf.inset.filled.arrow.right"
  /// Look Up.
  public static let lookUp = "character.book.closed"
  /// All Keys, which opens the list of every key and command: a list, unlike More's squares beside it, so no glyph
  /// shows twice on the row.
  public static let allKeys = "list.bullet"
  /// Add to Favorites, in a key's menu in the list of every key.
  package static let favorite = "star"
  /// Remove from Favorites.
  package static let unfavorite = "star.slash"
  /// Customize, which opens where the row's keys are arranged.
  public static let customize = "slider.horizontal.3"
  /// The command palette, Actions: a magnifying glass over lines of text, as it finds what Echo does by its name.
  public static let palette = "text.magnifyingglass"
  /// Add, after the favorites in the list of every key, which opens Customize Keys.
  package static let add = "plus"
  /// Close, on the panel of the Mac's commands and the list of every key.
  package static let close = "xmark"

  /// Each of the Mac's commands on the panel over the pad.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its symbol's name.
  public static func command(_ command: MacCommand) -> String {
    switch command {
    case .undo: "arrow.uturn.backward"
    case .redo: "arrow.uturn.forward"
    case .cut: "scissors"
    case .copy: "doc.on.doc"
    case .paste: paste
    case .selectAll: "character.textbox"
    case .find: "magnifyingglass"
    case .save: "square.and.arrow.down"
    case .newTab: "plus.square.on.square"
    case .closeWindow: "xmark.square"
    case .minimize: "minus.square"
    case .hideApp: "eye.slash"
    case .commandB: "command.square"
    case .quitApp: "power"
    case .switchApp: switchApps
    case .screenshot: "camera.viewfinder"
    case .screenshotToolbar: "rectangle.dashed.badge.record"
    }
  }
}
