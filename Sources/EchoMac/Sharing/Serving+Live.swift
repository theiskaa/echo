import EchoHost
import EchoLink

extension Serving {
  /// The service's own run and stop.
  static let live = Serving(
    run: { service throws(LinkError) in try await service.run() },
    stop: { await $0.stop(otherAccount: $1) }
  )
}
