import AppKit

/// What a launch does about updates: a copy opened to finish an update says it is launching, and quits if the update
/// gave up on it; an update the last copy left unfinished is undone before startup; and once started, a copy that
/// finished an update says it is ready, then takes sharing over once the copy before it has gone.
enum UpdateLaunch {
  /// What a copy does about the update it was opened with, if any.
  enum Registration {
    /// It starts as any copy does.
    case ordinary
    /// It registered as the update's new copy, and takes over once started (``takeOver(_:_:takesOver:letGo:)``).
    case handingOver(Handoff)
    /// It quits.
    case quit
  }

  /// The longest a new copy waits for its sharing to listen before it says it is ready: well inside the time the copy
  /// before it waits (``HandoffLaunch/launchLimit``), and past the tries sharing makes while a port is let go.
  static let listenLimit = Duration.seconds(10)

  /// The longest a launch waits for the copy it gives way to: what quitting takes at most, and a little more, as a copy
  /// that opens this one before it quits only begins to once macOS says this one opened. In a model of 184,274 random
  /// orders of opens, quits and reopens, 120 such copies outlasted the two seconds alone, and none this.
  static let givingWayLimit = AppDelegate.quitLimit + .milliseconds(500)

  /// What comes after recovery.
  enum Outcome: Equatable {
    /// Start this copy, with what recovery couldn't do, if anything, for the card to say.
    case start(UpdateFailure?)
    /// The previous version was put back and opened in this copy's place: quit.
    case quit
  }

  /// A copy opened to finish an update registers as launching, when the update is still under way for it
  /// (``HandoffClaim``).
  ///
  /// - Parameter configuration: This copy's settings, with the update it was opened with, if any.
  /// - Returns: What it does next.
  static func register(_ configuration: Configuration) -> Registration {
    guard let asked = configuration.updateLaunchID else { return .ordinary }
    let transaction: UpdateTransaction?
    if isUnfinished(at: configuration.app) {
      // A pending install that can't be read may be the one this copy was opened for: it never starts beside the copy
      // that may still be handing over.
      guard let pending = try? UpdateTransaction.load(at: configuration.app) else {
        Log.updates.notice("This copy's update can't be read, so it quits")
        return .quit
      }
      transaction = pending
    } else {
      transaction = nil
    }
    let handshake = transaction?.handshake
    let claim = HandoffClaim.of(
      asked: asked,
      underWay: transaction?.id,
      swapped: (try? transaction?.exchanged()) == true,
      withdrawn: handshake.map { !$0.acceptsLaunch } ?? false,
      registered: handshake?.launchingPID != nil
    )
    switch (claim, transaction) {
    case (.takeOver, .some(let transaction)):
      do throws(UpdateFailure) {
        try transaction.handshake.register(pid: ProcessInfo.processInfo.processIdentifier)
        // The copy it replaces runs from the previous version, swapped into the pending folder.
        return .handingOver(
          Handoff(handshake: transaction.handshake, outgoing: OtherCopies.running(from: transaction.backup))
        )
      } catch {
        Log.updates.notice("This copy's update launch was refused: \(String(describing: error), privacy: .public)")
        return .quit
      }
    case (.late, _):
      Log.updates.notice("This copy opened after its update gave up on it")
      return .quit
    case (.ordinary, _), (.takeOver, .none):
      Log.updates.notice("This copy was opened for an update no longer under way, and starts as any copy")
      return .ordinary
    }
  }

  /// Starts this copy: at once, or once the update left unfinished is undone, told whether macOS opened Echo at login.
  /// That is read before anything is waited for, as the event that says so is gone once the launch has been handled.
  /// Beside a copy that started before it, it first gives way (``GivingWay``), showing nothing meanwhile: one the
  /// person opened brings that copy forward, as opening Echo again does; one macOS opened at login leaves it as it is.
  ///
  /// - Parameters:
  ///   - isAtLogin: Whether the event being handled now says macOS opened Echo at login.
  ///   - earlier: The first to have started of the copies that started before this one; nil when none runs now.
  ///   - another: Whether any other copy runs now, whenever it started.
  ///   - recover: Undoes the update left unfinished; nil when none was.
  ///   - pause: Waits out ``givingWayLimit``.
  ///   - start: Starts this copy, told that and what recovery couldn't do, if anything.
  ///   - quit: Quits, as another copy stays, or the previous version was put back and opened in this copy's place.
  static func begin(
    isAtLogin: () -> Bool,
    earlier: @escaping @MainActor () -> EarlierCopy?,
    another: @escaping @MainActor () -> Bool,
    recover: (() async -> Outcome)?,
    pause: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
    start: @escaping (_ atLogin: Bool, UpdateFailure?) -> Void,
    quit: @escaping @MainActor () -> Void
  ) {
    let atLogin = isAtLogin()
    var way = GivingWay()
    func look() {
      let copy = earlier()
      switch way.look(copy?.pid, besideAnother: another) {
      case .start:
        guard let recover else {
          start(atLogin, nil)
          return
        }
        // Unstructured: an update cut short is undone before startup, which waits for it; its signature checks
        // run as child processes, off the main thread.
        Task {
          switch await recover() {
          case .start(let failure):
            start(atLogin, failure)
          case .quit:
            quit()
          }
        }
      case .wait:
        Log.updates.notice("Another copy of Echo runs, so this one gives way to it")
        firstOf(
          {
            if !atLogin { await copy?.bringForward() }
            await copy?.ended()
          },
          orAfter: givingWayLimit,
          pause: pause,
          then: look
        )
      case .quit:
        Log.updates.notice("Another copy stays, so this one quits")
        quit()
      }
    }
    look()
  }

