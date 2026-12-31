/// The time the system gives in the background for the links of visits left or paused to close.
final class LinkClosing {
  private let system: StageSystem
  // The time held, while the links close.
  private var held: Int?

  /// Creates it, with no time held.
  ///
  /// - Parameter system: What gives the time.
  init(system: StageSystem) {
    self.system = system
  }

  /// Takes the time the system gives for the links to close within, in place of any held: they close at once if it
  /// runs out first. With none closing, it takes none.
  ///
  /// - Parameter drains: The links closing.
  func takeTime(for drains: [Task<Void, Never>]) {
    guard !drains.isEmpty else {
      return
    }
    end()
    // Time that runs out as it is given ran out before it was held: these links close all the same.
    let time = system.beginTime { [weak self] in
      for drain in drains {
        drain.cancel()
      }
      self?.end()
    }
    held = time
    // Unstructured: the time is let go once the links have closed, also where the stage went meanwhile.
    Task { [weak self, system] in
      for drain in drains {
        await drain.value
      }
      if let self {
        end(time)
      } else {
        system.endTime(time)
      }
    }
  }

  // Lets go of the time taken: `time`, unless other time was taken since, or, with none named, whichever is held.
  private func end(_ time: Int? = nil) {
    guard let held, time == nil || time == held else {
      return
    }
    self.held = nil
    system.endTime(held)
  }
}
