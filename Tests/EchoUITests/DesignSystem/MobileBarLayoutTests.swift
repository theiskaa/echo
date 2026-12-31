import CoreGraphics
import Testing

@testable import EchoUI

struct MobileBarLayoutTests {
  @Test("Disconnect is the close mark in a glass of its own beside the Mac's controls, on every width")
  func leaveApart() {
    #expect(MobileBarLayout.leaveSymbol == "xmark")
    for width: CGFloat in [375, 402, 678, 1180] {
      for oneColumn in [true, false] {
        #expect(MobileBarLayout(width: width, oneColumn: oneColumn, controls: true).leaveApart)
      }
    }
  }

  @Test("with no controls beside it, Disconnect needs no gap of its own")
  func leaveAlone() {
    #expect(!MobileBarLayout(width: 402, oneColumn: true, controls: false).leaveApart)
  }

  @Test("a bar beside the list, on an upright iPad or on a Duo open has the middle width, the name over the state")
  func middle() {
    for width: CGFloat in [500, 744, 820, 860, 951, ViewerLayout.middleBar - 1] {
      let layout = MobileBarLayout(width: width, oneColumn: false, controls: true)
      #expect(layout.middle)
      #expect(layout.stacked)
      #expect(layout.modeSwitch == .segments)
    }
  }

  @Test("Watch and Control show their words on every iPad upright or wider, and their symbols in a narrower window")
  func words() {
    let widths: [CGFloat] = [500, 743, 744, 820, 1180]
    let icons = widths.map { MobileBarLayout(width: $0, oneColumn: false, controls: true).iconsOnly }
    #expect(icons == [true, true, false, false, false])
  }

  @Test("the display's button says its name only on a bar wider than the middle")
  func namesDisplay() {
    let widths: [CGFloat] = [500, ViewerLayout.middleBar - 1, ViewerLayout.middleBar, 1180]
    let names = widths.map { MobileBarLayout(width: $0, oneColumn: false, controls: true).namesDisplay }
    #expect(names == [false, false, true, true])
  }

  @Test("a folded Duo's clock takes its room from the bar, which then has none for a third button in larger text")
  func clock() {
    let clear = MobileBarLayout(width: 466, oneColumn: true, controls: true, at: .xLarge)
    let clock = MobileBarLayout(width: 466, end: 383, oneColumn: true, controls: true, at: .xLarge)
    #expect(clear.modeSwitch == .button)
    #expect(clock.modeSwitch == .menu)
  }

  @Test("a bar as wide as an iPad held sideways has its whole width, the name beside the state")
  func wide() {
    for width: CGFloat in [ViewerLayout.middleBar, 1180, 1366] {
      let layout = MobileBarLayout(width: width, oneColumn: false, controls: true)
      #expect(!layout.middle)
      #expect(!layout.stacked)
    }
  }

  @Test("a bar one column wide is never the middle width, and stacks its words however narrow it is")
  func oneColumn() {
    #expect(!MobileBarLayout(width: 402, oneColumn: true, controls: true).middle)
    #expect(MobileBarLayout(width: 402, oneColumn: true, controls: true).stacked)
    #expect(MobileBarLayout(width: 320, oneColumn: true, controls: true).stacked)
  }

  @Test("one column wide the menu has the displays and the name its line to itself, and on no wider bar")
  func narrow() {
    for width: CGFloat in [320, 375, 440] {
      let layout = MobileBarLayout(width: width, oneColumn: true, controls: true)
      #expect(layout.modeSwitch.displaysInMenu)
      #expect(layout.isNarrow)
    }
    for width: CGFloat in [500, 820, 1180] {
      let layout = MobileBarLayout(width: width, oneColumn: false, controls: true)
      #expect(!layout.modeSwitch.displaysInMenu)
      #expect(!layout.isNarrow)
    }
  }
}
