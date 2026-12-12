import EchoLink
import EchoWire

extension HostService {
  // A picture its session left running is kept a moment for the same viewer, unless sharing is stopping, the viewer
  // was stopped or forgotten, or it can't be kept; whatever it took the place of, or whatever is still kept when its
  // time runs out, stops.
  func keep(_ capturing: Capturing, for key: KeyHash, showingPointer: Bool) async {
    let allowed = await store.mac(with: key)?.mayConnectHere == true
    guard !sharingStops, stopped[key] == nil, allowed, let keeping = capturing.keep else {
      await capturing.finish()
      return
    }
    let kept = await keeping()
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
