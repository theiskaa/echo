import EchoLink
import EchoWire

extension HostService {
  /// The person's answer to the request with this id; an answer to any other request is ignored.
  ///
  /// - Parameters:
  ///   - allowed: Whether they allowed it.
  ///   - id: The id of the request the person answered: the digits of the code they compared, or a scan's number.
  ///   - control: Whether it may control this Mac too, or only watch.
  ///   - remember: Whether it connects without asking from now on.
  ///   - hear: Whether it may hear this Mac: kept only for one remembered; one left off is asked once it wants to hear.
  ///   - unlock: Whether it may unlock this Mac from its lock screen: kept only for one remembered that may control.
  public func decide(
    _ allowed: Bool,
    id: String,
    control: Bool,
    remember: Bool,
    hear: Bool = false,
    unlock: Bool = false
  ) {
    guard let waiting, waiting.request.id == id else {
      return
    }
    // Once this Mac keeps too much no Mac is let in, whatever the answer.
    let allowed = allowed && !full.hasEnded
    let choice = Choice(
      control: control,
      remember: remember,
      hear: hear,
      unlock: unlock,
      revocations: waiting.revocations
    )
    pending[waiting.number] = Pending(choice: choice)
    answer(allowed)
  }

  /// What a link's admission asks of this Mac's person and memory.
  ///
  /// - Parameters:
  ///   - link: The new link.
  ///   - number: Its number among this service's connections.
  /// - Returns: The approval.
  func approval(for link: Link, _ number: Int) -> Approval {
    Approval(
      begin: { [weak self] in await self?.begin(number) ?? false },
      check: { [weak self] proof in
        guard let self else {
          return .ranOut
        }
        return await self.check(proof, on: link)
      },
      spend: { [weak self] proof in
        guard let self else {
          return .ranOut
        }
        return await self.spend(proof, on: link, number)
      },
      ask: { [weak self] request in await self?.ask(request, number, from: link.peer) ?? false },
      remember: { [weak self] viewer async throws(LinkError) in
        guard let self else {
          throw .closed
        }
        try await self.remember(viewer, key: link.peer, number)
      },
      closed: { [weak self] in await self?.closedForUpdate ?? true }
    )
  }

  func begin(_ number: Int) -> Bool {
    let now = elapsed()
    tries.removeAll { $0 + Self.minute <= now }
    guard !sharingStops, !full.hasEnded, exchanging == nil else {
      return false
    }
    guard tries.count < Self.triesPerMinute else {
      Log.sharing.notice("Turned a pairing away: this minute's tries are used up")
      return false
    }
    tries.append(now)
    exchanging = number
    return true
  }

  // A proof that matches no invite counts as a try, so a secret can't be guessed at any faster than a code: once
  // the minute's tries are spent no proof is looked at, and `begin`, asked next, says no as it does to a code.
  func check(_ proof: PairingBytes, on link: Link) -> InviteSpent? {
    let now = elapsed()
    tries.removeAll { $0 + Self.minute <= now }
    guard tries.count < Self.triesPerMinute else {
      return nil
    }
    let spent = invites.check(proof, mac: link.local, viewer: link.peer, at: now)
    if spent == .ranOut {
      tries.append(now)
    }
    return spent
  }

  func spend(_ proof: PairingBytes, on link: Link, _ number: Int) -> InviteSpent? {
    let spent = invites.spend(proof, mac: link.local, viewer: link.peer, at: elapsed())
    if spent == nil {
      scanned = number
    }
    return spent
  }

  func endExchange(_ number: Int) {
    if exchanging == number {
      exchanging = nil
    }
    if scanned == number {
      scanned = nil
    }
  }

  // Saves the Mac as the person chose, unless a Forget of it began since they were asked, or one is under way, or this
  // Mac now keeps too much: asked as it is saved, so neither can come between. Then it isn't let in.
  func remember(_ viewer: Hello, key: KeyHash, _ number: Int) async throws(LinkError) {
    guard let choice = pending[number]?.choice, choice.remember else {
      return
    }
    var mac = PairedMac(
      name: viewer.name,
      address: nil,
      key: key,
      mayConnectHere: true,
      mayControl: choice.control,
      device: viewer.device
    )
    // Sound left off stays unanswered rather than no, so the device is still asked the first time it wants to hear.
    mac.mayHear = choice.hear ? true : nil
    mac.mayUnlock = choice.unlock && choice.control
    let saved: Bool
    do {
      saved = try await store.remember(mac) { [revocations, full] in
        revocations.stands(key, since: choice.revocations) && !full.hasEnded
      }
    } catch {
      state.problem = error
      throw error
    }
    guard saved else {
      throw full.hasEnded ? .overfull : .declined(viewer.name)
    }
    pending[number]?.saved = true
  }

  func ask(_ request: PairingRequest, _ number: Int, from key: KeyHash) async -> Bool {
    let revocations = revocations.count(of: key)
    // The list is read whole for the Mac about to be asked about, one at a time, so a Mac another copy of Echo allowed
    // since connects as paired from its next hello; this one is still asked about, its code on both Macs.
    _ = await store.confirmed(key)
    // A scan whose code stopped showing since its proof was used has nowhere to be answered: it is told no at once,
    // rather than holding the one exchange for a minute; and once sharing stops or this Mac keeps too much, none is.
    guard !sharingStops, !full.hasEnded, waiting == nil, request.code != nil || scanned == number else {
      return false
    }
    if scanned == number {
      scanned = nil
    }
    state.problem = nil
    return await withTaskCancellationHandler {
      await withCheckedContinuation { answer in
        // Unstructured: the request outlives this call; answering it cancels its expiry.
        let expiry = Task { [pause] in
          guard (try? await pause(Admission.decisionWindow)) != nil, !Task.isCancelled else {
            return
          }
          self.withdraw(request.id)
        }
        waiting = Waiting(
          number: number,
          revocations: revocations,
          request: request,
          answer: answer,
          expiry: expiry
        )
        state.request = request
      }
    } onCancel: {
      // Unstructured: cancellation arrives off the actor. The viewer left, so its own request is declined.
      Task { await self.withdraw(request.id) }
    }
  }

  func withdraw(_ id: String) {
    if waiting?.request.id == id {
      answer(false)
    }
  }

  func answer(_ allowed: Bool) {
    waiting?.expiry.cancel()
    waiting?.answer.resume(returning: allowed)
    waiting = nil
    state.request = nil
  }
}
