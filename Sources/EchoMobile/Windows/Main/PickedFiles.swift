import EchoFront
import EchoLink
import EchoUI
import EchoWire
import Observation

/// The system's picker a row of the palette opened over the visit, and where what is picked goes, as ``SendRule``
/// says: saved to the visit it was opened over, or placed where the Mac's pointer last was, or the display's middle,
/// under the control it was opened under or that Echo takes for them as they are picked. A picker holds the picture's
/// input until it goes, watching or controlling.
@Observable
final class PickedFiles {
  // The picker while it is up, with the visit, the control and the display it was opened under.
  private var request: PickRequest?
  @ObservationIgnored private let stage: StageController
  @ObservationIgnored private let gone: () -> Void

  // Where the display's middle is, as a share of it either way.
  private static let middleShare = 0.5

  /// Creates it, with no picker up.
  ///
  /// - Parameters:
  ///   - stage: The stage whose visit takes the files.
  ///   - gone: Called as the picker went, before anything it gave goes, so its hold on the picture's input goes first.
  init(stage: StageController, gone: @escaping () -> Void) {
    self.stage = stage
    self.gone = gone
  }

  /// The picker, while it is up.
  var picker: FilePicker? {
    request?.picker
  }

  /// Opens a picker over the visit, bound to it, its control and the display it shows as they stand now, none while
  /// another display comes on, when what is picked can only be saved.
  ///
  /// - Parameter picker: The picker.
  func open(_ picker: FilePicker) {
    guard let shown = stage.visit.shown else {
      return
    }
    request = PickRequest(picker, over: shown, at: stage.visit.place)
  }

  /// What the picker gave, as ``SendRule`` routes it now, only to the visit it was opened over: saved in the Mac's
  /// Downloads, in Echo, watching or controlling, while that visit holds; or placed where the Mac's pointer last was,
  /// or the display's middle where it was never placed, as files let go there would, on the display it was opened
  /// over, under the control it was opened under, or, picked while watching, once Echo took control for them, which
  /// the note says, unless the person switched meanwhile. Where they can't be placed so, as the Mac locked, the
  /// person chose Watch or the link is being tried again, nothing goes and the card says why; no take waits for later.
  /// Each holds both now and once the files are handed over. Cancelled, nothing changes.
  ///
  /// - Parameter dropped: The files picked; nil for none.
  func picked(_ dropped: Dropped?) {
    let visit = stage.visit
    guard let request = close(), let dropped, request.sameVisit(visit.shown), let files = visit.files,
      let route = visit.sendRoute
    else {
      return
    }
    let holds: @MainActor @Sendable () -> Bool = { [weak visit] in request.holds(over: visit?.shown) }
    switch route {
    case .save:
      files.send(dropped, holds: { [weak visit] in request.sameVisit(visit?.shown) })
    case .place where holds():
      place(dropped, at: request.place, on: files, holds: holds)
    case .takeThenPlace where request.mayTake(over: visit.shown) && request.place != nil:
      guard visit.place == request.place, visit.takeForFiles() != nil else {
        files.refuse(visit.place == request.place ? .notControlled : .displayChanged, dropped)
        return
      }
      place(dropped, at: request.place, on: files, holds: holds)
    case .refused where visit.paletteStanding == .reconnecting:
      files.refuse(.dropped, dropped)
    case .place, .takeThenPlace, .refused:
      files.refuse(.notControlled)
    }
  }

  /// The picker failed: the card says the files couldn't be read, and control stays as it is.
  func failed() {
    guard let request = close(), request.sameVisit(stage.visit.shown) else {
      return
    }
    stage.visit.files?.refuse(.failed(.couldntRead), name: MobileWords.pickedFiles, count: 1)
  }

  private func close() -> PickRequest? {
    let request = request
    self.request = nil
    gone()
    return request
  }

  // Places files picked where the Mac's pointer last was, or the display's middle, on the display aimed at as the
  // picker opened, while `holds` says so; aimed at none, the card says the display changed.
  private func place(
    _ dropped: Dropped,
    at aimed: DisplayPlace?,
    on files: VisitFiles,
    holds: @escaping @MainActor @Sendable () -> Bool
  ) {
    guard let aimed else {
      files.refuse(.displayChanged, dropped)
      return
    }
    let middle = Pointer.position(Self.middleShare)
    let place = stage.pane.input.pointerPlace ?? PointerPlace(x: middle, y: middle)
    files.drop(x: place.x, y: place.y, at: aimed, holds: holds, sent: true) { dropped }
  }
}
