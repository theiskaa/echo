#if os(iOS)
  import UIKit

  extension StageView {
    /// The ⌘V that went on to the system, made its paste: what was copied here is read inside it, and goes to the Mac
    /// ahead of the ⌘V.
    override func paste(_ sender: Any?) {
      pane?.input.paste()
    }
  }
#endif
