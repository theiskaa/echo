import EchoFront
import EchoLink
import Foundation

/// The Macs this device knows, and the look for the rest: what a read of the paired list changes, the lists of their
/// tailnets' Macs that are still kept, and the look itself, asked as this device. When to look is the window's
/// (``MobileController``).
struct MobileMacs {
  /// The longest a pull's spinner waits for its look. A look hears this network for 1.5 s and gives each Mac it asks
  /// 2 s, four at a time, so a dozen silent Macs take under 8 s; only a launch's first look, held by the system's
  /// alert, or a crowd of Macs takes longer.
  static let pullLasts = Duration.seconds(8)

  /// This device's key and paired Macs; nil where they couldn't be read.
  let device: ThisDevice?
  /// The look, and what it found.
  let search: MacSearch
  let preferences: MobilePreferences
  let clock: any Clock<Duration>
  /// The date and time now, which the tailnets' lists are kept by.
  let now: @MainActor @Sendable () -> Date

  /// Takes in a read of the paired list: the directory and the names chosen, the Mac the visit got into, then the
  /// tailnets' lists kept.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs as read.
  ///   - visit: The visit on the stage, if there is one.
  func take(_ paired: [PairedMac], visit: Visit?) {
    if let looks = search.read(paired: paired, looks: preferences.macLooks) {
      preferences.macLooks = looks
    }
    if let visit {
      search.reached(by: visit)
    }
    keepTailnets(of: paired)
  }

  /// Looks for the Macs. A look under way isn't started again.
  ///
  /// - Parameter afresh: Whether one under way is followed by another as it ends.
  func look(afresh: Bool) {
    guard let device else {
      return
    }
    if afresh {
      search.lookAgain(as: device.identity)
    } else {
      search.look(as: device.identity)
    }
  }

  /// Waits for the look under way to end, or for ``pullLasts``, the look going on without it.
  func lookEnds() async {
    let (search, clock) = (search, clock)
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    _ = try? await withDeadline(Self.pullLasts, failure: LinkError.closed, cancelled: .closed, pause: pause) {
      () async throws(LinkError) in
      await search.lookEnds()
    }
  }

  /// A list of a paired Mac's tailnet's Macs came during a visit, in place of the one it gave before: what the old one
  /// alone named goes at once, also from the look under way, and the new one is looked for at once, so its Macs show
  /// while the visit goes on.
  func heardTailnet() {
    search.keepOnTailnet(preferences.tailnets.macs(at: now()))
    if preferences.introduction.mayLook {
      look(afresh: true)
    }
  }

  // Only the lists of Macs still paired and under two weeks old are kept, and the Macs only other lists had go from
  // the list at once, each still listed under the name a kept list gives it.
  private func keepTailnets(of paired: [PairedMac]) {
    let today = now()
    preferences.tailnets.keep(only: paired.map(\.key), at: today)
    search.keepOnTailnet(preferences.tailnets.macs(at: today))
  }
}
