import SwiftUI

/// Tells where the sheet it is on stands in the window once it is up, and that it goes as soon as it starts to, by a
/// swipe or a button, so what it covers is ready as it comes into sight; a swipe let go too early tells where it stands
/// again. UIKit tells it: SwiftUI says a sheet went only once it is gone.
struct SheetPlace: ViewModifier {
  /// Receives where it stands, in the window; nil as it starts to go.
  let send: (MobileEvent) -> Void

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .background {
          Watch(send: send)
            .ignoresSafeArea()
        }
    #else
      content
    #endif
  }
}

#if os(iOS)
  extension SheetPlace {
    private struct Watch: UIViewControllerRepresentable {
      let send: (MobileEvent) -> Void

      func makeUIViewController(context: Context) -> Watcher {
        Watcher(send: send)
      }

      func updateUIViewController(_ watcher: Watcher, context: Context) {
        watcher.send = send
      }
    }

    private final class Watcher: UIViewController {
      var send: (MobileEvent) -> Void
      private var isUp = false
      private var told: CGRect?

      init(send: @escaping (MobileEvent) -> Void) {
        self.send = send
        super.init(nibName: nil, bundle: nil)
      }

      @available(*, unavailable)
      required init?(coder: NSCoder) {
        nil
      }

      override func viewDidLoad() {
        super.viewDidLoad()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
      }

      override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isUp = true
        say()
      }

      override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isUp = false
        say()
      }

      // Turned, or its window another size, it stands elsewhere.
      override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        say()
      }

      private func say() {
        let place = isUp ? view.convert(view.bounds, to: nil) : nil
        if place != told {
          told = place
          send(.sheetStands(place))
        }
      }
    }
  }
#endif
