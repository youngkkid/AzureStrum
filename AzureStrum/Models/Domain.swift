import Foundation

enum Stroke: String, Codable, CaseIterable, Identifiable {
    case down, up, rest
    var id: String { rawValue }
    var label: String { switch self { case .down: "Down"; case .up: "Up"; case .rest: "Rest" } }
    var symbol: String { switch self { case .down: "arrow.down"; case .up: "arrow.up"; case .rest: "minus" } }
    var next: Stroke { switch self { case .down: .up; case .up: .rest; case .rest: .down } }
}
struct Pattern: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var bpm: Int
    var meter: Int
    var strokes: [Stroke]
    mutating func changeMeter(_ value: Int) {
        guard [2,3,4,6].contains(value) else { return }
        meter = value
        strokes = Array(strokes.prefix(value))
        strokes += Array(repeating: .down, count: value - strokes.count)
    }
    var error: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a pattern name." }
        if name.count > 60 { return "Use 60 characters or fewer." }
        if !(40...220).contains(bpm) { return "Choose 40–220 BPM." }
        if ![2,3,4,6].contains(meter) || strokes.count != meter { return "Choose a valid meter." }
        return nil
    }
    static func free(bpm: Int, meter: Int) -> Self {
        .init(name: "Free practice", bpm: bpm, meter: meter, strokes: Array(repeating: .down, count: meter))
    }
}
struct PracticeSession: Codable, Identifiable, Equatable {
    var id = UUID()
    let date: Date
    let pattern: String
    let bpm: Int
    let meter: Int
    let seconds: Double
    let offsets: [Double]
    var notes: String = ""
    var meanError: Double? { RhythmMath.meanAbsolute(offsets) }
}
enum RhythmMath {
    static func offset(elapsed: Double, bpm: Int) -> Double {
        guard (40...220).contains(bpm), elapsed.isFinite, elapsed >= 0 else { return 0 }
        let interval = 60.0 / Double(bpm)
        return (elapsed - (elapsed / interval).rounded() * interval) * 1000
    }
    static func meanAbsolute(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.map { abs($0) }.reduce(0,+) / Double(values.count)
    }
    // Shared 200 ms scale: 0 ms = zero height, ±200 ms = 40 pt.
    static func traceHeight(_ offset: Double) -> Double {
        guard offset.isFinite else { return 0 }
        return min(40, abs(offset) / 5)
    }
    // SwiftUI Y increases downward: late taps rise and early taps descend.
    static func traceCenter(_ offset: Double) -> Double {
        let h = traceHeight(offset)
        return offset < 0 ? h / 2 : -h / 2
    }
    static func beats(elapsed: Double, bpm: Int, meter: Int) -> Int {
        guard elapsed >= 0, bpm > 0, meter > 0 else { return -1 }
        return Int(elapsed * Double(bpm) / 60) % meter
    }
}
enum Achievement: String, CaseIterable, Codable, Identifiable {
    case first, pocket, three, long
    var id: String { rawValue }
    var title: String { switch self { case .first: "First Take"; case .pocket: "In the Pocket"; case .three: "Triple Track"; case .long: "Long Groove" } }
    var description: String { switch self {
    case .first: "Record your first practice."
    case .pocket: "8 taps in one take, averaging 70 ms or less."
    case .three: "Save three practice sessions."
    case .long: "Accumulate one minute of practice."
    } }
    var symbol: String { switch self { case .first: "play.fill"; case .pocket: "scope"; case .three: "square.stack.3d.up.fill"; case .long: "waveform.path" } }
    func progress(_ sessions: [PracticeSession]) -> Double {
        switch self {
        case .first: min(1, Double(sessions.count))
        case .three: min(1, Double(sessions.count)/3)
        case .long: min(1, sessions.map(\.seconds).reduce(0,+)/60)
        case .pocket:
            sessions.contains { $0.offsets.count >= 8 && ($0.meanError ?? .infinity) <= 70 } ? 1 : 0
        }
    }
}
struct Ledger: Codable, Equatable {
    var patterns: [Pattern] = []
    var sessions: [PracticeSession] = []
    var unlocked: Set<Achievement> = []
    mutating func refreshAchievements() {
        for badge in Achievement.allCases where badge.progress(sessions) >= 1 { unlocked.insert(badge) }
    }
}
