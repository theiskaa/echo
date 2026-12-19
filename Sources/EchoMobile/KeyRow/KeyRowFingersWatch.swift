#if os(iOS)
  import EchoUI
  import SwiftUI

  /// The watch of fingers on the keys row's keys, put on the window the page is in (``KeyRowFingersHost``).
  struct KeyRowFingersWatch: UIViewRepresentable {
    let feed: KeyRowPressFeed

    func makeUIView(context: Context) -> KeyRowFingersHost {
      KeyRowFingersHost(feed: feed)
    }

    func updateUIView(_ host: KeyRowFingersHost, context: Context) {}
  }
#endif
