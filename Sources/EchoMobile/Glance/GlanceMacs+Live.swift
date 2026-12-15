#if os(iOS)
  import EchoFront
  import EchoLink
  import Foundation

  nonisolated extension GlanceMacs {
    /// The app's own: the list this device signed, as its Keychain keeps it, with the names and icons chosen here and
    /// when each Mac was last opened, as the defaults keep them. It reads and does nothing else: no key is made,
    /// nothing is signed or written, and nothing goes on the network. Before the device's first unlock since it
    /// started, when the Keychain says nothing, there are no Macs.
    static let live = GlanceMacs {
      let kept = SharedPreferences.keptMacs(in: .standard)
      return GlanceList.macs(paired: PairedMacsStore.kept(), looks: kept.looks, lastOpened: kept.lastOpened)
    }
  }
#endif
