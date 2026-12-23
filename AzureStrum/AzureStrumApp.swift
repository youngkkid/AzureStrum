import SwiftUI

@main struct AzureStrumApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var studio = Studio()
    var body: some Scene {
        WindowGroup {
            Entry().environmentObject(studio).preferredColorScheme(.light)
                .environment(\.locale, Locale(identifier: "en_US"))
        }
    }
}
struct Entry: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var splash = true
    var body: some View {
        ZStack {
            if splash { SignalSplash() }
            else if !studio.onboarded { Intro() }
            else { Workspace() }
        }.task {
            try? await Task.sleep(for: .milliseconds(700))
            if reduced { splash = false } else { withAnimation(.easeOut(duration: 0.24)) { splash = false } }
        }.alert("Azure Strum", isPresented: Binding(get: { studio.failure != nil }, set: { if !$0 { studio.failure = nil } })) {
            Button("OK", role: .cancel) { studio.failure = nil }
        } message: { Text(studio.failure ?? "") }
    }
}
struct SignalSplash: View {
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var motion = false
    var body: some View {
        VStack(spacing: 20) {
            HStack(alignment: .bottom, spacing: 9) {
                ForEach(0..<5) { i in RoundedRectangle(cornerRadius: 4).fill(i == 2 ? Palette.coral : Palette.cream)
                    .frame(width: 13,height: motion && !reduced ? Double([38,70,110,58,34][i]) : Double([70,42,78,100,53][i]))
                }
            }.frame(height: 120).accessibilityHidden(true)
            Text("Azure Strum").font(.largeTitle.weight(.heavy))
            Text("MAKE TIME YOUR INSTRUMENT").font(.caption.monospaced()).tracking(2)
        }.foregroundStyle(Palette.cream).frame(maxWidth: .infinity,maxHeight: .infinity)
            .background(Palette.cobalt.ignoresSafeArea())
            .onAppear { if !reduced { withAnimation(.easeInOut(duration: 0.6)) { motion = true } } }
    }
}
struct Intro: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var page = 0
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack { Text("AZURE / STRUM").font(.caption.monospaced().weight(.bold)); Spacer(); Text("0\(page+1) / 02").font(.caption.monospaced()) }
                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: page == 0 ? "waveform.path" : "metronome.fill").font(.system(size: 84, weight: .thin)).foregroundStyle(Palette.coral).accessibilityHidden(true)
                    Text(page == 0 ? "Find your\npocket." : "Build your\ngroove.").font(.system(.largeTitle,design:.rounded,weight:.heavy))
                    Text(page == 0 ? "Tap with a real metronome and see how early or late you land." : "Design your own strumming patterns, keep a practice journal, and watch your consistency improve.").font(.title3)
                }.frame(maxWidth: .infinity,alignment:.leading).padding(24).background(.white.opacity(0.12),in:.rect(cornerRadius:24))
                Button(page == 0 ? "Continue" : "Enter the studio") {
                    if page == 0 { if reduced { page = 1 } else { withAnimation(.easeOut) { page = 1 } } }
                    else { studio.onboarded = true }
                }.font(.headline).foregroundStyle(Palette.ink).frame(maxWidth:.infinity,minHeight:54).background(Palette.coral,in:.rect(cornerRadius:12))
                #if DEBUG
                if page == 1 { Button("Explore with sample pattern") { studio.loadExamples() }.frame(maxWidth:.infinity,minHeight:44) }
                #endif
            }.padding(24).frame(maxWidth: 540).frame(maxWidth:.infinity)
        }.background(Palette.cobalt.ignoresSafeArea()).foregroundStyle(.white)
    }
}
enum Rail: String, CaseIterable {
    case stage = "Stage", patterns = "Patterns", journal = "Journal", progress = "Progress"
    var icon: String { switch self { case .stage:"waveform"; case .patterns:"square.grid.3x1.below.line.grid.1x2"; case .journal:"book.closed"; case .progress:"chart.bar.xaxis" } }
}
enum Route: Hashable {
    case settings, editor(UUID?), pattern(UUID), practice(UUID?), session(UUID)
}
struct Workspace: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dynamicTypeSize) var dynamicType
    @State private var rail: Rail = .stage
    @State private var path = NavigationPath()
    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch rail {
                case .stage: Stage { path.append($0) }
                case .patterns: PatternLibrary { path.append($0) }
                case .journal: Journal { path.append($0) }
                case .progress: ProgressScreen()
                }
            }.toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { railView }
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .settings: Settings()
                    case .editor(let id): PatternEditor(pattern: studio.ledger.patterns.first { $0.id == id } ?? .free(bpm:studio.bpm,meter:studio.meter), editing: id != nil)
                    case .pattern(let id): PatternDetail(id: id) { path.append($0) }
                    case .practice(let id): Practice(pattern: studio.ledger.patterns.first { $0.id == id } ?? .free(bpm:studio.bpm,meter:studio.meter))
                    case .session(let id): SessionDetail(id: id)
                    }
                }
        }.tint(Palette.cobalt)
    }
    private var railView: some View {
        HStack(spacing: 0) {
            ForEach(Rail.allCases, id: \.self) { item in
                Button { rail = item } label: {
                    VStack(spacing: 4) {
                        Capsule().fill(rail == item ? Palette.coral : .clear).frame(width: 22,height: 3)
                        Image(systemName: item.icon).font(dynamicType.isAccessibilitySize ? .title2 : .title3)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        if !dynamicType.isAccessibilitySize {
                            Text(item.rawValue).font(.caption2.weight(rail == item ? .heavy : .medium))
                                .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal,3)
                        }
                    }.frame(maxWidth:.infinity,minHeight:60)
                        .foregroundStyle(rail == item ? .white : .white.opacity(0.8))
                }.buttonStyle(.plain).accessibilityLabel(item.rawValue).accessibilityAddTraits(rail == item ? .isSelected : [])
            }
        }.padding(.horizontal,8).background(Palette.cobalt)
    }
}
#Preview { Workspace().environmentObject(Studio()) }
