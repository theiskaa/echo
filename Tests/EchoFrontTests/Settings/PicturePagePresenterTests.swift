import EchoModel
import Testing

@testable import EchoFront

struct PicturePagePresenterTests {
  private let stats = SwitchRowState(title: "Show Stats", detail: nil, isOn: false)
  private let energy = SwitchRowState(title: "Save Energy", detail: "Automatically", isOn: true)

  @Test("the page has a row for each control the front end has, and none for a control it lacks")
  func controls() {
    let both = PicturePagePresenter.page(stats: ("While you watch", stats), saveEnergy: (energy, "Saves"))
    #expect(
      both == PicturePageState(title: "While you watch", showStats: stats, saveEnergy: energy, saveEnergyNote: "Saves")
    )
    let statsOnly = PicturePagePresenter.page(stats: ("While you watch", stats), saveEnergy: nil)
    #expect(statsOnly == PicturePageState(title: "While you watch", showStats: stats))
    let energyOnly = PicturePagePresenter.page(stats: nil, saveEnergy: (energy, "Saves"))
    #expect(energyOnly == PicturePageState(title: nil, showStats: nil, saveEnergy: energy, saveEnergyNote: "Saves"))
    let neither = PicturePagePresenter.page(stats: nil, saveEnergy: nil)
    #expect(neither == PicturePageState(title: nil, showStats: nil))
  }
}
