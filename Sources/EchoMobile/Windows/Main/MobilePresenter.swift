import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The iPad's window, from the look and the person's choice. A Mac's row and page are drawn as on the Mac
/// (``MacRowPresenter``, ``MacPagePresenter``), without the pencil: the iPad doesn't name Macs.
enum MobilePresenter {
  private static let download = URL(string: "https://echotail.net")

  /// The window.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed, as found.
  ///   - facts: What the Macs' pages say beyond their rows.
  ///   - looks: The names shown.
  ///   - chosen: The row the person chose, if any.
  ///   - looking: Whether a look is under way.
  ///   - hasKey: Whether this iPad's key was read; without it nothing can be found or opened.
  /// - Returns: What the window draws.
  static func state(
    macs: [ListedMac],
    facts: PageFacts,
    looks: MacLooks,
    chosen: Chosen?,
    looking: Bool,
    hasKey: Bool
  ) -> MobileMainState {
    let rows = macs.map { MacRowPresenter.row($0, look: looks.look(of: $0), opening: nil, visiting: nil) }
    // With no Mac to choose, the page for adding one shows, chosen in the sidebar.
    let selected = Chosen.row(chosen, in: macs) ?? .add
    let stage: MobileStageState
    if !hasKey {
      stage = .message(ViewerMessage(title: MobileWords.cantStart, body: MobileWords.keyUnreadable))
    } else if case .mac(let id) = selected, let mac = macs.first(where: { $0.id == id }),
      let row = rows.first(where: { $0.id == id })
    {
      stage = .mac(MacPagePresenter.page(mac, row: row, facts: facts, opening: nil, visiting: nil, edit: nil))
    } else {
      let unpaired = rows.filter { row in macs.contains { $0.id == row.id && $0.pairedKey == nil } }
      stage = .add(addPage(unpaired, looking: looking))
    }
    return MobileMainState(
      macsHeading: MobileWords.yourMacs,
      macs: rows,
      selected: selected,
      isLooking: looking && macs.isEmpty,
      lookingTitle: MobileWords.looking,
      add: MobileWords.addMac,
      stage: stage
    )
  }

  // Where to get Echo for the Mac, the Macs found that this iPad isn't paired with, and Look Again once a look ends.
  private static func addPage(_ found: [PanelMac], looking: Bool) -> AddMacPageState {
    AddMacPageState(
      title: MobileWords.addMacTitle,
      getEcho: MobileWords.getEcho,
      share: MobileWords.share,
      link: download,
      nearby: MobileWords.pairNearby,
      macs: found,
      pair: MobileWords.pair,
      isLooking: looking && found.isEmpty,
      lookingTitle: MobileWords.looking,
      lookAgain: looking ? nil : MobileWords.lookAgain
    )
  }
}
