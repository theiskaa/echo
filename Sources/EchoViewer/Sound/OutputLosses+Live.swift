#if os(macOS)
  import CoreAudio
  import Dispatch

  extension OutputLosses: PropertyListenerDelegate {
    /// This Mac's, counted from the first time it is asked for until the app quits.
    static let live: OutputLosses = {
      let system = AudioHardwareSystem.shared
      let losses = OutputLosses(
        current: { try? AudioHardwareSystem.shared.defaultOutputDevice?.id },
        alive: { id in
          let devices = (try? AudioHardwareSystem.shared.devices) ?? []
          return devices.contains { $0.id == id } && (try? AudioHardwareDevice(id: id).isAlive) == true
        }
      )
      system.delegates.append(losses)
      let watched = [
        PropertyAddress(kAudioHardwarePropertyDefaultOutputDevice),
        PropertyAddress(kAudioHardwarePropertyDevices),
      ]
      // One queue, so changes are told one at a time.
      do {
        try system.addListener(forProperties: watched, dispatchQueue: DispatchQueue(label: "Echo output losses"))
      } catch {
        Log.sound.error("The output's changes can't be watched: \(error, privacy: .public)")
      }
      return losses
    }()

    func propertiesChanged(properties: [AudioObjectPropertyAddress]) {
      changed()
    }
  }
#endif
