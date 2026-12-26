import Foundation
import SwiftUI
import Testing

/// Mêmes valeurs que dans test/planning_test.dart.
struct RunnerTests {
  private let paris = TimeZone(identifier: "Europe/Paris")!

  private func date(_ jour: Int, _ heure: Int, _ minute: Int = 0) -> Date {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = paris
    return c.date(
      from: DateComponents(year: 2026, month: 12, day: jour, hour: heure, minute: minute))!
  }

  @Test func creneaux() {
    #expect(Planning.creneau(date(25, 14, 27), fuseau: paris) == 124874)
    #expect(Planning.creneau(date(25, 5, 59), fuseau: paris) == 124871)
    #expect((124871...124877).map(Planning.heure) == [21, 6, 9, 12, 15, 18, 21])
    #expect(Planning.debutCreneau(124871, fuseau: paris) == date(24, 21))
    #expect(Planning.debutCreneau(124872, fuseau: paris) == date(25, 6))
    #expect(Planning.debutCreneau(124874, fuseau: paris) == date(25, 12))
  }

  @Test func memeOrdreQueLApp() {
    let suite = (124874..<124894).map { Planning.id(creneau: $0, ids: Array(1...10)) }
    #expect(suite == [4, 9, 6, 1, 7, 10, 3, 2, 10, 5, 1, 4, 9, 6, 8, 7, 9, 5, 10, 7])
  }

  /// Vérifie que Hook.json se lit et enregistre des images du widget.
  @MainActor @Test func imagesDuWidget() throws {
    let hooks = Bundle.main.bundleURL
      .appendingPathComponent("Frameworks/App.framework/flutter_assets/assets/Hook.json")
    let questions = try JSONDecoder().decode([Question].self, from: Data(contentsOf: hooks))
    #expect(!questions.isEmpty)
    // Les plus longues : ce sont elles qui risquent d'être coupées.
    let longues = questions.sorted { $0.hookCourt.count > $1.hookCourt.count }.prefix(8)
    for question in questions.prefix(1) + longues {
      try enregistrer(VueShams(question: question), "widget-\(question.id)")
    }
    try enregistrer(VueShams(question: questions[0], prochaine: 21), "widget-vu")
  }

  @MainActor private func enregistrer(_ vue: VueShams, _ nom: String) throws {
    let rendu = ImageRenderer(
      content:
        vue
        .frame(width: 160, height: 72)
        .foregroundStyle(.white)
        .padding(12)
        .background(Color(red: 0.17, green: 0.11, blue: 0.13)))
    rendu.scale = 3
    let png = try #require(rendu.uiImage?.pngData())
    if let dossier = ProcessInfo.processInfo.environment["CAPTURES"] {
      try png.write(to: URL(fileURLWithPath: "\(dossier)/\(nom).png"))
    }
  }
}
