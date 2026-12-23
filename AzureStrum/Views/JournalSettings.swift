import SwiftUI
import WebKit
import UIKit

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
    @State private var policy: PolicyPresentation?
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
                Text("Your custom patterns and practice takes stay on this device. No account or microphone access is needed. Practice works offline; the online policy is optional.")
                Divider()
                Button { policy = .online } label: { Label("Privacy Policy", systemImage: "lock.shield").frame(minHeight: 44) }
                    .accessibilityIdentifier("privacyPolicy")
                Button("Read offline") { policy = .offline }.frame(minHeight: 44).accessibilityIdentifier("privacyOfflineEntry")
                Text("The online policy opens only on request.").font(.caption)
                Text("Azure Strum 1.0").font(.caption.monospaced())
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $policy) { choice in NavigationStack { AppPrivacyPolicyScreen(startOnline: choice == .online) } }
    }
}
#Preview { Journal {_ in}.environmentObject(Studio()) }
#Preview { ProgressScreen().environmentObject(Studio()) }
#Preview { NavigationStack { Settings() }.environmentObject(Studio()) }


private enum PolicyPresentation: String, Identifiable {
    case online, offline
    var id: String { rawValue }
}

private enum PolicyState: Equatable { case loading, online, offline, unavailable }

private struct PolicyRequest: Equatable {
    var online: Bool
    var serial = 0
}

private struct AppPrivacyPolicyScreen: View {
    @Environment(\.dismiss) private var dismiss
    @State private var request: PolicyRequest
    @State private var state: PolicyState = .loading

    init(startOnline: Bool) { _request = State(initialValue: PolicyRequest(online: startOnline)) }

    var body: some View {
        VStack(spacing: 0) {
            switch state {
            case .loading:
                HStack { ProgressView(); Text("Loading privacy policy…").font(.subheadline) }
                    .frame(maxWidth: .infinity).padding(10)
                    .accessibilityElement(children: .combine)
            case .online:
                HStack {
                    Label("Online policy", systemImage: "lock.shield").font(.caption)
                    Spacer()
                    Button("Read offline") { change(online: false) }.font(.subheadline)
                }.padding(12)
            case .offline:
                VStack(alignment: .leading, spacing: 6) {
                    Label("Offline policy copy", systemImage: "doc.text").font(.subheadline.weight(.semibold))
                    Text("The saved policy is available without a connection.").font(.caption)
                    Button("View online policy") { change(online: true) }.font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("privacyRetry")
                }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    .accessibilityIdentifier("privacyOffline")
            case .unavailable:
                VStack(alignment: .leading, spacing: 8) {
                    Text("Unable to display the privacy policy.").font(.headline)
                    Button("Retry offline") { change(online: false) }
                    Button("View online policy") { change(online: true) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
            }
            PolicyWebView(request: request, state: $state)
                .opacity(state == .unavailable ? 0 : 1)
        }
        .background(Color(uiColor: .systemBackground))
        .foregroundStyle(Color(uiColor: .label))
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }.accessibilityIdentifier("privacyDone")
            }
        }
    }

    private func change(online: Bool) {
        state = .loading
        request = PolicyRequest(online: online, serial: request.serial + 1)
    }
}

private struct PolicyWebView: UIViewRepresentable {
    let request: PolicyRequest
    @Binding var state: PolicyState

    func makeCoordinator() -> Coordinator { Coordinator(state: $state) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = false
        web.accessibilityIdentifier = "privacyPolicyWebView"
        context.coordinator.begin(request, in: web)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.lastRequest != request {
            context.coordinator.begin(request, in: web)
        }
    }

    @MainActor final class Coordinator: NSObject, WKNavigationDelegate {
        private var state: Binding<PolicyState>
        private let policyURL = URL(string: "https://youngkkid.github.io/ios-app-privacy-policies/azure-strum/")!
        var lastRequest: PolicyRequest?
        private var online = false
        private var currentNavigation: WKNavigation?
        private var generation = 0
        private var offlineAttempted = false

        init(state: Binding<PolicyState>) { self.state = state }

        func begin(_ request: PolicyRequest, in web: WKWebView) {
            generation += 1
            lastRequest = request
            online = request.online
            offlineAttempted = false
            currentNavigation = nil
            web.stopLoading()
            publish(.loading)
            if online {
                var policyRequest = URLRequest(url: policyURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
                policyRequest.httpMethod = "GET"
                currentNavigation = web.load(policyRequest)
            } else {
                loadOffline(in: web)
            }
        }

        private func publish(_ value: PolicyState) {
            let epoch = generation
            DispatchQueue.main.async { [weak self] in
                guard let self, self.generation == epoch else { return }
                self.state.wrappedValue = value
            }
        }

        private func loadOffline(in web: WKWebView) {
            generation += 1
            online = false
            offlineAttempted = true
            currentNavigation = nil
            web.stopLoading()
            guard let data = NSDataAsset(name: "PrivacyPolicy"), let html = String(data: data.data, encoding: .utf8) else {
                publish(.unavailable)
                return
            }
            currentNavigation = web.loadHTMLString(html, baseURL: nil)
            publish(.offline)
        }

        private func fail(in web: WKWebView) {
            if online && !offlineAttempted { loadOffline(in: web) }
            else { publish(.unavailable) }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if online && url == policyURL && action.targetFrame?.isMainFrame == true {
                decisionHandler(.allow)
                return
            }
            if !online && url.absoluteString == "about:blank" && action.targetFrame?.isMainFrame == true {
                decisionHandler(.allow)
                return
            }
            // Only explicit user link taps may leave the in-app policy. Automatic redirects never leave it.
            if action.navigationType == .linkActivated && url.scheme?.lowercased() == "https" {
                decisionHandler(.cancel)
                UIApplication.shared.open(url)
                return
            }
            decisionHandler(.cancel)
            if online && action.targetFrame?.isMainFrame == true { loadOffline(in: webView) }
        }

        func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if !response.isForMainFrame { decisionHandler(.cancel); return }
            if !online { decisionHandler(.allow); return }
            guard response.response.url == policyURL,
                  let http = response.response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  response.canShowMIMEType else {
                decisionHandler(.cancel)
                loadOffline(in: webView)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard navigation === currentNavigation else { return }
            publish(online ? .online : .offline)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            guard navigation === currentNavigation else { return }
            fail(in: webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            guard navigation === currentNavigation else { return }
            fail(in: webView)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            fail(in: webView)
        }
    }
}
