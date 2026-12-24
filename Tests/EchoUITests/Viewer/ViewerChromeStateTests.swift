import CoreGraphics
import Testing

@testable import EchoUI

struct ViewerChromeStateTests {
  @Test("between the stops neither scale is chosen, and a Mac's chrome is never between")
  func between() {
    var chrome = PreviewStates.controlling
    #expect(!chrome.between)
    #expect(chrome.shownScale == chrome.scale)
    chrome.scale = .actual
    chrome.between = true
    #expect(chrome.shownScale == nil)
  }

  @Test("Watch shows its own title and help under the eye, plain; Control its own under the pointer, in the accent")
  func items() {
    let chrome = PreviewStates.controlling
    let watch = chrome.item(.watching)
    let control = chrome.item(.controlling)
    #expect(chrome.watch != chrome.control && chrome.watchHelp != chrome.controlHelp)
    #expect(watch.value == .watching && control.value == .controlling)
    #expect(watch.title == chrome.watch && control.title == chrome.control)
    #expect(watch.help == chrome.watchHelp && control.help == chrome.controlHelp)
    #expect(watch.symbol == "eye" && control.symbol == "cursorarrow")
    #expect(!watch.accent && control.accent)
  }

  @Test("the two modes stand Watch first, then Control, each as its own item")
  func modes() {
    let chrome = PreviewStates.controlling
    #expect(chrome.modes.map(\.value) == [.watching, .controlling])
    #expect(chrome.modes.map(\.title) == [chrome.watch, chrome.control])
  }

  @Test("the ring of control shows only while controlling, and only where the picture's place draws it")
  func ring() {
    var chrome = PreviewStates.controlling
    #expect(chrome.showsRing(drawn: true))
    #expect(!chrome.showsRing(drawn: false))
    chrome.mode = .watching
    #expect(!chrome.showsRing(drawn: true))
  }

  @Test("the note of control keeps the picture's foot under it while alone, and rises over a measured card or a note")
  func controlNoteFoot() {
    let cardTop: CGFloat = 90
    var chrome = PreviewStates.controlling
    chrome.note = nil
    chrome.transfer = nil
    #expect(chrome.controlNoteFoot(cardTop: cardTop) == MainLayout.hintBottom)
    chrome.transfer = PreviewStates.sendingOne
    #expect(chrome.controlNoteFoot(cardTop: cardTop) == cardTop + Spacing.s)
    chrome.note = "Copied"
    #expect(chrome.controlNoteFoot(cardTop: cardTop) == Spacing.s)
    chrome.transfer = nil
    #expect(chrome.controlNoteFoot(cardTop: cardTop) == Spacing.s)
    #expect(MainLayout.hintBottom != Spacing.s)
  }

  @Test("on a Mac, whose card isn't measured, the note of control stands over the card, where any other note does")
  func controlNoteFootOnAMac() {
    var chrome = PreviewStates.controlling
    chrome.note = nil
    chrome.transfer = PreviewStates.sendingOne
    #expect(chrome.controlNoteFoot(cardTop: nil) == ViewerLayout.noteOverCard)
  }

  @Test("in a picture without room for both, the stats give way to words that soon go, and words that stand to them")
  func statsGiveWay() {
    var chrome = PreviewStates.controlling
    chrome.note = "Copied"
    #expect(chrome.statsGiveWay(showsControlNote: false))
    chrome.noteSaysHeat = true
    #expect(!chrome.statsGiveWay(showsControlNote: false))
    #expect(chrome.statsGiveWay(showsControlNote: true))
    chrome.noteSaysHeat = false
    chrome.canControl = false
    #expect(!chrome.statsGiveWay(showsControlNote: false))
  }
}
