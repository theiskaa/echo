import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Observation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoMac

/// The sheet that pairs an iPhone or iPad with everything around it stood in for: this Mac's sharing, the sheet's
/// window, the clock, and a picture this Mac shares that leaves a window out only when the test says so.
@MainActor
final class PairCodeBench {
  /// This Mac's sharing, as the test sets it.
  @Observable
  final class Sharing {
    var isOn = true
    var asking: PairingRequest?
    var isAway = false
    var isFull = false
    var isClosed = false
  }

  /// The window number the sheet comes up with.
  static let sheet = 7

  let sharing = Sharing()
  let hidden: HiddenWindows
  /// The controller's waits.
  let pauses = HeldPauses()
  /// The longest wait for a window to be left out.
  let limits = HeldPauses()
  /// The number of the window of the sheet up now, if one is.
  var attached: Int?
  /// The choices the device waiting for Allow got, as they were made.
  private(set) var chosen: [ApprovalEvent] = []
  /// How many invites were asked for, and how many times they were all ended.
  private(set) var invites = 0
  private(set) var endings = 0
  /// What the sheet said aloud.
  private(set) var announced: [String] = []
  private(set) var concealed = 0
  /// How many times Settings was drawn again whole, and how many times only the countdown was.
  private(set) var changes = 0
  private(set) var countdowns = 0
  /// The route the next invite carries, if any.
  var route: TailnetRoute?
  /// Whether the next invite can be made.
  var hasInvite = true
  /// Whether each invite waits until ``releaseInvite()``, as one this Mac's sharing is slow to make.
  var holdsInvites = false
  /// What happens while the code of the next invite is being made, if anything.
  var whileMakingCode: (() -> Void)?
  /// What happens in the turn that hands the next invite over, if anything. What the controller follows is told to it a
  /// turn after it changes: changed here, that turn is queued before the code's making begins, so it comes first
  /// however busy the main actor is.
  var asInviteComes: (() -> Void)?
  private var heldInvite: CheckedContinuation<Void, Never>?
  private let inviteAsked: AsyncStream<Void>
  private let tellInviteAsked: AsyncStream<Void>.Continuation
  private let cancels = Mutex(0)
  private var ended: (@MainActor () -> Void)?
  private let drawn: AsyncStream<PairCodeSession?>
  private let draw: AsyncStream<PairCodeSession?>.Continuation
  private let counted: AsyncStream<Void>
  private let count: AsyncStream<Void>.Continuation
  private let waitedOn: AsyncStream<Void>
  private var picture: UInt64?
  private let echo: EchoController
  private let choices = PreferenceStore.inMemory()
  private(set) lazy var controller: PairCodeController = PairCodeController(
    sharing: PairCodeSharing(
      isOn: { [sharing] in sharing.isOn },
      asking: { [sharing] in sharing.asking },
      isAway: { [sharing] in sharing.isAway },
      newInvite: { [weak self] in await self?.newInvite() },
      endInvites: { [weak self] in self?.endings += 1 },
      isFull: { [sharing] in sharing.isFull },
      isClosed: { [sharing] in sharing.isClosed },
      letHear: { [weak self] in self?.chosen.append(.letHear($0)) },
      letUnlock: { [weak self] in self?.chosen.append(.letUnlock($0)) }
    ),
    hidden: hidden,
    sheet: PairCodeSheet(
      attached: { [weak self] in self?.attached },
      conceal: { [weak self] in self?.concealed += 1 },
      pressOrigin: { .elsewhere },
      announce: { [weak self] in self?.announced.append($0) },
      whenEnded: { [weak self] ended in
        self?.ended = ended
        return { self?.ended = nil }
      }
    ),
    press: AllowPress(echo: echo),
    pause: { [pauses] in try await pauses.pause($0) },
    counted: { [weak self] in
      guard let self else { return }
      countdowns += 1
      count.yield()
    },
    changed: { [weak self] in
      guard let self else { return }
      changes += 1
      draw.yield(controller.session)
    }
  )

