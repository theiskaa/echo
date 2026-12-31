import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// What the card of the Mac's windows needs of the Mac while it is open: the pictures of the windows in sight and their
/// apps' icons, each asked for once the one before came, so little else waits behind them. No icon is asked for while
/// the windows fly to their tiles, as each that comes draws the whole window again. Nothing is asked for while the card
/// is closed.
final class WindowsController {
  /// The visit whose Mac's windows they are.
  weak var visit: Visit?
  /// The pictures as they come, which the tiles alone read.
  let pictures = WindowPictures()
  private let input: StageInput
  private var asks = WindowPictureAsks()
  // The icon last asked for, so none is asked for twice while it is on its way.
  private var icon: AppIconWanted?

  /// Creates it, with no windows.
  ///
  /// - Parameters:
  ///   - pane: The stage's pane, whose input's row the card is open on.
  ///   - zooms: Whether the picture zooms to a window as it is tapped, as the person has it.
  init(pane: StagePane, zooms: @escaping () -> Bool) {
    input = pane.input
    pictures.landed = { [weak self] in self?.askNext() }
    pictures.stands = { [weak self, weak pane] id in
      self?.visit?.named.windows.first { $0.id == id }
        .flatMap { pane?.onGlass(window: $0.place.shares, on: $0.display) }
    }
    pictures.willStand = { [weak self, weak pane] id in
      guard let pane, zooms(), let window = self?.visit?.named.windows.first(where: { $0.id == id }) else {
        return self?.pictures.stands(id)
      }
      return pane.willBeOnGlass(window: window.place.shares, on: window.display)
    }
  }

  /// The Mac named its windows, or what it named is forgotten.
  ///
  /// - Parameter named: What it named, as it stands.
  func named(_ named: NamedThings) {
    let windows = named.windows.map(\.id)
    asks.named(windows, ask: named.answered)
    // Until the Mac answers it may name none, and the last pictures stand until the new ones come.
    if named.isAnswered {
      pictures.keep(Set(windows))
    }
    askNext()
  }

  /// A window came into sight on the card, or went.
  ///
  /// - Parameter event: Which.
  func takes(_ event: WindowCardEvent) {
    switch event {
    case .sees(let window, let size, let tile): asks.sees(window, size, tile: tile)
    case .loses(let window, let tile): asks.loses(window, tile: tile)
    case .toggle, .close, .look, .zooms, .open, .display: return
    }
    askNext()
  }

  /// The Mac answered with a window's picture.
  ///
  /// - Parameters:
  ///   - picture: The picture; nil where the window has none, whose last one stays.
  ///   - window: The window's id.
  ///   - ask: The ask it was asked under.
  func came(_ picture: CGImage?, of window: UInt32, ask: UInt32) {
    if let picture, asks.windows.contains(window) {
      pictures.show(picture, of: window)
    }
    asks.came(window, ask: ask)
    askNext()
  }

  // While the Mac names its windows anew nothing is asked: it answers for the newest it named alone.
  private func askNext() {
    guard input.row.windows, let visit, visit.named.isAnswered else {
      return
    }
    if let wanted = asks.next() {
      visit.wantPicture(wanted)
    }
    guard pictures.areStanding else {
      return
    }
    let next = asks.seen.lazy.compactMap { visit.named.iconWanted(ofWindow: $0) }
      .first
    if let next, next != icon {
      icon = next
      visit.wantIcon(next)
    }
  }
}
