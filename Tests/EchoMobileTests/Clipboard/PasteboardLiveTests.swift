#if os(iOS)
  import EchoTestSupport
  import Testing
  import UIKit
  import UniformTypeIdentifiers

  @testable import EchoMobile

  @MainActor
  struct PasteboardLiveTests {
    // A pasteboard of the test's own: the general one may be shared with the Mac the simulator runs on.
    private let board = UIPasteboard.withUniqueName()

    @Test("a copy its app marks concealed or transient is private, and a plain one isn't")
    func privateCopies() {
      let pasteboard = Pasteboard.over { board }
      board.string = "plain"
      #expect(!pasteboard.isPrivate())
      for marker in ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"] {
        board.setItems([[marker: Data(), UTType.utf8PlainText.identifier: "secret"]])
        #expect(pasteboard.isPrivate(), "\(marker)")
        #expect(pasteboard.hasText())
      }
    }

    @Test("a copy of several things is private when any of them is marked, not only the first")
    func privateLaterItem() {
      let pasteboard = Pasteboard.over { board }
      let pdf = UTType.pdf.identifier
      board.setItems([[pdf: Data()], [pdf: Data(), "org.nspasteboard.ConcealedType": Data()]])
      #expect(pasteboard.isPrivate())
    }

    @Test("text put on it is the text read from it, and the copy moves its count")
    func text() {
      let pasteboard = Pasteboard.over { board }
      let count = pasteboard.changeCount()
      #expect(!pasteboard.hasText())
      #expect(pasteboard.text() == nil)
      pasteboard.put("hello")
      #expect(pasteboard.hasText())
      #expect(pasteboard.text() == "hello")
      #expect(pasteboard.changeCount() != count)
    }

    @Test("what is written on it from the other Mac stays on this device, never going on to its other devices")
    func localOnly() {
      #expect(Pasteboard.writing[.localOnly] as? Bool == true)
    }

    @Test("a photo copied as a JPEG is read as its own bytes, never made a PNG")
    func photoAsCopied() {
      let pasteboard = Pasteboard.over { board }
      board.setItems([[UTType.jpeg.identifier: SamplePhoto.jpeg]])
      #expect(pasteboard.picture() == SamplePhoto.jpeg)
    }

    @Test("a picture put on it is a PNG there, which the copy moves the count for and says it holds")
    func picture() {
      let pasteboard = Pasteboard.over { board }
      let count = pasteboard.changeCount()
      #expect(!pasteboard.hasPicture())
      let png = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2))
        .pngData { context in
          context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
      #expect(pasteboard.putPicture(png))
      #expect(pasteboard.hasPicture())
      #expect(board.data(forPasteboardType: UTType.png.identifier) == png)
      #expect(pasteboard.changeCount() != count)
    }
  }
#endif
