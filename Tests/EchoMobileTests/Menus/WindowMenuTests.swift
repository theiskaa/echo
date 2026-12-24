#if os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct WindowMenuTests {
    @Test("⌘= zooms in as ⌘+ does whatever has the keys, and never while the keys are the Mac's or no picture shows")
    func zoomInEqual() throws {
      #expect(try zooms(MobileMenuState(scaleOn: true, showsKeys: true)))
      #expect(try !zooms(MobileMenuState(scaleOn: true, showsKeys: false)))
      #expect(try !zooms(MobileMenuState(scaleOn: false, showsKeys: true)))
    }

    // Whether ⌘= zooms in, in a window with this menu where nothing has the keys.
    private func zooms(_ state: MobileMenuState) throws -> Bool {
      try UIWindow.test { window in
        var sent: [MobileEvent] = []
        let menu = WindowMenu(menu: MobileMenu(state: state) { sent.append($0) })
        let host = UIHostingController(rootView: Color.clear.modifier(menu))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        let key = host.keyCommands?
          .first { $0.input == MenuKeys.zoomInEqual.character && $0.modifierFlags == .command }
        guard let key, let action = key.action, !key.attributes.contains(.disabled) else {
          return false
        }
        let answers = host.view.target(forAction: action, withSender: key) as? NSObject
        answers?.perform(action, with: key)
        return sent == [.zoom(in: true)]
      }
    }
  }
#endif
