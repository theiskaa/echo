import EchoLink
import EchoWire
import Foundation
import Synchronization

extension HostSession {
  /// What one session's tasks pass each other while it runs. A class, as its mutexes can't be copied, and every task
  /// of the session shares them.
  final class Wires: Sendable {
    /// Whether input is posted now.
    let gate: InputGate
    let pacing = SidePacing()
    /// What the viewer shows, the newest waiting: a resize that comes while the picture is starting replaces any that
    /// waits.
    let viewports: AsyncStream<Viewport>
    private let show: AsyncStream<Viewport>.Continuation
    // What the viewer last showed, which a picture that stopped itself starts for again once it may.
    private let shown = Mutex<Viewport?>(nil)
    /// An element each time what was copied here is read for the viewer: as it lets go, or as a copy is made while an
    /// iPhone or iPad holds this Mac (``CopyWatch``), the newest waiting.
    let copies: AsyncStream<CopyRead>
    let copy: AsyncStream<CopyRead>.Continuation
    /// An element each time the viewer takes hold of this Mac, holding nothing before, the newest waiting.
    let holdings: AsyncStream<Void>
    let holding: AsyncStream<Void>.Continuation
    /// The file lane's streams that bring a drop, and those that ask for a fetch.
    let arriving: AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>
    let arrive: AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>.Continuation
    let leaving: AsyncStream<(SideStream<FileMessage>, Offers.Opening)>
    let leave: AsyncStream<(SideStream<FileMessage>, Offers.Opening)>.Continuation
    /// The newest beat the viewer said, which this Mac's own probes rest on.
    let beat = Mutex<Beat?>(nil)
    /// When the viewer was last heard on the control lane, where its probes come far more often than the silence that
    /// lets go of what it holds.
    let silence = Mutex(ViewerSilence())
    /// Whether the end from here stopped the picture or left it to be retired already.
    let pictureSettled = Mutex(false)
    /// Whether the input still queued was dropped, and whether every key held was let go of, as the end from here does
    /// both before its goodbye: each is done once, by whichever end comes first.
    let inputCut = Mutex(false)
    let inputLetGo = Mutex(false)
    /// What QUIC believes of the path is read and logged in a task of its own, so a slow report never holds a probe
    /// up.
    let healthAsks: AsyncStream<Void>
    let askHealth: AsyncStream<Void>.Continuation
    /// What decides whether the focus there is followed, in order.
    let follows: AsyncStream<Follow>
    let follow: AsyncStream<Follow>.Continuation
    /// Whether the focus is followed now, read for every input posted, which brings a look only then.
    let following = Mutex(false)
    /// The focus last sent; nil since following last started or stopped, so the first focus after always goes.
    let focusSent = Mutex<Focus?>(nil)
    /// The looks at the focus input brings, the newest waiting, each with how many times input had stopped being taken,
    /// and the screen had locked, as its input was posted.
    let looks: AsyncStream<(look: FocusLook, stops: Int, locks: Int)>
    let look: AsyncStream<(look: FocusLook, stops: Int, locks: Int)>.Continuation
    /// What ends the wait before the next look at the pointer's shape while the viewer rests, the newest waiting.
    let pointerCues: AsyncStream<PointerCue>
    let cuePointer: AsyncStream<PointerCue>.Continuation
    /// Each time the viewer asks for the tailnet's Macs, the first waiting, until the session ends.
    let tailnetWanted: AsyncStream<Void>
    let wantTailnet: AsyncStream<Void>.Continuation
    // Whether the session is ending, after which the tailnet's Macs are never sent.
    private let tailnetClosed = Mutex(false)
    /// The keys the viewer holds down here, by what was posted, the let go as it loses control among it.
    let repeatCheck = Mutex(RepeatCheck())
    /// The viewer's asks for what it can open here by name, the newest waiting.
    let thingsWanted: AsyncStream<ThingsWanted>
    let wantThings: AsyncStream<ThingsWanted>.Continuation
    /// The viewer's asks for an app's icon, the newest waiting: one it replaced is asked for again if still wanted.
    let iconsWanted: AsyncStream<AppIconWanted>
    let wantIcon: AsyncStream<AppIconWanted>.Continuation
    /// The viewer's asks for a window's picture, the newest waiting: it asks for the next once one came.
    let picturesWanted: AsyncStream<WindowPictureWanted>
    let wantPicture: AsyncStream<WindowPictureWanted>.Continuation
    /// The viewer's ask for how a held key repeats here, the first waiting, until the session ends.
    let repeatWanted: AsyncStream<Void>
    let wantRepeat: AsyncStream<Void>.Continuation
    /// An element at each first key down after every key was up, when this Mac's key repeat is read again.
    let repeatChecks: AsyncStream<Void>
    let checkRepeat: AsyncStream<Void>.Continuation
    /// The lock as the viewer is told it, in order, and whether it may unlock this Mac among it, so telling never holds
    /// up what the lock stops.
    let lockNotices: AsyncStream<ControlMessage>
    let noticeLock: AsyncStream<ControlMessage>.Continuation
    /// Whether the viewer's password reaches this account's lock screen, which every change to it goes through.
    let unlockDoor: Mutex<UnlockDoor>
    /// An element each time whether the viewer may control may have changed, for telling it, the newest waiting.
    let controlChecks: AsyncStream<Void>
    let checkControl: AsyncStream<Void>.Continuation
    /// What the session knows of its sound, which stops it at once, ahead of its owner.
    let soundGuard = SoundGuard()
    /// The sound owner's answers, in order.
    let soundAnswered: AsyncStream<SoundState>
    let soundAnswers: AsyncStream<SoundState>.Continuation
    /// Sound to send, a capture callback's datagrams at a time, the newest few waiting while one goes: an older one
    /// would only play late.
    let soundOut: AsyncStream<SoundBatch>
    let sendSound: AsyncStream<SoundBatch>.Continuation

