import Foundation

/// Ce que le widget lit dans Hook.json.
struct Question: Decodable {
  let id: Int
  let hookCourt: String
  let sourate: String
  let versets: String

  enum CodingKeys: String, CodingKey {
    case id
    case hookCourt = "hook_court"
    case sourate
    case versets
  }

  var reference: String {
    "\(sourate) · \(versets.replacingOccurrences(of: "-", with: "–"))"
  }
}

/// Même calcul que `lib/planning.dart` : il faut toujours les changer ensemble.
enum Planning {
  /// À 6 h, 9 h, 12 h, 15 h, 18 h et 21 h.
  static let parJour = 6

  static func creneau(_ date: Date, fuseau: TimeZone = .current) -> Int {
    let c = calendrier(fuseau).dateComponents([.year, .month, .day, .hour], from: date)
    let minuit = calendrier(utc).date(
      from: DateComponents(year: c.year, month: c.month, day: c.day))!
    let jour = Int((minuit.timeIntervalSince1970 / 86_400).rounded())
    // Avant 6 h, on est encore dans le créneau de 21 h de la veille.
    let heure = c.hour!
    return jour * parJour + (heure < 6 ? -1 : (heure - 6) / 3)
  }

  static func debutCreneau(_ n: Int, fuseau: TimeZone = .current) -> Date {
    let jour = Date(timeIntervalSince1970: Double(n / parJour) * 86_400)
    var c = calendrier(utc).dateComponents([.year, .month, .day], from: jour)
    c.hour = heure(n)
    return calendrier(fuseau).date(from: c)!
  }

  static func heure(_ n: Int) -> Int { 6 + (n % parJour) * 3 }

  /// L'id de la question du créneau `n`.
  static func id(creneau n: Int, ids: [Int]) -> Int {
    let tour = n / ids.count
    var ordre = melange(tour, ids)
    // Jamais deux fois la même question de suite entre deux tours.
    if ordre.count > 2 && ordre.first == melange(tour - 1, ids).last {
      ordre.swapAt(0, 1)
    }
    return ordre[n % ids.count]
  }

  private static func melange(_ tour: Int, _ ids: [Int]) -> [Int] {
    ids.map { (cle: cle(tour, $0), id: $0) }
      .sorted { ($0.cle, $0.id) < ($1.cle, $1.id) }
      .map { $0.id }
  }

  private static func cle(_ tour: Int, _ id: Int) -> UInt32 {
    var x =
      UInt32(truncatingIfNeeded: tour) &* 0x9E37_79B1
      &+ UInt32(truncatingIfNeeded: id) &* 0x85EB_CA77
    x = (x ^ (x >> 15)) &* 0x2C1B_3C6D
    x = (x ^ (x >> 12)) &* 0x297A_2D39
    return x ^ (x >> 15)
  }

  private static let utc = TimeZone(secondsFromGMT: 0)!

  /// Toujours grégorien, même si l'iPhone est réglé sur un autre calendrier.
  private static func calendrier(_ fuseau: TimeZone) -> Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = fuseau
    return c
  }
}
