import Foundation

/// Odpowiedź endpointu /api/hello. Jednostka objętości wymaga potwierdzenia.
nonisolated struct HelloResponse: Decodable, Sendable {
    let donatedVolumeBlood: Double
    let firstNameVocative: String
    let text: String
}
