import SwiftUI
import WidgetKit

/// La question sous l'heure. iOS choisit la couleur, blanche par défaut.
struct VueShams: View {
  let question: Question
  /// Une app ne peut pas retirer son widget : une fois la réponse vue, il annonce
  /// seulement l'heure de la question suivante.
  var prochaine: Int? = nil

  var body: some View {
    Group {
      if let prochaine {
        HStack(spacing: 5) {
          Image(systemName: "sun.max.fill")
          Text("Prochaine question à \(prochaine) h").minimumScaleFactor(0.7)
        }
        .font(.system(size: 13, weight: .medium))
        .lineLimit(1)
        .opacity(0.7)
      } else {
        laQuestion
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private var laQuestion: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 4) {
        Image(systemName: "sun.max.fill")
        Text(question.reference).lineLimit(1)
      }
      .font(.system(size: 12, weight: .medium))
      .opacity(0.8)
      Text(question.hookCourt)
        .font(.system(size: 17, weight: .semibold, design: .serif))
        .lineLimit(2)
        .minimumScaleFactor(0.75)
        .widgetAccentable()
    }
  }
}
