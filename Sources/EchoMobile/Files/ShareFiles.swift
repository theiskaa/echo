#if os(iOS)
  import UIKit

  /// The system's share sheet with files brought from a Mac and saved here, as the files card's Share… opens it:
  /// AirDrop, Save to Files elsewhere, Save Image, and every app that takes them. It stands over what the stage's
  /// window shows on top; where the screen is wide, in a popover in the middle of the stage with no arrow, as the card
  /// it was asked from is drawn by SwiftUI, out of UIKit's sight.
  @MainActor
  enum ShareFiles {
    /// Opens the sheet with the files, told it is up as it opens and that it is gone once it shuts, shared or not.
    ///
    /// - Parameters:
    ///   - items: The files, where they are saved.
    ///   - view: The stage, in the window the sheet stands over.
    ///   - up: Told whether the sheet is up.
    static func present(_ items: [URL], over view: UIView, up: @escaping @MainActor (Bool) -> Void) {
      guard !items.isEmpty, var top = view.window?.rootViewController else {
        return
      }
      while let shown = top.presentedViewController {
        top = shown
      }
      let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
      sheet.completionWithItemsHandler = { _, _, _, _ in
        up(false)
      }
      if let popover = sheet.popoverPresentationController {
        popover.sourceView = view
        popover.sourceRect = CGRect(origin: CGPoint(x: view.bounds.midX, y: view.bounds.midY), size: .zero)
        popover.permittedArrowDirections = []
      }
      up(true)
      top.present(sheet, animated: true)
    }
  }
#endif
