import SwiftUI

struct Journal: View {
    @EnvironmentObject var studio: Studio
    let navigate: (Route) -> Void
    var body: some View {
        Paper {
            Headline(kicker:"04 / Tape archive",title:"Every take.",detail:"Review your real practice results and add reflection notes.")
            if studio.ledger.sessions.isEmpty { EmptyPanel(icon:"book.closed",title:"Your tape is blank",description:"Record a take in the Stage to start your personal practice journal.") }
            ForEach(studio.ledger.sessions.sorted(by: {$0.date > $1.date})) { take in
                Button { navigate(.session(take.id)) } label: {
                    SheetCard {
                        HStack {
                            VStack(alignment:.leading,spacing:4) {
                                Text(take.pattern).font(.title2.weight(.heavy))
                                Text(take.date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(Locale(identifier:"en_US")))).font(.caption.monospaced())
                            }
                            Spacer(); Image(systemName:"arrow.up.right")
                        }
                        HStack {
                            Text("\(take.bpm) BPM")
                            Spacer(); Text(ms(take.meanError)).fontWeight(.heavy)
                        }.font(.subheadline.monospacedDigit())
                        if !take.notes.isEmpty { Text(take.notes).lineLimit(2).font(.footnote) }
                    }
                }.buttonStyle(.plain).accessibilityLabel("Take: \(take.pattern)")
            }
        }
    }
}
struct SessionDetail: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @FocusState private var notesFocus: Bool
    let id: UUID
    @State private var notes = ""
    @State private var original = ""
    @State private var delete = false
    @State private var discard = false
    var body: some View {
        Paper {
            if let take = studio.ledger.sessions.first(where:{$0.id == id}) {
                Headline(kicker:"Tape / Review",title:take.pattern,detail:take.date.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(Locale(identifier:"en_US"))))
                HStack { StatTile(value:ms(take.meanError),caption:"Mean absolute error"); StatTile(value:"\(take.offsets.count)",caption:"Taps") }
                HStack { StatTile(value:duration(take.seconds),caption:"Duration"); StatTile(value:"\(take.bpm)",caption:"BPM") }
                SheetCard {
                    Text("TIMING TRACE / LAST 24").font(.caption.monospaced().weight(.heavy))
                    if take.offsets.isEmpty { Text("No taps recorded.") } else {
                        let values = Array(take.offsets.suffix(24))
                        ZStack {
                            HStack(spacing: 3) {
                                ForEach(values.indices,id: \.self) { index in
                                    let value = values[index]
                                    Capsule()
                                        .fill(value < 0 ? Palette.coral : Palette.cobalt)
                                        .frame(height: RhythmMath.traceHeight(value))
                                        .offset(y: RhythmMath.traceCenter(value))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 90)
                                }
                            }
                            Rectangle().fill(Palette.line).frame(height: 1)
                        }.frame(height: 90)
                            .accessibilityLabel("Timing trace of the last \(min(24,take.offsets.count)) taps. Shared zero baseline; early below, late above. Scale 200 milliseconds each direction.")
                        Text("Coral: early  •  Blue: late").font(.caption)
                        Text("±200 ms scale · larger errors reach the edge.").font(.caption2)
                    }
                }
                SheetCard {
                    Text("SESSION NOTES").font(.caption.monospaced().weight(.heavy))
                    TextEditor(text:$notes).frame(minHeight:100).foregroundStyle(Palette.ink).focused($notesFocus)
                        .scrollContentBackground(.hidden).background(Palette.cream,in:.rect(cornerRadius:8))
                        .accessibilityLabel("Session notes")
                    if notesFocus { Button("Done typing") { notesFocus = false }.frame(minHeight: 44) }
                    Text("\(notes.count)/1000").font(.caption.monospacedDigit())
                    Button("Save notes",action:save).buttonStyle(Press()).disabled(notes == original)
                }
                Button("Delete take",role:.destructive) { delete = true }.frame(maxWidth:.infinity,minHeight:48)
            } else { EmptyPanel(icon:"book.closed",title:"Take unavailable",description:"This session was deleted.") }
        }.navigationTitle("Take details").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement:.topBarLeading){ Button("Back") { if notes != original { discard = true } else { dismiss() } } }
                ToolbarItem(placement:.topBarTrailing){ Button("Save",action:save).disabled(notes == original) }
            }
            .onAppear { notes = studio.ledger.sessions.first { $0.id == id }?.notes ?? ""; original = notes }
            .confirmationDialog("Delete this take?",isPresented:$delete,titleVisibility:.visible) { Button("Delete take",role:.destructive){ if studio.removeSession(id){dismiss()} }; Button("Cancel",role:.cancel){} }
            .confirmationDialog("Discard note changes?",isPresented:$discard,titleVisibility:.visible) { Button("Discard",role:.destructive){ dismiss() }; Button("Keep writing",role:.cancel){} }
    }
    private func save() { notesFocus = false; if studio.saveNotes(notes,for:id) { original = notes } }
}
struct ProgressScreen: View {
    @EnvironmentObject var studio: Studio
    var body: some View {
        Paper {
            Headline(kicker:"05 / Signal report",title:"Achievements",detail:"The groove gets stronger with real, recorded practice.")
            HStack { StatTile(value:duration(studio.ledger.sessions.map(\.seconds).reduce(0,+)),caption:"Time practiced"); StatTile(value:"\(studio.ledger.unlocked.count)/4",caption:"Unlocked") }
            ForEach(Achievement.allCases) { badge in
                let unlocked = studio.ledger.unlocked.contains(badge)
                let progress = unlocked ? 1.0 : badge.progress(studio.ledger.sessions)
                SheetCard {
                    HStack(alignment:.top,spacing:14) {
                        Image(systemName:badge.symbol).font(.title2.weight(.bold)).frame(width:52,height:52)
                            .foregroundStyle(unlocked ? Palette.ink : Palette.cobalt).background(unlocked ? Palette.coral : Palette.cream,in:.circle)
                            .accessibilityHidden(true)
                        VStack(alignment:.leading,spacing:6) {
                            Text(badge.title).font(.title3.weight(.heavy))
                            Text(badge.description).font(.subheadline)
                            Text(unlocked ? "UNLOCKED" : "IN PROGRESS").font(.caption.monospaced().weight(.bold))
                        }
                        Spacer(minLength:0)
                    }
                    ProgressView(value:progress).tint(Palette.cobalt)
                        .accessibilityLabel("\(badge.title) progress").accessibilityValue("\(Int(progress*100)) percent")
                }.accessibilityElement(children:.combine)
            }
        }
    }
}
struct Settings: View {
    @EnvironmentObject var studio: Studio
    var body: some View {
        Paper {
            Headline(kicker:"06 / Console",title:"Settings",detail:"Make the studio work for you.")
            SheetCard {
                Text("SOUND / RESPONSE").font(.caption.monospaced().weight(.heavy))
                Toggle("Metronome sound",isOn:$studio.sound).tint(Palette.cobalt)
                Text("Play the click and accent the first beat.").font(.caption)
                Divider()
                Toggle("Tap haptics",isOn:$studio.haptics).tint(Palette.cobalt)
                Text("Feel a pulse when tapping during practice.").font(.caption)
            }
            SheetCard {
                Text("FREE PRACTICE DEFAULTS").font(.caption.monospaced().weight(.heavy))
                TempoControl(bpm:$studio.bpm)
                MeterControl(meter:$studio.meter)
            }
            SheetCard {
                Text("LOCAL BY DESIGN").font(.caption.monospaced().weight(.heavy))
                Text("Your custom patterns and practice takes stay on this device. No account, microphone access, or internet connection is needed.")
                Text("AzureStrum 1.0").font(.caption.monospaced())
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
#Preview { Journal {_ in}.environmentObject(Studio()) }
#Preview { ProgressScreen().environmentObject(Studio()) }
#Preview { NavigationStack { Settings() }.environmentObject(Studio()) }