    init(gate: InputGate) {
      self.gate = gate
      unlockDoor = Mutex(UnlockDoor(taking: gate.phase != .waiting))
      (viewports, show) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (copies, copy) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (holdings, holding) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (arriving, arrive) = AsyncStream.makeStream()
      (leaving, leave) = AsyncStream.makeStream()
      (healthAsks, askHealth) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (follows, follow) = AsyncStream.makeStream()
      (looks, look) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (pointerCues, cuePointer) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (tailnetWanted, wantTailnet) = AsyncStream.makeStream(bufferingPolicy: .bufferingOldest(1))
      (thingsWanted, wantThings) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (iconsWanted, wantIcon) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (picturesWanted, wantPicture) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (repeatWanted, wantRepeat) = AsyncStream.makeStream(bufferingPolicy: .bufferingOldest(1))
      (repeatChecks, checkRepeat) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (lockNotices, noticeLock) = AsyncStream.makeStream()
      (controlChecks, checkControl) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
      (soundAnswered, soundAnswers) = AsyncStream.makeStream()
      (soundOut, sendSound) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(SoundLimits.waitingBatches))
    }

    /// The viewer shows this from now.
    ///
    /// - Parameter viewport: What it shows.
    func show(_ viewport: Viewport) {
      // Kept and published under one lock, so a restart never publishes an older viewport over this one.
      shown.withLock { shown in
        shown = viewport
        show.yield(viewport)
      }
    }

    /// Whether the viewer still shows this viewport, asked again or not: none newer was shown since.
    ///
    /// - Parameter viewport: The viewport.
    /// - Returns: Whether it is the one shown last.
    func wants(_ viewport: Viewport) -> Bool {
      shown.withLock { shown in
        var asked = viewport
        asked.ask = shown?.ask ?? asked.ask
        return shown == asked
      }
    }

    /// The picture, stopped by itself, may run again: it starts for what the viewer last showed, read and published
    /// under the lock ``show(_:)`` holds, so a newer viewport shown meanwhile is never replaced by it.
    func showAgain() {
      shown.withLock { shown in
        if let viewport = shown {
          show.yield(viewport)
        }
      }
    }

    /// Whether the tailnet's Macs may still be sent: not once the session is ending.
    var tailnetOpen: Bool {
      !tailnetClosed.withLock { $0 }
    }

    /// The session is ending: the viewer's asks for the tailnet's Macs go unanswered from now.
    func closeTailnet() {
      tailnetClosed.withLock { $0 = true }
      wantTailnet.finish()
    }

    /// The session is over: the streams its own tasks read end. The sound guard was ended already, as the session's
    /// tasks ended.
    func finish() {
      show.finish()
      copy.finish()
      holding.finish()
      follow.finish()
      look.finish()
      cuePointer.finish()
      wantTailnet.finish()
      wantThings.finish()
      wantIcon.finish()
      wantPicture.finish()
      wantRepeat.finish()
      checkRepeat.finish()
      noticeLock.finish()
      checkControl.finish()
      soundAnswers.finish()
      sendSound.finish()
    }
  }
}
