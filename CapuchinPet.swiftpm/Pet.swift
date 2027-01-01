import Foundation

struct Pet: Codable {
    var food = 80.0
    var fun = 80.0
    var energy = 80.0
    var clean = 80.0
    var xp = 0
    var asleep = false
    var lastUpdate = Date()
    var nextVideo = Date().addingTimeInterval(Pet.videoInterval)

    static let videoInterval: TimeInterval = 5 * 60

    var level: Int { 1 + xp / 100 }

    var stage: String {
        switch level {
        case 1...2: return "Baby"
        case 3...5: return "Kid"
        case 6...9: return "Teen"
        default: return "Legend"
        }
    }

    /// He grows as he levels up.
    var size: Double { min(1.0, 0.65 + Double(level - 1) * 0.05) }

    var mood: String {
        if asleep { return "Zzz..." }
        if food < 25 { return "I'm hungry!" }
        if energy < 25 { return "So sleepy..." }
        if clean < 25 { return "I stink." }
        if fun < 25 { return "I'm bored!" }
        return "Ooh ooh ah ah!"
    }

    /// Applies the time that has passed, including time the app was closed.
    mutating func update(now: Date = Date()) {
        let minutes = max(0, now.timeIntervalSince(lastUpdate) / 60)
        lastUpdate = now
        food = clamp(food - minutes * 0.8)
        fun = clamp(fun - minutes * 1.0)
        clean = clamp(clean - minutes * 0.5)
        energy = clamp(energy + minutes * (asleep ? 8.0 : -0.6))
        if asleep && energy >= 100 { asleep = false }
    }

    mutating func feed() {
        guard !asleep, food < 95 else { return }
        food = clamp(food + 20)
        clean = clamp(clean - 4)
        xp += 10
    }

    mutating func play() {
        guard !asleep, energy >= 10, fun < 95 else { return }
        fun = clamp(fun + 18)
        energy = clamp(energy - 8)
        xp += 12
    }

    mutating func wash() {
        guard !asleep, clean < 95 else { return }
        clean = clamp(clean + 35)
        xp += 8
    }

    private func clamp(_ v: Double) -> Double { min(100, max(0, v)) }

    // MARK: - Saving

    static func load() -> Pet {
        guard let data = UserDefaults.standard.data(forKey: "pet"),
              let pet = try? JSONDecoder().decode(Pet.self, from: data)
        else { return Pet() }
        return pet
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "pet")
        }
    }
}
