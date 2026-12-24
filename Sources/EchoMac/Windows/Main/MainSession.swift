import EchoFront
import EchoUI
import Foundation

/// What is the main window's own, not the app's: the row chosen, how the sidebar stands, and the window's size, full
/// screen and resizing.
struct MainSession: Equatable {
  /// The row the person chose; nil for the first Mac listed.
  var chosen: Chosen?
  /// Whether ↑ or ↓ came to the row chosen, rather than a click or a key of its own.
  var stepped = false
  /// How the sidebar stands.
  var sidebar: SidebarFit
  /// The window's content size.
  var size = MainLayout.firstSize
  /// The window's full screen.
  var fullScreen = FullScreenState()
  /// Bumped to play the control hint again while the picture has the screen (``HintMoment``).
  var hintPlays = 0
  /// Whether the window is being resized.
  var isResizing = false
  /// Where the window buttons end, as the window measured them.
  var windowButtons = MainLayout.windowButtons
  /// The row picked while the window asks whether to leave the Mac open for it.
  var switching: SwitchAsk?
  /// A Mac's name and icon while the person changes them here.
  var editing: MacEdit?
  /// The use picked for this Mac on the introduction's page for it, until the person leaves that page; nil until they
  /// pick one.
  var shares: Bool?
  /// Whether Echo reopened on the introduction's page of permissions, until the person leaves it.
  var isBack = false
  /// The permissions asked for on that page.
  var asked = PermissionsAsked()

  /// Whether something of Echo's is over the picture, when the keys are Echo's: the sidebar shown over the card, or a
  /// row picked waiting on the question before leaving the Mac open, whether or not the question shows.
  ///
  /// - Parameter onStage: Whether a visit's picture has the card.
  /// - Returns: Whether something is.
  func isOverPicture(onStage: Bool) -> Bool {
    sidebar.overlayShown(onStage: onStage) || switching != nil
  }

  /// Whether something is over the picture or the window is moving under it, on its way into full screen or out of it,
  /// when nothing goes to the other Mac.
  ///
  /// - Parameter onStage: Whether a visit's picture has the card.
  /// - Returns: Whether the picture is covered.
  func coversPicture(onStage: Bool) -> Bool {
    isOverPicture(onStage: onStage) || !fullScreen.hasLanded
  }

  /// Whether what the person does in a visit leaves full screen as well: Disconnect, while the stage takes the
  /// screen, back to the window as it was before the visit. A visit that ends by itself stays in full screen, with its
  /// message, where the person is looking.
  ///
  /// - Parameters:
  ///   - event: What the person did.
  ///   - onStage: Whether a visit's picture has the card.
  /// - Returns: Whether the window leaves full screen.
  func leavesFullScreen(on event: ViewerEvent, onStage: Bool) -> Bool {
    event == .leave && onStage && fullScreen.isFullScreen && fullScreen.hasLanded
  }
}
