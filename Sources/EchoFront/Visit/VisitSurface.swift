import EchoUI
import EchoViewer
import EchoWire

/// Where a visit's picture shows and what sits on it, as the visit asks of it: a seam, which each front end gives from
/// its window and tests record. One surface serves every visit in turn.
package struct VisitSurface: Sendable {
  /// A renderer for the picture's layer; nil when the device can't draw.
  package var renderer: @MainActor @Sendable () -> PictureRenderer?
  /// A visit begins: everything of the last is forgotten, and input goes through the one given.
  package var begin: @MainActor @Sendable (VisitInput) -> Void
  /// The visit ended: its input stops and its picture goes.
  package var end: @MainActor @Sendable () -> Void
  /// A new session knows no size yet: the next viewport goes whatever it is.
  package var newSession: @MainActor @Sendable () -> Void
  /// The display shown, which gives the picture its shape.
  package var display: @MainActor @Sendable (DisplayInfo) -> Void
  /// Fit, or one of the other Mac's pixels per pixel.
  package var scale: @MainActor @Sendable (ViewerScale) -> Void
  /// Whether something is over the picture, so nothing goes to the other Mac meanwhile.
  package var cover: @MainActor @Sendable (Bool) -> Void
  /// The modifiers the person holds now, as the picture's view reads them.
  package var held: @MainActor @Sendable () -> Modifiers
  /// Asks the other Mac for the picture again at the size shown now.
  package var askForPicture: @MainActor @Sendable () -> Void
  /// Draws what sits around and over the picture, and routes input by it.
  package var draw: @MainActor @Sendable (ViewerChromeState) -> Void
  /// A drag out of the picture ends now, as the visit is left.
  package var endDrag: @MainActor @Sendable () -> Void
  /// The other Mac offered what its drag carries: a drag of it begins here, which starts the fetch once a place takes
  /// the drop.
  package var dragOut: @MainActor @Sendable (DragOffered, _ start: @escaping @Sendable (DragDelivery) -> Void) -> Void
  /// The other Mac's pointer's shape, which it leaves out of the picture for a viewer that controls: for a front end
  /// that draws the pointer itself, as fingers on glass leave no pointer of the device's own, or gives its own pointer
  /// that shape, as a Mac does; nil for none.
  package var pointerShape: (@MainActor @Sendable (PointerShape) -> Void)?
  /// Where the other Mac's focus is, for a front end that keeps the caret in sight or zooms to type, or whose on-screen
  /// keyboard follows the other Mac's text fields; nil for none.
  package var focus: (@MainActor @Sendable (Focus) -> Void)?
  /// How the other Mac repeats a held key, which every front end's held keys repeat at: as each session starts there,
  /// and as it changes; macOS's own as a visit opens, until the other Mac says.
  package var keyRepeat: @MainActor @Sendable (KeyRepeatPace) -> Void
  /// A new generation of the picture started, for a front end that stands its layer over the part of the display each
  /// generation shows: the generation's pictures go only once this has returned, with the layer standing where they
  /// show, which may first take a still of the picture before it. It says whether it placed the generation: one of a
  /// display other than the one it shows it never places, and its pictures never go. Nil where the layer always shows
  /// the whole display, and every generation goes as it comes.
  package var started: (@MainActor @Sendable (StreamStarted) async -> Bool)?
  /// A session's pictures may come: they are numbered afresh, so the front end tells them from the session before's
  /// from here on. Told once for each session, as its gate stands and before any of its pictures may draw or any of
  /// its generations is placed; nil where nothing is kept of a picture.
  package var sessionPictures: (@MainActor @Sendable () -> Void)?

  /// Creates the surface from its parts.
  ///
  /// - Parameters:
  ///   - renderer: Makes a renderer for the picture's layer.
  ///   - begin: Begins a visit, with its input.
  ///   - end: Ends the visit.
  ///   - newSession: Forgets the size told, for a new session.
  ///   - display: Takes the display shown.
  ///   - scale: Takes Fit or 100%.
  ///   - cover: Takes whether something is over the picture.
  ///   - held: Reads the modifiers held.
  ///   - askForPicture: Asks for the picture again.
  ///   - draw: Draws the chrome.
  ///   - endDrag: Ends a drag out.
  ///   - dragOut: Begins a drag out.
  ///   - keyRepeat: Takes how the other Mac repeats a held key.
  ///   - pointerShape: Shows the other Mac's pointer's shape; nil for none.
  ///   - focus: Hears the other Mac's focus; nil for none.
  ///   - started: Stands the layer where a new generation shows; nil for a layer that shows it all.
  ///   - sessionPictures: Tells the session's pictures from the session before's; nil where nothing is kept.
  package init(
    renderer: @escaping @MainActor @Sendable () -> PictureRenderer?,
    begin: @escaping @MainActor @Sendable (VisitInput) -> Void,
    end: @escaping @MainActor @Sendable () -> Void,
    newSession: @escaping @MainActor @Sendable () -> Void,
    display: @escaping @MainActor @Sendable (DisplayInfo) -> Void,
    scale: @escaping @MainActor @Sendable (ViewerScale) -> Void,
    cover: @escaping @MainActor @Sendable (Bool) -> Void,
    held: @escaping @MainActor @Sendable () -> Modifiers,
    askForPicture: @escaping @MainActor @Sendable () -> Void,
    draw: @escaping @MainActor @Sendable (ViewerChromeState) -> Void,
    endDrag: @escaping @MainActor @Sendable () -> Void,
    dragOut: @escaping @MainActor @Sendable (DragOffered, _ start: @escaping @Sendable (DragDelivery) -> Void) -> Void,
    keyRepeat: @escaping @MainActor @Sendable (KeyRepeatPace) -> Void,
    pointerShape: (@MainActor @Sendable (PointerShape) -> Void)? = nil,
    focus: (@MainActor @Sendable (Focus) -> Void)? = nil,
    started: (@MainActor @Sendable (StreamStarted) async -> Bool)? = nil,
    sessionPictures: (@MainActor @Sendable () -> Void)? = nil
  ) {
    self.renderer = renderer
    self.begin = begin
    self.end = end
    self.newSession = newSession
    self.display = display
    self.scale = scale
    self.cover = cover
    self.held = held
    self.askForPicture = askForPicture
    self.draw = draw
    self.endDrag = endDrag
    self.dragOut = dragOut
    self.keyRepeat = keyRepeat
    self.pointerShape = pointerShape
    self.focus = focus
    self.started = started
    self.sessionPictures = sessionPictures
  }
}
