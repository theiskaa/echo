import EchoLink
import EchoWire

extension HostService {
  // A picture its session left running is kept a moment for the same viewer, unless sharing is stopping, the viewer
  // was stopped, or forgotten since `revoked`, as it said hello, or it can't be kept; whatever it took the place of,
  // or whatever is still kept when its time runs out, stops. Asked again once it is ready to keep, as Stop, sharing
  // turned off or a Forget meanwhile cleared what was kept already: then it stops instead.
  func keep(_ capturing: Capturing, for key: KeyHash, showingPointer: Bool, since revoked: Int) async {
    let allowed = await store.mac(with: key)?.mayConnectHere == true
    guard keeps(key, since: revoked), allowed, let keeping = capturing.keep else {
      await capturing.finish()
      return
    }
    let kept = await keeping()
    guard keeps(key, since: revoked) else {
      await kept.finish()
      return
    }
    let pause = pause
    // Unstructured: the keeping's time, cancelled once the picture is taken or stops.
    let timer = Task { [weak self] in
      guard (try? await pause(WarmCapture.keptFor)) != nil, !Task.isCancelled else {
        return
      }
      await self?.ranOut()
    }
    let replaced = warm.keep(kept, for: key, showingPointer: showingPointer, timer: timer)
    await replaced?.finish()
  }

  // Whether a picture may still be kept for the viewer: sharing goes on, and the viewer wasn't stopped, nor forgotten
  // since `revoked`.
  private func keeps(_ key: KeyHash, since revoked: Int) -> Bool {
    !sharingStops && stopped[key] == nil && revocations.count(of: key) == revoked
  }

  func ranOut() async {
    let expired = warm.clear()
    await expired?.finish()
  }

  // Sharing stops, or the person here stops or forgets the viewer it was kept for: a kept picture stops too.
  func stopWarm(for key: KeyHash? = nil) {
    guard let kept = key.map({ warm.clear(for: $0) }) ?? warm.clear() else {
      return
    }
    // Unstructured: a picture's stop from a path that can't wait, which runs to its end on its own.
    Task { await kept.finish() }
  }

  // Stop: what that Mac's transfers left is thrown away, and so is what its ended session hands over.
  func forget(_ key: KeyHash) {
    let (drops, fetches) = (drops, fetches)
    // Unstructured: a hop to the keepers from Stop, which doesn't wait, that runs to its end on its own. It may come
    // before or after the ended session hands its transfer over: either way, nothing of it is kept.
    Task {
      await drops.drop(key)
      await fetches.drop(key)
    }
  }

  // Sharing is turned off: nothing is held from now, and what was is thrown away.
  func forgetHeld() {
    let (drops, fetches) = (drops, fetches)
    // Unstructured: a hop to the keepers from the end of listening, which can't wait, that runs to its end on its own.
    Task {
      await drops.close()
      await fetches.close()
    }
  }
}