  /// Stands everything up, with no sheet and no picture.
  init() throws {
    let limits = limits
    let hidden = HiddenWindows(pause: { try await limits.pause($0) })
    self.hidden = hidden
    (drawn, draw) = AsyncStream.makeStream()
    (counted, count) = AsyncStream.makeStream()
    (inviteAsked, tellInviteAsked) = AsyncStream.makeStream()
    let (waitedOn, tell) = AsyncStream<Void>.makeStream()
    self.waitedOn = waitedOn
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    // Echo without this Mac's key shares nothing: it only stands behind the press on Allow.
    echo = EchoController(
      thisMac: .failure(.identityUnavailable),
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: Preferences(choices),
      hidden: hidden,
      makeViewer: { _, _ in preconditionFailure("No viewer is made without this Mac's key") },
      folders: DropFolders(
        arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
        kept: folder.appending(path: "Dropped", directoryHint: .isDirectory),
        sent: folder.appending(path: "Sent", directoryHint: .isDirectory)
      )
    )
    self.tell = tell
  }

  private let tell: AsyncStream<Void>.Continuation

  deinit {
    pauses.cancelAll()
    limits.cancelAll()
    heldInvite?.resume()
  }

  /// How many held invites were cancelled while they waited.
  var invitesCancelled: Int {
    cancels.withLock { $0 }
  }

  /// Waits until an invite is asked for and held.
  func invitePending() async {
    for await _ in inviteAsked {
      return
    }
  }

  /// The held invite is made, cancelled or not, as a slow one that doesn't heed its cancelling is.
  func releaseInvite() {
    heldInvite?.resume()
    heldInvite = nil
  }

  /// Lets what is already queued on the main actor run first: one task queued after it, awaited.
  func turn() async {
    await Task { @MainActor in }
      .value
  }

  /// A picture this Mac shares starts, leaving no window out until ``pictureLeavesOut(_:)``.
  func startPicture() {
    let token = hidden.watch { [hidden, tell] in
      // Heard only once a window the picture hasn't left out is waited on.
      if !hidden.allows([]) {
        tell.yield()
      }
    }
    picture = token
    hidden.left(out: [], by: token)
  }

  /// Waits until the picture hears that a window it hasn't left out is waited on.
  func windowWaitedOn() async {
    for await _ in waitedOn {
      return
    }
  }

  /// The picture's stream takes its windows again, leaving these out.
  ///
  /// - Parameter numbers: The windows it leaves out.
  /// - Throws: When no picture was started.
  func pictureLeavesOut(_ numbers: Set<Int>) throws {
    hidden.left(out: Set(numbers.map { UInt32($0) }), by: try #require(picture))
  }

  /// The sheet is asked for, and SwiftUI brings its window up one look later.
  ///
  /// - Parameter number: The window it comes up with.
  func show(as number: Int = PairCodeBench.sheet) async {
    controller.show()
    await pauses.asked(for: PairCodeController.lookEvery)
    attached = number
    pauses.end(PairCodeController.lookEvery)
  }

  /// The sheet has gone from the screen, and macOS says so.
  func sheetEnded() {
    attached = nil
    ended?()
  }

  /// Waits for Settings to be drawn again with a sheet that matches.
  ///
  /// - Parameter matches: What the sheet must be.
  /// - Returns: The sheet as it was drawn then.
  @discardableResult
  func drawn(_ matches: (PairCodeSession?) -> Bool) async -> PairCodeSession? {
    for await session in drawn where matches(session) {
      return session
    }
    return nil
  }

  /// Waits for the countdown to be drawn again.
  func countedDown() async {
    for await _ in counted {
      return
    }
  }

  /// Waits for a code to be drawn other than `last`.
  ///
  /// - Parameter last: The code that showed before, if one did.
  /// - Returns: The sheet as it was drawn then.
  @discardableResult
  func code(after last: PairCodeSession? = nil) async -> PairCodeSession? {
    await drawn { $0?.code != nil && $0?.shown != last?.shown }
  }

  private func newInvite() async -> Invite? {
    invites += 1
    if holdsInvites {
      await withTaskCancellationHandler {
        await withCheckedContinuation { wait in
          heldInvite = wait
          tellInviteAsked.yield()
        }
      } onCancel: { [weak self] in
        self?.cancels.withLock { $0 += 1 }
      }
    }
    guard hasInvite else {
      return nil
    }
    asInviteComes?()
    asInviteComes = nil
    if let whileMakingCode {
      self.whileMakingCode = nil
      // Unstructured: it runs once this turn of the main actor ends, as the controller, handed its invite in it, waits
      // for the code; the code comes back to the main actor only after it.
      Task { whileMakingCode() }
    }
    return Invite.sample(for: .sample("studio"), secret: UInt8(truncatingIfNeeded: invites), route: route)
  }
}
