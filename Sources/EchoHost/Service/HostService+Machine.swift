import Foundation

extension HostService {
  /// This Mac as the service uses it: its screen, its input, where dropped files land, its lock, and its sound.
  struct Machine: Sendable {
    /// This Mac's screen for one session, showing the pointer in the picture or not.
    let capturing: @Sendable (_ showingPointer: Bool) -> Capturing
    /// This Mac's input for one session.
    let posting: @Sendable () async -> Posting
    /// Where one session's dropped files arrive, and go.
    let landing: @Sendable () -> Landing
    /// How the screen stands: now, then on every change.
    let locks: @Sendable () -> AsyncStream<ScreenLock>
    /// This Mac's sound; none unless said, as for a test that never hears it.
    var sounding = Sounding.none
    /// Gets the tools that make this Mac's picture ready, before anyone waits for them; nothing unless said.
    var warm: @Sendable () async -> Void = {}

    /// The Mac Echo runs on.
    ///
    /// - Parameters:
    ///   - hidden: Echo's windows the picture leaves out: those showing another Mac, and the drop's panel.
    ///   - opening: The guard's opening for the drop's own events.
    ///   - arrivals: Echo's own folder where dropped files arrive, a folder for each session in it, and one where
    ///     drops the link cut wait to be taken up.
    ///   - kept: Echo's own folder where dropped files stay once handed over.
    ///   - sent: Where files sent to be kept go.
    /// - Returns: The machine.
    static func live(
      hiding hidden: HiddenWindows,
      opening: DropOpening,
      arrivals: URL,
      kept: URL,
      sent: URL
    ) -> Machine {
      Machine(
        capturing: { pointer in Capturing.live(hiding: hidden, showingPointer: pointer) },
        posting: { await Posting.live(opening: opening, hidden: hidden) },
        landing: {
          Landing.live(
            at: arrivals.appending(path: UUID().uuidString, directoryHint: .isDirectory),
            holding: arrivals.appending(path: "Held", directoryHint: .isDirectory),
            keeping: kept,
            sending: sent
          )
        },
        locks: { LockWatch.changes },
        sounding: .live,
        warm: { await FrameEncoder.warm() }
      )
    }
  }
}
