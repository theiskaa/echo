import CoreGraphics
import Foundation

/// Everything the main window draws: the sidebar, the card's header and stage, and what shows over them.
public struct MainState: Equatable, Sendable {
  /// The sidebar.
  public var sidebar: SidebarState
  /// The card's header.
  public var header: HeaderState
  /// What the card's stage shows.
  public var stage: StageState
  /// Whether a visit's picture has the stage: the card is dark and the sidebar stays away until the visit ends.
  public var isOnStage: Bool
  /// How the window is laid out: as a window, or in full screen with or without the stage taking the screen.
  public var layout: WindowLayout
  /// Whether the window is being resized, while which the pointer's highlights wait.
  public var isResizing: Bool
  /// Where the window buttons end, which the toggle and the header's words keep clear of
  /// (``MainLayout/windowButtons``).
  public var windowButtons: CGPoint
  /// The height a title bar that stays in full screen covers, which the stage starts under; 0 for one that only comes
  /// with the menu bar, and in a window.
  public var band: CGFloat
  /// How much of the window's chrome shows, the card's inset and edge, the header and the stage's inset: all of it, but
  /// on the way out of full screen as much as the window has come of its way.
  public var chromeShare: CGFloat
  /// The picture's room, which never has the sidebar in it
  /// (``MainLayout/pictureRoom(window:isFullScreen:band:chromeShare:)``).
  public var pictureRoom: CGSize
  /// The question asked before leaving the Mac shown for another, or for the pair page, if any.
  public var prompt: SwitchPromptState?
  /// The control hint while a visit's first picture arrives, if any.
  public var hint: ControlHintState?
  /// The page of the introduction over the whole window; nil once the person is in Echo itself.
  public var introduction: MacIntroductionState?
  /// The status colour.
  public var statusColor: StatusColor

  /// Creates the state.
  public init(
    sidebar: SidebarState,
    header: HeaderState,
    stage: StageState,
    isOnStage: Bool,
    layout: WindowLayout,
    isResizing: Bool,
    windowButtons: CGPoint,
    band: CGFloat,
    chromeShare: CGFloat,
    pictureRoom: CGSize,
    prompt: SwitchPromptState?,
    hint: ControlHintState?,
    introduction: MacIntroductionState? = nil,
    statusColor: StatusColor = .system
  ) {
    self.sidebar = sidebar
    self.header = header
    self.stage = stage
    self.isOnStage = isOnStage
    self.layout = layout
    self.isResizing = isResizing
    self.windowButtons = windowButtons
    self.band = band
    self.chromeShare = chromeShare
    self.pictureRoom = pictureRoom
    self.prompt = prompt
    self.hint = hint
    self.introduction = introduction
    self.statusColor = statusColor
  }
}
