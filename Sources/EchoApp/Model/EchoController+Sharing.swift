import EchoHost
import EchoLink
import EchoWire

extension EchoController {
  /// Whether Echo's own windows must drop posted input.
  ///
  /// - Parameters:
  ///   - sharing: Whether this Mac is shared.
  ///   - stopsUnderway: Services switched off whose sessions may still post until they end.
  /// - Returns: Whether posted input is dropped.
  static func guarding(sharing: Bool, stopsUnderway: Int) -> Bool {
    sharing || stopsUnderway > 0
  }

  /// Starts sharing this Mac, unless it is shared already or has no key.
  func startSharing() {
    guard let thisMac, service == nil else {
      return
    }
    let (states, report) = AsyncStream<HostState>.makeStream()
    let service = HostService(
      identity: thisMac.identity,
      name: name,
      store: thisMac.store,
      advert: thisMac.advert(as: name),
      tailnet: tailnet,
      hidden: hidden,
      opening: opening,
      arrivals: folders.arrivals,
      kept: folders.kept
    ) {
      report.yield($0)
    }
    let previous = sharingTask
    self.service = service
    sharing = true
    // Unstructured: sharing lasts until the person turns it off, which cancels it. It starts listening only once the
    // previous listener has let go of the port.
    sharingTask = Task {
      await previous?.value
      await withDiscardingTaskGroup { group in
        group.addTask {
          do throws(LinkError) {
            try await service.run()
          } catch {
            report.yield(HostState())
            report.finish()
            if error != .closed {
              await MainActor.run { self.failure = .link(error) }
            }
          }
        }
        for await state in states where self.service === service {
          await heard(state)
        }
      }
      if self.service === service {
        // Closing stops this copy listening but not the person's choice: the switch stays as they set it.
        if isClosed {
          self.service = nil
          host = HostState()
        } else {
          stopSharing()
        }
      }
    }
  }

  // What the service says now: a Mac that begins to ask starts the prompt's choices afresh, and its moment; a Mac
  // that begins to use this one starts its own; and the paired Macs are read again.
  private func heard(_ state: HostState) async {
    if state.request != host.request {
      prompt = PromptChoice(control: preferences.newMacsControl)
      requestSince = state.request == nil ? nil : now()
    }
    if state.viewerKey != host.viewerKey {
      personSince = state.viewer == nil ? nil : now()
    }
    host = state
    if let problem = state.problem {
      failure = .link(problem)
    }
    await refreshMacs()
  }

  /// Before Echo quits: the Mac using this one is told the session ended and its held keys are let go, and a visit
  /// open here lets go too, so quitting never leaves a key down on either Mac.
  func prepareToQuit() async {
    async let visit: Void? = viewer?.visit.leave()
    async let shared: Void? = service?.stop()
    _ = await (visit, shared)
  }

  /// Sharing as the person left it: started when it's on and nothing still holds the port, else shown off.
  func resumeSharing() {
    if preferences.shareThisMac {
      startSharing()
    } else {
      sharing = false
    }
  }

  /// Stops sharing this Mac at once; the service winds down behind, and Echo's windows stay guarded until it has.
  func stopSharing() {
    let task = sharingTask
    let stopping = service
    stopsUnderway += 1
    // Unstructured: turning sharing off returns at once; the service winds down behind it, and the guard holds until
    // it has.
    Task {
      await stopping?.stop()
      task?.cancel()
      stopsUnderway -= 1
    }
    service = nil
    sharing = false
    host = HostState()
  }

  /// A new invite, for the code the sheet that pairs an iPhone or iPad shows from now.
  ///
  /// - Returns: The invite, or nil while this Mac isn't shared, or has neither a local host name nor a route.
  func newInvite() async -> Invite? {
    await service?.newInvite()
  }

  /// Ends every invite, as that sheet closes: no code is good from now.
  func endInvites() {
    tell { await $0.endInvites() }
  }
}
