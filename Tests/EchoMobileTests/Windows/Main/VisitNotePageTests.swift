#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct VisitNotePageTests {
    // What an iPhone SE leaves under its bar, and a line down it through the code's box and both answers, clear of
    // their words.
    private static let room = CGSize(width: 375, height: 592)
    private static let line = 40

    @Test("with the largest text the code and its answers are in sight on the smallest phone")
    func codeInSight() throws {
      let page = VisitNotePage(note: PreviewStates.mobileCompare) { _ in }
        .background(Colors.page)
        .environment(\.horizontalSizeClass, .compact)
        .environment(\.verticalSizeClass, .regular)
        .dynamicTypeSize(.accessibility5)
      let rows = try rows(of: page)
      let ground = rows.last
      let box = rows.indices.filter { rows[$0].allSatisfy { $0 > 252 } }
      let match = rows.indices.filter { rows[$0][0] < 80 && rows[$0][2] > 200 }
      let boxFoot = try #require(box.last)
      let (matchTop, matchFoot) = try (#require(match.first), #require(match.last))
      // The answers' own room over them: a box cut by it would end right above.
      #expect(CGFloat(matchTop - boxFoot) > Spacing.xl + 1)
      #expect(CGFloat(box.count) > ViewerLayout.codeBoxPadding.top * 2)
      let differ = rows[(matchFoot + 1)...].filter { $0 != ground }
      #expect(differ.count >= match.count, "\(differ.count) of They Don't Match, \(match.count) of They Match")
    }

    // The colour of each point down the line, as red, green and blue, in light mode.
    private func rows(of page: some View) throws -> [[UInt8]] {
      let width = Int(Self.room.width)
      var bytes = [UInt8](repeating: 0, count: width * Int(Self.room.height) * 4)
      let picture = try UIWindow.test { window in
        window.frame = CGRect(origin: .zero, size: Self.room)
        window.overrideUserInterfaceStyle = .light
        let controller = UIHostingController(rootView: page)
        controller.safeAreaRegions = []
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: Self.room, format: format)
          .image { window.layer.render(in: $0.cgContext) }
      }
      let context = CGContext(
        data: &bytes,
        width: width,
        height: Int(Self.room.height),
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
      context?.draw(try #require(picture.cgImage), in: CGRect(origin: .zero, size: Self.room))
      return stride(from: Self.line * 4, to: bytes.count, by: width * 4)
        .map { Array(bytes[$0..<$0 + 3]) }
    }
  }
#endif
