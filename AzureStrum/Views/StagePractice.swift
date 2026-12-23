import SwiftUI

struct Stage: View {
    @EnvironmentObject var studio: Studio
    let navigate: (Route) -> Void
    @State private var selection: UUID?
    var selected: Pattern? { studio.ledger.patterns.first { $0.id == selection } }
    var body: some View {
        Paper {
            HStack(alignment: .top) {
                Headline(kicker: "01 / Studio", title: "Find the beat.", detail: "A little better with every bar.")
                Spacer(minLength: 8)
                Button { navigate(.settings) } label: {
                    Image(systemName:"gearshape").font(.title2.weight(.bold)).frame(width:48,height:48)
                        .background(.white,in:.circle)
                }.accessibilityLabel("Settings").buttonStyle(.plain)
            }
            VStack(alignment:.leading,spacing:18) {
                HStack {
                    Text("LIVE / PRACTICE").font(.caption.monospaced().weight(.heavy)).tracking(2)
                    Spacer(); Circle().fill(Palette.coral).frame(width:12,height:12).accessibilityHidden(true)
                }
                if let selected {
                    Text(selected.name).font(.title.weight(.bold))
                    Text("\(selected.bpm) BPM  ·  \(selected.meter)/4").font(.headline.monospacedDigit())
                    BeatGrid(strokes:selected.strokes)
                } else {
                    TempoControl(bpm:$studio.bpm).padding(12).background(.white,in:.rect(cornerRadius:12)).foregroundStyle(Palette.ink)
                    MeterControl(meter:$studio.meter).padding(8).background(.white,in:.rect(cornerRadius:10))
                }
                Menu {
                    Button("Free practice") { selection = nil }
                    ForEach(studio.ledger.patterns) { pattern in
                        Button(pattern.name) { selection = pattern.id }
                    }
                } label: {
                    HStack {
                        Text(selected?.name ?? "Free practice").font(.headline).lineLimit(2)
                        Spacer(); Image(systemName:"chevron.up.chevron.down")
                    }.padding(12).foregroundStyle(.white).overlay(RoundedRectangle(cornerRadius:10).strokeBorder(.white.opacity(0.6)))
                }.accessibilityLabel("Choose practice pattern")
                Button { navigate(.practice(selected?.id)) } label: {
                    Label("Open practice", systemImage:"play.fill")
                        .font(.headline).foregroundStyle(Palette.ink).frame(maxWidth:.infinity,minHeight:54)
                        .background(Palette.coral,in:.rect(cornerRadius:12))
                }.buttonStyle(.plain)
            }.padding(18).foregroundStyle(.white).background(Palette.cobalt,in:.rect(cornerRadius:22))
            HStack(spacing:12) {
                StatTile(value:"\(studio.ledger.sessions.count)",caption:"Takes recorded")
                StatTile(value:ms(RhythmMath.meanAbsolute(studio.ledger.sessions.flatMap(\.offsets))),caption:"Mean timing error")
            }
            if let latest = studio.ledger.sessions.first {
                Button { navigate(.session(latest.id)) } label: {
                    SheetCard {
                        Text("LAST TAKE").font(.caption.monospaced().weight(.heavy))
                        Text(latest.pattern).font(.title3.weight(.heavy))
                        Text("\(latest.offsets.count) taps  •  \(ms(latest.meanError))")
                    }
                }.buttonStyle(.plain)
            } else { EmptyPanel(icon:"waveform.path",title:"Your first take awaits",description:"Complete a tap practice and see a real timing score here.") }
        }
    }
}
struct StatTile: View {
    let value: String
    let caption: String
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Text(value).font(.system(.title3,design:.monospaced,weight:.heavy)).foregroundStyle(Palette.cobalt)
            Text(caption).font(.caption).fixedSize(horizontal:false,vertical:true)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(12)
            .background(.white,in:.rect(cornerRadius:12))
    }
}
struct Practice: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var scene
    @StateObject private var clock: PracticeClock
    @State private var discard = false
    @State private var started = false
    init(pattern: Pattern) { _clock = StateObject(wrappedValue:PracticeClock(pattern:pattern)) }
    var body: some View {
        Paper {
            Headline(kicker:"02 / Live take",title:clock.pattern.name,detail:"Listen to the click. Tap as close to each beat as you can.")
            VStack(spacing:18) {
                HStack {
                    Text("\(clock.pattern.bpm) BPM").font(.headline.monospaced())
                    Spacer(); Text(duration(clock.elapsed)).font(.headline.monospacedDigit()).accessibilityLabel("Elapsed \(duration(clock.elapsed))")
                }
                BeatGrid(strokes:clock.pattern.strokes, active:clock.beat)
                Text(clock.beat == -1 ? (clock.running ? "Get ready…" : "Waiting") : "BEAT \(clock.beat+1) OF \(clock.pattern.meter)")
                    .font(.caption.monospaced().weight(.heavy))
                    .accessibilityIdentifier("beatIndicator")
                Button {
                    if !started { started = true; clock.start(sound:studio.sound) }
                    else { clock.tap(haptics:studio.haptics) }
                } label: {
                    VStack(spacing:6) {
                        Image(systemName:started ? "hand.tap.fill" : "play.fill").font(.title)
                        Text(started ? "TAP THE BEAT" : "START CLICK").font(.headline.weight(.heavy))
                    }.frame(maxWidth:.infinity,minHeight:108).foregroundStyle(Palette.ink)
                        .background(Palette.coral,in:.rect(cornerRadius:18))
                }.buttonStyle(.plain).disabled(started && !clock.running)
                    .accessibilityLabel(started ? "Tap the beat" : "Start click")
            }.foregroundStyle(.white).padding(18).background(Palette.cobalt,in:.rect(cornerRadius:20))
            if let message = clock.problem { Text(message).font(.caption).foregroundStyle(Palette.ink) }
            HStack(spacing:10) {
                StatTile(value:"\(clock.offsets.count)",caption:"Taps")
                StatTile(value:ms(RhythmMath.meanAbsolute(clock.offsets)),caption:"Mean absolute error")
            }
            if let last = clock.offsets.last {
                SheetCard { Text("LAST TAP").font(.caption.monospaced().weight(.heavy)); Text(abs(last)<0.5 ? "On the beat" : "\(ms(abs(last))) \(last < 0 ? "early" : "late")").font(.title2.weight(.heavy)) }
            }
            Button("Save take") {
                clock.stop()
                if studio.record(clock.snapshot()) { dismiss() }
            }.buttonStyle(Press()).disabled(clock.offsets.isEmpty).opacity(clock.offsets.isEmpty ? 0.5 : 1)
            Button("Cancel practice",role:.destructive) { if started { discard = true } else { dismiss() } }
                .frame(maxWidth:.infinity,minHeight:48)
        }.navigationTitle("Practice").navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(started)
            .confirmationDialog("Discard this take?",isPresented:$discard,titleVisibility:.visible) {
                Button("Discard take",role:.destructive) { clock.stop(); dismiss() }
                Button("Keep practicing",role:.cancel) {}
            }
            .onDisappear { clock.stop() }
            .onChange(of:scene) { _, value in if value != .active { clock.stop() } }
    }
}
#Preview { Stage {_ in}.environmentObject(Studio()) }
#Preview { NavigationStack { Practice(pattern:.free(bpm:100,meter:4)) }.environmentObject(Studio()) }
