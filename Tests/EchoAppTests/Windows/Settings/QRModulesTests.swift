import CoreGraphics
import EchoUI
import EchoWire
import Foundation
import Testing
import Vision

@testable import EchoApp

@MainActor
struct QRModulesTests {
  private let key = Data(0..<32)
  private let secret = Data(32..<48)

  // The longest line a code holds: a host of 63 letters, an IPv6 route, and a name cut to fit.
  private func longest() throws -> String {
    let route = try #require(
      TailnetRoute(.ipv6, bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34])
    )
    let host = String(repeating: "a", count: 63) + ".local"
    let name = String(repeating: "Studio ", count: 30)
    let invite = try #require(Invite(key: key, secret: secret, name: name, host: host, route: route))
    #expect(invite.text.utf8.count == Invite.longestText)
    return invite.text
  }

  private func usual() throws -> String {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    return try #require(Invite(key: key, secret: secret, name: "Studio", host: "studio.local", route: route)).text
  }

  @Test("the longest invite is a code of version 10, 57 modules a side, and a usual one is smaller")
  func size() throws {
    #expect(QRModules.make(try longest())?.side == 57)
    #expect(try #require(QRModules.make(try usual())).side < 57)
  }

  @Test("the code's three corner marks are at the top left, the top right and the bottom left, as a code's are")
  func corners() throws {
    let code = try #require(QRModules.make(try usual()))
    let side = code.side
    func isMark(row: Int, column: Int) -> Bool {
      // A corner mark's outer ring: seven dark modules along its top and its bottom.
      let ring = 0..<7
      return ring.allSatisfy { code.dark[row * side + column + $0] && code.dark[(row + 6) * side + column + $0] }
    }
    #expect(isMark(row: 0, column: 0))
    #expect(isMark(row: 0, column: side - 7))
    #expect(isMark(row: side - 7, column: 0))
    #expect(!isMark(row: side - 7, column: side - 7))
  }

  @Test("a code drawn from its modules, with its quiet zone, reads back as its text", arguments: [true, false])
  func readsBack(long: Bool) throws {
    let text = long ? try longest() : try usual()
    let code = try #require(QRModules.make(text))
    let request = VNDetectBarcodesRequest()
    request.symbologies = [.qr]
    try VNImageRequestHandler(cgImage: try picture(of: code))
      .perform([request])
    #expect(request.results?.first?.payloadStringValue == text)
  }

  // The code as the view draws it: every module a square of whole pixels, inside a quiet zone of four modules.
  private func picture(of code: QRModules) throws -> CGImage {
    let module = 4
    let quiet = 4
    let side = (code.side + 2 * quiet) * module
    let context = try #require(
      CGContext(
        data: nil,
        width: side,
        height: side,
        bitsPerComponent: 8,
        bytesPerRow: side,
        space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue
      )
    )
    context.setFillColor(gray: 1, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    context.setFillColor(gray: 0, alpha: 1)
    for (index, isDark) in code.dark.enumerated() where isDark {
      // Core Graphics counts rows from the bottom; the code's run from the top.
      let row = code.side - 1 - index / code.side
      let column = index % code.side
      context.fill(CGRect(x: (quiet + column) * module, y: (quiet + row) * module, width: module, height: module))
    }
    return try #require(context.makeImage())
  }
}
