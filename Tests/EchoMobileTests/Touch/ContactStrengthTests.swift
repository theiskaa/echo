import Testing

@testable import EchoMobile

struct ContactStrengthTests {
  @Test("a finger's press, its ring and its trail are each stronger where Increase Contrast asks, in light and dark")
  func strongerWithIncreaseContrast() {
    for dark in [false, true] {
      let plain = ContactStrength(dark: dark, strong: false)
      let strong = ContactStrength(dark: dark, strong: true)
      #expect(strong.fill > plain.fill)
      #expect(strong.ring > plain.ring)
      #expect(strong.trail > plain.trail)
    }
  }

  @Test("a press's crisp ring stands out more than its flat fill, so its edge reads against the pad's plain surface")
  func ringOverFill() {
    for dark in [false, true] {
      for strong in [false, true] {
        let strength = ContactStrength(dark: dark, strong: strong)
        #expect(strength.ring > strength.fill)
      }
    }
  }

  @Test("a press is stronger on the dark pad, where light ink shows less against its face")
  func strongerInDark() {
    #expect(ContactStrength(dark: true, strong: false).fill > ContactStrength(dark: false, strong: false).fill)
  }
}
