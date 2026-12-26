import Foundation

/// Ce que l'app et le widget partagent, grâce au même App Group.
enum Partage {
  private static let donnees = UserDefaults(suiteName: "group.com.shams.shams")

  /// Le créneau de la dernière réponse vue dans l'app.
  static var vue: Int? {
    get { donnees?.object(forKey: "vue") as? Int }
    set { donnees?.set(newValue, forKey: "vue") }
  }
}