  /// Whether an update of the Echo at `app` is unfinished: one being installed now, or one left so, for which startup
  /// waits (``recover(_:)``).
  static func isUnfinished(at app: URL) -> Bool {
    FileManager.default.fileExists(atPath: UpdateFiles.pending(for: app).path)
  }

  /// Finishes or undoes an update left unfinished, checking both copies' signatures before either is swapped.
  ///
  /// - Parameter configuration: This copy's settings.
  /// - Returns: What comes next.
  static func recover(_ configuration: Configuration) async -> Outcome {
    let installed = configuration.app
    // Only a build that names its signature installs updates; without one, no copy can be trusted to put back.
    guard let signer = configuration.updateSource?.signer else { return .start(.restore) }
    do throws(UpdateFailure) {
      let restored = try await UpdateRecovery.recover(at: installed, keep: Preferences.keepSharing) {
        await signer.isSigned($0)
      }
      guard restored else { return .start(nil) }
      do throws(UpdateFailure) {
        try await HandoffLaunch.open(installed, signer: signer)
      } catch {
        // This copy's own files went with the install: it never runs on, and opening Echo again opens the restored one.
        Log.updates.notice("The restored copy didn't reopen: \(String(describing: error), privacy: .public)")
      }
      return .quit
    } catch .busy {
      // Another install, or another account tidying up, holds the folder: a live install settles it, else the next
      // launch does.
      return .start(nil)
    } catch {
      Log.updates.notice("An unfinished update couldn't be recovered: \(String(describing: error), privacy: .public)")
      return .start(error)
    }
  }

  /// Removes what earlier updates left and no longer need, beside the installed app and in the temporary folder, after
  /// startup.
  ///
  /// - Parameter configuration: This copy's settings.
  static func tidy(_ configuration: Configuration) async {
    guard configuration.updateSource != nil else { return }
    await UpdateLeftovers.sweep(beside: configuration.app)
    await UpdateLeftovers.sweepImages(in: FileManager.default.temporaryDirectory)
  }

  /// A copy that finished an update, now started and shut, says it is ready, then takes over once the copies it
  /// replaces have gone: the copy before accepts the handoff by retiring the install as its last step, so one that
  /// ended with the install still pending never did, and it is undone as after a crash, this copy quitting for the one
  /// put back.
  ///
  /// - Parameters:
  ///   - handoff: The update's handshake, which it registered with, and the copies it replaces.
  ///   - configuration: This copy's settings.
  ///   - takesOver: Whether it may say it is ready, given what the copy before said of its sharing
  ///     (``EchoController/takesOver(_:)``).
  ///   - letGo: Lets go of the port, before the copy put back opens.
  /// - Returns: Start, taking over, with what recovery couldn't do, if anything; or quit.
  static func takeOver(
    _ handoff: Handoff,
    _ configuration: Configuration,
    takesOver: @escaping @MainActor (HandedSharing) -> Bool,
    letGo: () async -> Void
  ) async -> Outcome {
    guard await confirm(handoff.handshake, takesOver: takesOver) else { return .quit }
    await OtherCopies.ended(handoff.outgoing)
    guard isUnfinished(at: configuration.app) else { return .start(nil) }
    Log.updates.notice("The copy before ended without handing over, so its install is undone")
    await letGo()
    return await recover(configuration)
  }

  /// A copy that finished an update, now started, says it is ready, when it shares as the copy before it did, given a
  /// while for its sharing to listen; one that doesn't quits instead, and the copy before it takes back over, as no one
  /// may be there to share this Mac again.
  ///
  /// - Parameters:
  ///   - handshake: The update's handshake, which it registered with.
  ///   - takesOver: Whether it may, given what the copy before it said of its sharing
  ///     (``EchoController/takesOver(_:)``). Observable.
  ///   - pause: Waits out ``listenLimit``.
  /// - Returns: Whether it goes on; one that doesn't share as the copy before it did, or whose update gave up on it
  ///   meanwhile, quits.
  static func confirm(
    _ handshake: UpdateHandshake,
    takesOver: @escaping @MainActor (HandedSharing) -> Bool,
    pause: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) async -> Bool {
    let handed = handshake.handed
    await until({ takesOver(handed) }, orAfter: listenLimit, pause: pause)
    guard takesOver(handed) else {
      Log.updates.notice("This copy can't share as chosen, so it leaves the update to the copy before it")
      return false
    }
    do throws(UpdateFailure) {
      try handshake.confirm(pid: ProcessInfo.processInfo.processIdentifier)
      return true
    } catch {
      Log.updates.notice("This copy's update was withdrawn: \(String(describing: error), privacy: .public)")
      return false
    }
  }
}
