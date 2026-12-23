import AppKit
import EchoLink
import Testing

@testable import EchoMac

@MainActor
struct GlyphClickTests {
  // A click on the screen, which Echo posted for a viewer or the person made.
  private func click(posted: Bool) throws -> NSEvent {
    let event = try #require(
      NSEvent.mouseEvent(
        with: .leftMouseDown,
        location: CGPoint(x: 20, y: 20),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: .zero,
        context: nil,
        eventNumber: .zero,
        clickCount: 1,
        pressure: 1
      )
    )
    let quartz = try #require(event.cgEvent)
    quartz.setIntegerValueField(.eventSourceUserData, value: posted ? InputTag.value : 0)
    return try #require(NSEvent(cgEvent: quartz))
  }

  @Test("the last click says whose a press on the glyph is: a viewer's opens nothing, the person's opens the panel")
  func viewersClick() throws {
    let event = try click(posted: true)
    let viewers = GlyphClick(event, at: 10)
    let place = try #require(event.cgEvent).location
    #expect(GlyphClick.answer(isOpen: false, last: viewers, at: 10.01) == .refuse(place))
    #expect(GlyphClick.answer(isOpen: true, last: viewers, at: 10.01) == .close)
    let own = GlyphClick(try click(posted: false), at: 10)
    #expect(own != nil)
    #expect(GlyphClick.answer(isOpen: false, last: own, at: 10.01) == .open)
  }

  @Test("a press on the glyph with no click, as VoiceOver's, opens the panel, though a viewer clicked it before")
  func pressWithNoClick() throws {
    #expect(GlyphClick.answer(isOpen: false, last: nil, at: 10) == .open)
    let viewers = GlyphClick(try click(posted: true), at: 10)
    #expect(viewers != nil)
    #expect(GlyphClick.answer(isOpen: false, last: viewers, at: 11.5) == .open)
  }
}
