#if os(macOS)
  import EchoWire
  import Foundation
  import LightweightCodeRequirements

  extension Tailnet {
    private static let tailscale = URL(filePath: "/Applications/Tailscale.app/Contents/MacOS/Tailscale")
    private static let limit = Duration.seconds(2)

    // Tailscale's own program: signed through Apple for Tailscale's team, as its site, the App Store or TestFlight
    // gives it. What Echo starts runs with Echo's leave to record and control the screen, so macOS checks the program
    // against this as it starts it and stops anything else put in Tailscale's place before it runs; checking first and
    // running after would lose to a program swapped in between.
    static var signedByTailscale: LaunchCodeRequirement {
      get throws {
        try .allOf {
          TeamIdentifier("W5364U7YZB")
          ValidationCategory.in(.developerID, .appStore, .testflight)
        }
      }
    }

    /// Whether the Tailscale app is installed where Echo looks for it.
    public static var isInstalled: Bool {
      FileManager.default.isExecutableFile(atPath: tailscale.path(percentEncoded: false))
    }

    /// Asks the Tailscale app once each time: for the Macs when the list is opened, for this Mac's routes as a session
    /// starts; never polled. No Tailscale, or no answer within two seconds, is an empty list.
    public static let live = Tailnet(
      macs: {
        let answer = await status()
        return answer.map(FoundMac.macs(inTailscaleStatus:)) ?? []
      },
      routes: {
        let answer = await status()
        return answer.map(Route.routes(inTailscaleStatus:)) ?? []
      }
    )

    // `tailscale status --json`, or nil without Tailscale or an answer.
    private static func status() async -> Data? {
      // Without Tailscale there is no status, and nothing went wrong.
      guard isInstalled else {
        return nil
      }
      let process = Process()
      let output = Pipe()
      process.executableURL = tailscale
      process.arguments = ["status", "--json"]
      // Started by an app rather than from a terminal, Tailscale's binary starts its app instead of answering, unless
      // told it is the command line; it needs nothing else from the environment.
      process.environment = ["TAILSCALE_BE_CLI": "1"]
      process.standardOutput = output
      process.standardError = FileHandle.nullDevice
      // A program macOS refuses as it starts ends killed, with no answer. The two-second limit below ends Tailscale
      // with SIGTERM instead.
      process.terminationHandler = { ended in
        if ended.terminationReason == .uncaughtSignal, ended.terminationStatus == SIGKILL {
          Log.link.error("Tailscale was killed as it started: macOS stops a program in its place that isn't its own")
        }
      }
      do {
        process.launchRequirement = try signedByTailscale
        try process.run()
      } catch {
        Log.link.error("Tailscale wasn't asked: \(String(describing: error), privacy: .public)")
        return nil
      }
      return await withTaskGroup(of: Data?.self) { group in
        group.addTask {
          var data = Data()
          do {
            for try await byte in output.fileHandleForReading.bytes {
              data.append(byte)
            }
          } catch {
            return nil
          }
          return data
        }
        group.addTask {
          try? await Task.sleep(for: limit)
          return nil
        }
        let first = await group.next() ?? nil
        process.terminate()
        group.cancelAll()
        return first
      }
    }
  }
#endif
