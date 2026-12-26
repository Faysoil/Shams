import SwiftUI
import WidgetKit

/// La question sous l'heure. iOS choisit la couleur, blanche par défaut.
struct VueShams: View {
  let question: Question

  var body: some View {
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
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}
