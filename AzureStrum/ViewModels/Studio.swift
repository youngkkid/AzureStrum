import SwiftUI
import AVFoundation
import QuartzCore

@MainActor final class Studio: ObservableObject {
    @Published private(set) var ledger: Ledger = Ledger()
    @Published var failure: String?
    @Published var bpm: Int { didSet { defaults.set(bpm, forKey: "tempo") } }
    @Published var meter: Int { didSet { defaults.set(meter, forKey: "meter") } }
    @Published var sound: Bool { didSet { defaults.set(sound, forKey: "sound") } }
    @Published var haptics: Bool { didSet { defaults.set(haptics, forKey: "haptics") } }
    @Published var onboarded: Bool { didSet { defaults.set(onboarded, forKey: "onboarded") } }
    private let storage: LocalStorage
    private let defaults: UserDefaults
    private var storageHealthy = true

    init(storage: LocalStorage = .standard, defaults: UserDefaults = .standard) {
        self.storage = storage
        self.defaults = defaults
        let t = defaults.integer(forKey: "tempo")
        bpm = (40...220).contains(t) ? t : 100
        let m = defaults.integer(forKey: "meter")
        meter = [2,3,4,6].contains(m) ? m : 4
        sound = defaults.object(forKey: "sound") as? Bool ?? true
        haptics = defaults.object(forKey: "haptics") as? Bool ?? true
        onboarded = defaults.bool(forKey: "onboarded")
        do { ledger = try storage.load() } catch {
            storageHealthy = false
            failure = "Unable to read saved practice. Your existing file was left unchanged."
        }
    }
    @discardableResult func mutate(_ body: (inout Ledger) -> Void) -> Bool {
        guard storageHealthy else { failure = "Storage is unavailable. Relaunch before trying again."; return false }
        var next = ledger; body(&next); next.refreshAchievements()
        do { try storage.save(next); ledger = next; return true }
        catch { failure = "Could not save your changes. Please try again."; return false }
    }
    func save(_ pattern: Pattern) -> Bool {
        guard pattern.error == nil else { failure = pattern.error; return false }
        var cleaned = pattern; cleaned.name = cleaned.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return mutate { list in
            if let i = list.patterns.firstIndex(where: { $0.id == cleaned.id }) { list.patterns[i] = cleaned }
            else { list.patterns.append(cleaned) }
        }
    }
    func removePattern(_ id: UUID) -> Bool { mutate { $0.patterns.removeAll { $0.id == id } } }
    func record(_ session: PracticeSession) -> Bool {
        guard !session.offsets.isEmpty, session.seconds >= 0, session.seconds.isFinite, session.offsets.allSatisfy(\.isFinite) else { failure = "Record at least one tap."; return false }
        return mutate { $0.sessions.insert(session, at: 0) }
    }
    func saveNotes(_ notes: String, for id: UUID) -> Bool {
        guard notes.count <= 1000 else { failure = "Notes must be 1,000 characters or fewer."; return false }
        return mutate { list in if let i = list.sessions.firstIndex(where: { $0.id == id }) { list.sessions[i].notes = notes } }
    }
    func removeSession(_ id: UUID) -> Bool { mutate { $0.sessions.removeAll { $0.id == id } } }
    #if DEBUG
    func loadExamples() {
        _ = mutate {
            $0.patterns.append(.init(name: "Folk shuffle", bpm: 88, meter: 3, strokes: [.down,.up,.down]))
        }
        onboarded = true
    }
    #endif
}

@MainActor final class PracticeClock: ObservableObject {
    @Published private(set) var running = false
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var beat = -1
    @Published private(set) var offsets: [Double] = []
    @Published private(set) var problem: String?
    let pattern: Pattern
    private var origin: CFTimeInterval = 0
    private var timer: Timer?
    private var audio: AVAudioPlayer?
    init(pattern: Pattern) { self.pattern = pattern }

    func start(sound: Bool) {
        guard !running else { return }
        offsets = []; elapsed = 0; beat = -1; problem = nil
        var delay = 0.12
        if sound {
            do {
                try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
                let p = try AVAudioPlayer(data: Self.clickWave(bpm: pattern.bpm, meter: pattern.meter))
                p.numberOfLoops = -1
                guard p.prepareToPlay() else { throw PlaybackError.unavailable }
                delay = 0.18
                origin = CACurrentMediaTime() + delay
                guard p.play(atTime: p.deviceCurrentTime + delay) else { throw PlaybackError.unavailable }
                audio = p
            } catch {
                audio = nil; problem = "Sound unavailable. Visual timing remains active."
                origin = CACurrentMediaTime() + delay
            }
        } else { origin = CACurrentMediaTime() + delay }
        running = true
        let ticker = Timer(timeInterval: 1.0/60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        timer = ticker
        RunLoop.main.add(ticker, forMode: .common)
    }
    private func tick() {
        guard running else { return }
        let value = CACurrentMediaTime() - origin
        elapsed = max(0, value)
        beat = RhythmMath.beats(elapsed: value, bpm: pattern.bpm, meter: pattern.meter)
    }
    func tap(haptics: Bool) {
        guard running else { return }
        let now = CACurrentMediaTime() - origin
        guard now >= 0 else { return }
        offsets.append(RhythmMath.offset(elapsed: now, bpm: pattern.bpm))
        if haptics { UISelectionFeedbackGenerator().selectionChanged() }
    }
    func stop() {
        tick(); running = false; timer?.invalidate(); timer = nil; audio?.stop(); audio = nil
    }
    func snapshot() -> PracticeSession {
        .init(date: Date(), pattern: pattern.name, bpm: pattern.bpm, meter: pattern.meter, seconds: elapsed, offsets: offsets)
    }
    private enum PlaybackError: Error { case unavailable }
    // Exact bar duration is rounded to nearest sample, <= one sample/bar error.
    static func clickWave(bpm: Int, meter: Int) -> Data {
        let rate = 44100
        let frames = Int((Double(rate)*60/Double(bpm)*Double(meter)).rounded())
        var samples = [Int16](repeating: 0, count: frames)
        for beat in 0..<meter {
            let start = Int((Double(beat)*Double(rate)*60/Double(bpm)).rounded())
            for i in 0..<min(1500, frames-start) {
                let decay = exp(-Double(i)/300)
                let freq = beat == 0 ? 1500.0 : 950.0
                samples[start+i] = Int16(sin(Double(i)*freq*2*Double.pi/Double(rate))*decay*18000)
            }
        }
        var data = Data()
        func ascii(_ s: String) { data.append(contentsOf: s.utf8) }
        func u32(_ n: UInt32) { var v = n.littleEndian; withUnsafeBytes(of: &v) { data.append(contentsOf: $0) } }
        func u16(_ n: UInt16) { var v = n.littleEndian; withUnsafeBytes(of: &v) { data.append(contentsOf: $0) } }
        ascii("RIFF"); u32(UInt32(36+frames*2)); ascii("WAVE"); ascii("fmt "); u32(16)
        u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate*2)); u16(2); u16(16)
        ascii("data"); u32(UInt32(frames*2))
        samples.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}
