import SwiftUI

struct PatternLibrary: View {
    @EnvironmentObject var studio: Studio
    let navigate: (Route) -> Void
    @State private var query = ""
    var filtered: [Pattern] {
        studio.ledger.patterns.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    var body: some View {
        Paper {
            Headline(kicker:"03 / Pattern rack",title:"Your grooves.",detail:"Create a rhythm to revisit in the studio.")
            Button { navigate(.editor(nil)) } label: { Label("New pattern",systemImage:"plus") }.buttonStyle(Press())
            if !studio.ledger.patterns.isEmpty {
                TextField("Search patterns",text:$query).padding(13).background(.white,in:.rect(cornerRadius:10))
                    .accessibilityLabel("Search patterns")
            }
            if filtered.isEmpty { EmptyPanel(icon:"music.note.list",title:query.isEmpty ? "Nothing on the rack" : "No matching patterns",description:query.isEmpty ? "Build your first down, up, and rest sequence." : "Try a different name.") }
            ForEach(filtered) { pattern in
                Button { navigate(.pattern(pattern.id)) } label: {
                    SheetCard {
                        HStack {
                            VStack(alignment:.leading,spacing:4) {
                                Text(pattern.name).font(.title2.weight(.heavy))
                                Text("\(pattern.bpm) BPM • \(pattern.meter)/4").font(.caption.monospaced())
                            }
                            Spacer(); Image(systemName:"arrow.up.right")
                        }
                        BeatGrid(strokes:pattern.strokes)
                    }
                }.buttonStyle(.plain).accessibilityLabel(pattern.name)
            }
        }
    }
}
struct PatternEditor: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var draft: Pattern
    let original: Pattern
    let editing: Bool
    @State private var discard = false
    @FocusState private var focused: Bool
    init(pattern: Pattern, editing: Bool) {
        let p = editing ? pattern : Pattern(name:"",bpm:pattern.bpm,meter:pattern.meter,strokes:pattern.strokes)
        _draft = State(initialValue:p); original = p; self.editing = editing
    }
    var body: some View {
        Paper {
            Headline(kicker:"Compose / 01",title:editing ? "Edit pattern" : "New pattern",detail:"Choose a meter, then tap each cell to cycle Down, Up and Rest.")
            SheetCard {
                Text("PATTERN NAME").font(.caption.monospaced().weight(.heavy))
                TextField("Pattern name",text:$draft.name).textFieldStyle(.roundedBorder).focused($focused)
                    .accessibilityIdentifier("patternName").submitLabel(.done).onSubmit { focused = false }
                if focused { Button("Done typing") { focused = false }.frame(minHeight: 44) }
            }
            SheetCard {
                Text("TEMPO / BPM").font(.caption.monospaced().weight(.heavy))
                TempoControl(bpm:$draft.bpm)
                Text("TIME SIGNATURE").font(.caption.monospaced().weight(.heavy))
                MeterControl(meter:Binding(get:{draft.meter},set:{draft.changeMeter($0)}))
            }
            SheetCard {
                BeatGrid(strokes:draft.strokes,editable:true) { index in draft.strokes[index] = draft.strokes[index].next }
                Text("↓ Down   ↑ Up   — Rest").font(.caption.monospaced())
            }
            Button("Save pattern",action:save).buttonStyle(Press())
        }.navigationTitle("Pattern editor").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement:.topBarLeading) { Button("Cancel") { if draft != original { discard = true } else { dismiss() } } }
                ToolbarItem(placement:.topBarTrailing) { Button("Save",action:save).accessibilityIdentifier("editorSave") }
            }
            .confirmationDialog("Discard your changes?",isPresented:$discard,titleVisibility:.visible) { Button("Discard",role:.destructive){ dismiss() }; Button("Keep editing",role:.cancel) {} }
    }
    private func save() { focused = false; if studio.save(draft) { dismiss() } }
}
struct PatternDetail: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    let id: UUID
    let navigate: (Route) -> Void
    @State private var deleting = false
    var body: some View {
        Paper {
            if let pattern = studio.ledger.patterns.first(where: {$0.id == id}) {
                Headline(kicker:"Pattern / score",title:pattern.name,detail:"A saved rhythm for your next take.")
                HStack(spacing:8) { StatTile(value:"\(pattern.bpm)",caption:"BPM"); StatTile(value:"\(pattern.meter)/4",caption:"Time signature") }
                SheetCard { Text("STRUM GRID").font(.caption.monospaced().weight(.heavy)); BeatGrid(strokes:pattern.strokes) }
                Button("Practice this pattern") { navigate(.practice(id)) }.buttonStyle(Press())
                Button("Edit pattern") { navigate(.editor(id)) }.frame(maxWidth:.infinity,minHeight:50)
                Button("Delete pattern",role:.destructive) { deleting = true }.frame(maxWidth:.infinity,minHeight:50)
            } else { EmptyPanel(icon:"music.note",title:"Pattern unavailable",description:"This pattern no longer exists.") }
        }.navigationTitle("Pattern").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Delete this pattern?",isPresented:$deleting,titleVisibility:.visible) {
                Button("Delete pattern",role:.destructive) { if studio.removePattern(id) { dismiss() } }
                Button("Cancel",role:.cancel) {}
            } message:{Text("Your earlier practice takes will remain in the journal.")}
    }
}
#Preview { PatternLibrary {_ in}.environmentObject(Studio()) }
#Preview { NavigationStack { PatternEditor(pattern:.free(bpm:100,meter:4),editing:false) }.environmentObject(Studio()) }
