import EchoHost
import EchoLink

extension Serving {
  /// The service's own run, stop and answer.
  static let live = Serving(
    run: { service throws(LinkError) in try await service.run() },
    stop: { await $0.stop(otherAccount: $1) },
    decide: { service, allowed, id, choice in
      await service.decide(
        allowed,
        id: id,
        control: choice.control,
        remember: choice.remember,
        hear: choice.hear,
        unlock: choice.unlock
      )
    }
  )
}
