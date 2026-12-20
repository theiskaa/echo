import Testing

@testable import EchoUI

struct SidebarShiftTests {
  @Test("a slide shows the content at once, draws the new mode on its move, and rests there once it comes to rest")
  func slides() {
    var shift = SidebarShift(.shown)
    let change = shift.begin(.hidden, slides: true)
    #expect(change.way == .slide)
    #expect(shift.showsContent)
    shift.slide(change)
    #expect(shift.drawn == .hidden)
    #expect(shift.rested == .shown)
    shift.rest(change)
    #expect(shift.rested == .hidden)
  }

  @Test("a slide turned back mid-way rests only where the newer one goes, whichever comes to rest first")
  func reversal() {
    var shift = SidebarShift(.shown)
    let hiding = shift.begin(.hidden, slides: true)
    shift.slide(hiding)
    let showing = shift.begin(.shown, slides: true)
    shift.slide(showing)
    shift.rest(hiding)
    #expect(shift.drawn == .shown)
    #expect(shift.rested == .shown)
    shift.rest(showing)
    #expect(shift.rested == .shown)
  }

  @Test("where nothing may slide, hiding fades the content out first and takes its room only once the fade is over")
  func fadesOut() {
    var shift = SidebarShift(.shown)
    let change = shift.begin(.hidden, slides: false)
    #expect(change.way == .fadeOut)
    shift.fadeOut()
    #expect(!shift.showsContent)
    #expect(shift.drawn == .shown)
    shift.settle(change)
    #expect(shift.drawn == .hidden)
    #expect(shift.rested == .hidden)
  }

  @Test("where nothing may slide, showing makes its room at once and then fades the content in")
  func fadesIn() {
    var shift = SidebarShift(.hidden)
    #expect(!shift.showsContent)
    let change = shift.begin(.shown, slides: false)
    #expect(change.way == .fadeIn)
    shift.settle(change)
    #expect(shift.drawn == .shown)
    #expect(shift.rested == .shown)
    #expect(!shift.showsContent)
    shift.fadeIn()
    #expect(shift.showsContent)
  }

  @Test("a fade out a newer change interrupts takes no room once it is over")
  func interruptedFade() {
    var shift = SidebarShift(.shown)
    let hiding = shift.begin(.hidden, slides: false)
    shift.fadeOut()
    let showing = shift.begin(.shown, slides: false)
    shift.settle(showing)
    shift.fadeIn()
    shift.settle(hiding)
    #expect(shift.drawn == .shown)
    #expect(shift.rested == .shown)
    #expect(shift.showsContent)
  }
}
