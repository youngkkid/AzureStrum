import SwiftUI

enum Palette {
    static let cream = Color(red: 0.976, green: 0.957, blue: 0.910)
    static let cobalt = Color(red: 0.094, green: 0.235, blue: 0.81)
    static let ink = Color(red: 0.078, green: 0.137, blue: 0.329)
    static let coral = Color(red: 1, green: 0.47, blue: 0.353)
    static let line = Color(red: 0.77, green: 0.79, blue: 0.85)
}
struct Paper<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content }
                .padding(20).frame(maxWidth: 680).frame(maxWidth: .infinity, alignment: .top)
        }.background(Palette.cream.ignoresSafeArea())
            .foregroundStyle(Palette.ink)
            .scrollDismissesKeyboard(.interactively)
    }
}
struct Headline: View {
    let kicker: String
    let title: String
    let detail: String
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(kicker.uppercased()).font(.caption.monospaced().weight(.heavy)).tracking(2).foregroundStyle(Palette.cobalt)
            Text(title).font(.system(.largeTitle, design: .rounded, weight: .heavy)).accessibilityAddTraits(.isHeader)
            Text(detail).font(.subheadline).foregroundStyle(Palette.ink.opacity(0.83))
        }
    }
}
struct Press: ButtonStyle {
    var tone: Color = Palette.cobalt
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold)).foregroundStyle(.white)
            .padding(.vertical, 15).padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(tone.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(.rect(cornerRadius: 12))
    }
}
struct SheetCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.80))
            .overlay(alignment: .topLeading) { Capsule().fill(Palette.cobalt).frame(width: 26,height: 4).padding(.top, 10).padding(.leading, 16).accessibilityHidden(true) }
            .clipShape(.rect(cornerRadius: 12))
    }
}
struct EmptyPanel: View {
    let icon: String
    let title: String
    let description: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.system(size: 36, weight: .medium)).foregroundStyle(Palette.cobalt).accessibilityHidden(true)
            Text(title).font(.title2.weight(.heavy))
            Text(description).font(.body)
        }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.line, style: StrokeStyle(lineWidth: 1,dash:[5,5])))
    }
}
struct BeatGrid: View {
    let strokes: [Stroke]
    var active: Int = -1
    var editable = false
    var select: (Int) -> Void = { _ in }
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 34), spacing: 6), count: min(strokes.count, 6)), spacing: 8) {
            ForEach(strokes.indices, id: \.self) { index in
                if editable {
                    Button { select(index) } label: { cell(index) }
                    .buttonStyle(.plain).accessibilityLabel("Beat \(index+1), \(strokes[index].label)").accessibilityHint("Cycle down, up and rest")
                } else { cell(index).accessibilityLabel("Beat \(index+1), \(strokes[index].label)") }
            }
        }
    }
    private func cell(_ index: Int) -> some View {
        VStack(spacing: 6) {
            Text("\(index+1)").font(.caption.monospacedDigit())
            Image(systemName: strokes[index].symbol).font(.headline.weight(.heavy))
                .frame(minHeight: 22)
        }.frame(maxWidth: .infinity, minHeight: 68).padding(.vertical, 4)
            .foregroundStyle(active == index ? Palette.ink : Palette.cobalt)
            .background(active == index ? Palette.coral : Palette.cream)
            .clipShape(.rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(active == index ? Palette.ink : Palette.line, lineWidth: active == index ? 2 : 1))
    }
}
struct TempoControl: View {
    @Binding var bpm: Int
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { bpm = max(40, bpm - 1) } label: { Image(systemName: "minus").frame(width: 46,height: 46).background(Palette.cream, in: .circle) }.accessibilityLabel("Decrease BPM")
                Spacer()
                VStack(spacing: 0) {
                    Text("\(bpm)").font(.system(.largeTitle, design: .monospaced, weight: .heavy)).monospacedDigit().accessibilityIdentifier("tempoValue")
                    Text("BPM").font(.caption.weight(.bold)).tracking(2)
                }
                Spacer()
                Button { bpm = min(220, bpm + 1) } label: { Image(systemName: "plus").frame(width: 46,height: 46).background(Palette.cream, in: .circle) }.accessibilityLabel("Increase BPM")
            }.buttonStyle(.plain)
            Slider(value: Binding(get: { Double(bpm) }, set: { bpm = Int($0.rounded()) }), in: 40...220, step: 1)
                .tint(Palette.cobalt).accessibilityLabel("Tempo")
        }
    }
}
struct MeterControl: View {
    @Binding var meter: Int
    var body: some View {
        Picker("Beats per bar", selection: $meter) {
            ForEach([2,3,4,6], id: \.self) { Text("\($0)/4").tag($0) }
        }.pickerStyle(.segmented)
    }
}
func ms(_ value: Double?) -> String {
    guard let value else { return "—" }
    return String(format:"%.1f ms", locale: Locale(identifier: "en_US"), value)
}
func duration(_ seconds: Double) -> String {
    let s = max(0, Int(seconds))
    return String(format:"%d:%02d", locale: Locale(identifier:"en_US"), s/60,s%60)
}
#Preview { Paper { Headline(kicker: "A", title: "Rhythm", detail: "The beat"); BeatGrid(strokes: [.down,.up,.rest], active: 1) } }
