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
    #expect(Planning.creneau(date(25, 14, 27), fuseau: paris) == 62437)
    #expect(Planning.creneau(date(25, 5, 59), fuseau: paris) == 62435)
    #expect((62435...62437).map(Planning.heure) == [22, 6, 14])
    #expect(Planning.debutCreneau(62435, fuseau: paris) == date(24, 22))
    #expect(Planning.debutCreneau(62436, fuseau: paris) == date(25, 6))
    #expect(Planning.debutCreneau(62437, fuseau: paris) == date(25, 14))
  }

  @Test func memeOrdreQueLApp() {
    let suite = (62437..<62457).map { Planning.id(creneau: $0, ids: Array(1...10)) }
    #expect(suite == [2, 8, 5, 3, 9, 2, 8, 10, 7, 6, 5, 1, 4, 9, 2, 1, 5, 6, 4, 3])
  }

  /// Vérifie que Hook.json se lit et enregistre une image du widget de chaque question.
  @MainActor @Test func imagesDuWidget() throws {
    let hooks = Bundle.main.bundleURL
      .appendingPathComponent("Frameworks/App.framework/flutter_assets/assets/Hook.json")
    let questions = try JSONDecoder().decode([Question].self, from: Data(contentsOf: hooks))
    #expect(!questions.isEmpty)
    for question in questions {
      try enregistrer(VueShams(question: question), "widget-\(question.id)")
    }
    try enregistrer(VueShams(question: questions[0], prochaine: 22), "widget-vu")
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
