import SwiftUI
import WidgetKit

struct Entree: TimelineEntry {
  let date: Date
  let question: Question
}

struct Fournisseur: TimelineProvider {
  /// Une semaine d'avance. iOS redemande la suite tout seul.
  private static let avance = 21

  private static let questions: [Question] = {
    guard let url = Bundle.main.url(forResource: "Hook", withExtension: "json"),
      let donnees = try? Data(contentsOf: url)
    else { return [] }
    return (try? JSONDecoder().decode([Question].self, from: donnees)) ?? []
  }()

  private func entree(_ creneau: Int) -> Entree {
    let toutes = Self.questions
    let date = Planning.debutCreneau(creneau)
    guard !toutes.isEmpty else {
      return Entree(
        date: date,
        question: Question(id: 0, hookCourt: "Ouvre Shams", sourate: "Shams", versets: ""))
    }
    let id = Planning.id(creneau: creneau, ids: toutes.map { $0.id })
    return Entree(date: date, question: toutes.first { $0.id == id }!)
  }

  func placeholder(in context: Context) -> Entree {
    entree(Planning.creneau(Date()))
  }

  func getSnapshot(in context: Context, completion: @escaping (Entree) -> Void) {
    completion(entree(Planning.creneau(Date())))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entree>) -> Void) {
    let n = Planning.creneau(Date())
    completion(Timeline(entries: (n..<n + Self.avance).map(entree), policy: .atEnd))
  }
}

@main
struct ShamsWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ShamsWidget", provider: Fournisseur()) { entree in
      if #available(iOS 17.0, *) {
        VueShams(question: entree.question).containerBackground(.clear, for: .widget)
      } else {
        VueShams(question: entree.question)
      }
    }
    .configurationDisplayName("Shams")
    .description("La question du moment, sous l'heure.")
    .supportedFamilies([.accessoryRectangular])
  }
}
