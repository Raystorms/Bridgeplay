import SwiftUI
import UniformTypeIdentifiers
import BridgeplayUI

// First-run Setup Assistant: one column with a header bar, a four-stage progress bar, the
// stage's tiles in a card and Back / Next at the bottom. Each step checks first; buttons
// appear only for what a check could not do on its own.
struct SetupAssistantView: View {
    @Environment(SystemStatus.self) private var status
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: SetupAssistant
    // How many rows of the current step have resolved; the rest still show "Checking…".
    @State private var revealed: Int
    @State private var forward = true
    @State private var confirmingRepair = false
    @State private var confirmingUpdateBlock = false
    // The preview flips the switch without writing Steam's config.
    @State private var previewUpdateBlock = false
    private let fixedReveal: Int?
    private let onClose: (() -> Void)?

    init(model: SetupAssistant = SetupAssistant(), revealed: Int? = nil, onClose: (() -> Void)? = nil) {
        _model = State(initialValue: model)
        _revealed = State(initialValue: revealed ?? 0)
        fixedReveal = revealed
        self.onClose = onClose
    }

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    static let size = CGSize(width: 780, height: 620)
    static let pageSpring = Animation.spring(response: 0.42, dampingFraction: 0.86)
    static let rowSpring = Animation.spring(response: 0.32, dampingFraction: 0.8)

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            VStack(alignment: .leading, spacing: 20) {
                titleBlock
                StageBar(stage: model.step.stage, progress: stageProgress)
                stepCard
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 18)
            Rectangle().fill(Wiz.hairline).frame(height: 1)
            footer
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Wiz.background)
        .foregroundStyle(Wiz.text)
        .environment(\.colorScheme, .dark)
        .tint(Wiz.accent)
        .task(id: model.step) { await wave() }
        .confirmationDialog(String(localized: "Block Steam client updates?"),
                            isPresented: $confirmingUpdateBlock, titleVisibility: .visible) {
            Button("Block Updates", role: .destructive) { setUpdateBlock(true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(StatusView.updateBlockPrompt)
        }
    }

    // MARK: Frame

    private var headerBar: some View {
        HStack(spacing: 10) {
            BridgeplayMark(size: 20)
            Text("Bridgeplay Setup Assistant")
                .font(BP.sans(11, .semibold))
                .tracking(0.9)
                .textCase(.uppercase)
                .foregroundStyle(Wiz.text4)
            Spacer()
            Text("Step \(model.step.stage) of \(SetupAssistant.Step.stageCount)")
                .font(BP.sans(12, .medium))
                .monospacedDigit()
                .foregroundStyle(Wiz.text3)
        }
        .padding(.horizontal, 24)
        .frame(height: 48)
        .background(Color.black.opacity(0.2))
        .overlay(alignment: .bottom) { Rectangle().fill(Wiz.hairline).frame(height: 1) }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BP.sans(26, .bold))
                .tracking(-0.6)
                .foregroundStyle(Wiz.text)
            Text(subtitle)
                .font(BP.sans(13))
                .foregroundStyle(Wiz.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .id(model.step)
        .transition(.opacity)
        .animation(.easeOut(duration: 0.2), value: model.step)
    }

    private var title: String {
        switch model.step {
        case .mac: String(localized: "Setup Compatibility")
        case .graphics: String(localized: "Install Game Engines")
        case .steam: String(localized: "Configure Steam & Controls")
        case .finish: String(localized: "Finalize & Play")
        case .done: String(localized: "You're all set")
        }
    }

    private var subtitle: String {
        switch model.step {
        case .mac: String(localized: "Checking that this Mac can run Windows games from your Steam library.")
        case .graphics: String(localized: "The graphics and Wine engines your Windows games run on.")
        case .steam: String(localized: "Sign in with your account in Steam. Bridgeplay continues on its own once you're in.")
        case .finish: String(localized: "Bridgeplay adds itself to Steam, sets up the WineCX engine and makes it Steam's default. Steam closes for a moment.")
        case .done: String(localized: "Ready to launch Windows games inside your Mac's Steam.")
        }
    }

    // How far into the current stage this Mac is, for the stage bar.
    private var stageProgress: Double {
        switch model.step {
        case .mac:
            let checks = [model.appleSilicon, model.macOSSupported, model.hasSpace, model.rosettaInstalled]
            return Double(checks.prefix(max(0, min(revealed, checks.count))).filter { $0 }.count) / Double(checks.count)
        case .graphics:
            if model.gptk != nil { return 1 }
            return model.isWorking ? (DownloadMeter.shared.fraction ?? 0) : 0
        case .steam:
            return Double([model.steamInstalled, model.signedIn, model.trust == .done].filter { $0 }.count) / 3
        case .finish:
            return Double(model.tasks.filter { $0.state == .done }.count) / Double(max(model.tasks.count, 1))
        case .done:
            return 1
        }
    }

    private var stepCard: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    content
                    if let message = model.message {
                        WizardTile(row: StatusRow(title: String(localized: "Something went wrong"), value: message, tone: .bad,
                                                  action: StatusAction(label: ErrorReport.reportLabel) { ErrorReport.open(message, in: "Setup") }))
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
            .id(model.step)
            .transition(pageTransition)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: BP.radius, style: .continuous))
        .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: BP.radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: BP.radius, style: .continuous).strokeBorder(Wiz.cardBorder, lineWidth: 1))
    }

    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    // Rows resolve one after another so the checks read as work being done, not a wall of
    // results. Reduce Motion shows them all at once.
    private func wave() async {
        if let fixedReveal { revealed = fixedReveal; return }
        guard !reduceMotion else { revealed = .max; return }
        revealed = 0
        try? await Task.sleep(for: .milliseconds(260))
        for index in 1...5 {
            withAnimation(Self.rowSpring) { revealed = index }
            try? await Task.sleep(for: .milliseconds(210))
        }
        revealed = .max
    }

    private func go(forward: Bool, _ change: () -> Void) {
        self.forward = forward
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Self.pageSpring, change)
    }

    // One tile of the wave: pending tiles keep their title and show a spinner in place of
    // the result, then swap in the real value, tone and badge.
    private func checked(_ index: Int, _ row: StatusRow, badge: String? = nil) -> some View {
        let pending = index >= revealed
        var shown = row
        if pending {
            shown.value = String(localized: "Checking…")
            shown.tone = .neutral
            shown.detail = nil
            shown.action = nil
            shown.secondaryAction = nil
            shown.trailing = nil
        }
        return WizardTile(row: shown, pending: pending, badge: pending ? nil : badge)
            .animation(Self.rowSpring, value: pending)
    }

    @ViewBuilder
    private var content: some View {
        switch model.step {
        case .mac: macStep
        case .graphics: graphicsStep
        case .steam: steamStep
        case .finish: finishStep
        case .done: doneStep
        }
    }

    // MARK: Steps

    @ViewBuilder
    private var macStep: some View {
        checked(0, StatusRow(title: String(localized: "Apple silicon"),
                             value: model.appleSilicon ? SetupChecks.chipName : String(localized: "Bridgeplay doesn't run on Intel Macs."),
                             tone: model.appleSilicon ? .ok : .bad),
                badge: model.appleSilicon ? String(localized: "Compatible") : nil)
        checked(1, StatusRow(title: String(localized: "macOS \(SetupChecks.minimumMacOS) or later"),
                             value: model.macOSSupported ? SetupChecks.macOSDisplay : String(localized: "\(SetupChecks.macOSDisplay). Update macOS first."),
                             tone: model.macOSSupported ? .ok : .bad),
                badge: model.macOSSupported ? String(localized: "Verified") : nil)
        checked(2, StatusRow(title: String(localized: "Free space"),
                             value: model.freeBytes.map { String(localized: "\(ByteCountFormatter.string(fromByteCount: $0, countStyle: .file)) available, 3 GB needed") },
                             tone: model.hasSpace ? .ok : .bad),
                badge: model.hasSpace ? String(localized: "Verified") : nil)
        checked(3, StatusRow(title: String(localized: "Rosetta 2"),
                             value: model.rosettaInstalled ? String(localized: "Installed.") : model.rosettaNote ?? String(localized: "Apple's translator for Windows games. Asks for your Mac password."),
                             tone: model.rosettaInstalled ? .ok : .warning,
                             action: model.rosettaInstalled ? nil : StatusAction(
                                label: String(localized: "Install"), isProminent: true, isEnabled: !model.isWorking
                             ) { Task { await model.installRosetta() } }),
                badge: model.rosettaInstalled ? String(localized: "Installed") : nil)
    }

    @ViewBuilder
    private var graphicsStep: some View {
        // Engine 1: Apple's toolkit, which this step adds.
        EngineCard(accent: Wiz.accent, highlighted: false) {
            if let gptk = model.gptk {
                WizardTile(row: StatusRow(title: String(localized: "Game Porting Toolkit"),
                                          value: String(localized: "Ready from \(gptk.libRoot.path(percentEncoded: false))."),
                                          tone: .ok, trailing: gptk.version),
                           badge: String(localized: "Ready"), flat: true)
            } else {
                // Apple's files unmodified, from Bridgeplay's installer release; Steam comes along when it's missing.
                WizardTile(row: StatusRow(title: String(localized: "Game Porting Toolkit"),
                                          value: model.gptkProgress
                                            ?? String(localized: "About 500 MB. Also installs Steam if this Mac doesn't have it yet."),
                                          action: StatusAction(label: String(localized: "Download"), isProminent: true, isEnabled: !model.isWorking) {
                                              Task { await model.downloadGPTK() }
                                          }),
                           pending: model.isWorking && model.gptkProgress != nil, symbol: "arrow.down.circle", flat: true)
                if model.isWorking, DownloadMeter.shared.fraction != nil {
                    DownloadStrip().padding(.horizontal, 14).padding(.bottom, 12)
                }
                WizardHairline()
                WizardTile(row: StatusRow(title: String(localized: "Or download it from Apple"),
                                          value: String(localized: "Sign in, then download the latest Game Porting Toolkit .dmg."),
                                          action: StatusAction(label: String(localized: "Open Apple Downloads")) {
                                              NSWorkspace.shared.open(URL(string: "https://developer.apple.com/download/all/?q=Game%20Porting%20Toolkit")!)
                                          }),
                           number: 1, flat: true)
                WizardHairline()
                if let image = model.gptkImages.first {
                    WizardTile(row: StatusRow(title: String(localized: "Use the one in Downloads"),
                                              value: image.lastPathComponent,
                                              action: StatusAction(label: String(localized: "Use This"), isEnabled: !model.isWorking) {
                                                  Task { await model.importGPTK(image) }
                                              }),
                               number: 2, flat: true)
                } else {
                    WizardTile(row: StatusRow(title: String(localized: "Add the disk image"),
                                              value: String(localized: "Drag the .dmg onto this window, or choose it."),
                                              action: StatusAction(label: String(localized: "Choose…"), isEnabled: !model.isWorking) { chooseImage() }),
                               number: 2, flat: true)
                }
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !model.isWorking, let url = urls.first(where: { $0.pathExtension.lowercased() == "dmg" }) else { return false }
            Task { await model.importGPTK(url) }
            return true
        }
        // Engine 2: WineCX, which the last step installs and makes Steam's default.
        EngineCard(accent: Wiz.emerald, highlighted: true) {
            WizardTile(row: StatusRow(title: Self.engineName,
                                      value: engineInstalled
                                        ? String(localized: "Installed. The last step makes it Steam's default for Windows games.")
                                        : String(localized: "Downloads in the last step and becomes Steam's default for Windows games."),
                                      tone: engineInstalled ? .ok : .info,
                                      trailing: String(localized: "Recommended")),
                       badge: String(localized: "Default"), badgeColor: Wiz.emerald, trailingColor: Wiz.emerald, flat: true)
        }
        Footnote("Apple's Game Porting Toolkit (D3DMetal) runs DirectX 11 and 12 games on Metal. Bridgeplay can download it for you under Apple's non-commercial license, or add your own copy from Apple.")
        if model.gptk == nil {
            Footnote("Optional. If you skip it, games use DXMT, which runs DirectX 10 and 11 games only. You can add the toolkit later from Status.")
        }
    }

    // "WineCX 11.17" for the build winecx-11.17.
    static let engineName: String = {
        let build = FreeEngineWinecx.current.build
        return build.hasPrefix("winecx-") ? "WineCX " + build.dropFirst("winecx-".count) : build
    }()

    private var engineInstalled: Bool {
        if model.isPreview { return model.step.rawValue > SetupAssistant.Step.finish.rawValue }
        return status.snapshot?.currentFreeEngines.contains(FreeEngineWinecx.current.build) == true
    }

    @ViewBuilder
    private var steamStep: some View {
        checked(0, StatusRow(title: String(localized: "Steam"),
                             value: model.steamInstalled ? SupportPaths.Steam.app.path(percentEncoded: false)
                                : model.steamProgress ?? String(localized: "Not installed."),
                             tone: model.steamInstalled ? .ok : .warning,
                             action: model.steamInstalled ? nil : StatusAction(
                                label: String(localized: "Install Steam"), isProminent: true, isEnabled: !model.isWorking
                             ) { Task { await model.installSteam() } }),
                badge: model.steamInstalled ? String(localized: "Installed") : nil)
        if model.steamProgress != nil, DownloadMeter.shared.fraction != nil {
            DownloadStrip().padding(.horizontal, 14)
        }
        checked(1, StatusRow(title: String(localized: "Steam account"),
                             value: model.signedIn ? String(localized: "Signed in.") : String(localized: "Waiting for you to sign in to Steam. Bridgeplay doesn't read or store your password."),
                             tone: model.signedIn ? .ok : .info,
                             action: model.signedIn || !model.steamInstalled ? nil : StatusAction(label: String(localized: "Open Steam"), isProminent: true) { model.openSteam() }),
                badge: model.signedIn ? String(localized: "Signed in") : nil)
        checked(2, StatusRow(title: String(localized: "Block Steam client updates"),
                             value: updateBlocked
                                ? String(localized: "Steam updates are blocked, security fixes included.")
                                : String(localized: "A Steam client update may break Bridgeplay."),
                             tone: updateBlocked ? .warning : .neutral,
                             toggle: Binding(get: { updateBlocked }, set: { wanted in
                                 if wanted { confirmingUpdateBlock = true } else { setUpdateBlock(false) }
                             })))
            .disabled(!model.isPreview && (!status.isIdle || status.snapshot == nil))
        checked(3, trustRow, badge: model.trust == .done ? String(localized: "Done") : nil)
        // Read before the last step patches Steam.
        Footnote("Bridgeplay adds a library to Steam.app and re-signs Steam on this Mac. Valve doesn't support this, and it may go against Steam's terms. Repair Steam in Status undoes it.")
        Footnote("Online games with anti-cheat often won't start and may flag Bridgeplay. Play them at your own risk.")
    }

    private var updateBlocked: Bool {
        model.isPreview ? previewUpdateBlock : status.snapshot?.updateBlocked ?? false
    }

    private func setUpdateBlock(_ blocked: Bool) {
        if model.isPreview { previewUpdateBlock = blocked; return }
        Task { await status.setUpdateBlock(blocked) }
    }

    // Optional: Continue does not wait for it. No password is asked for.
    private var trustRow: StatusRow {
        let title = String(localized: "Trust Bridgeplay on this Mac")
        switch model.trust {
        case .unknown, .needed:
            return StatusRow(title: title,
                             value: String(localized: "Keeps your controller working after Bridgeplay updates. Adds a certificate for this Mac to your login keychain. If macOS then asks for your password, choose Always Allow."),
                             tone: .info,
                             action: StatusAction(label: String(localized: "Trust"), isEnabled: !model.isWorking && model.trust == .needed) {
                                 Task { await model.trustThisMac() }
                             })
        case .working:
            return StatusRow(title: title, value: String(localized: "Adding the certificate…"), tone: .info)
        case .done:
            return StatusRow(title: title, value: String(localized: "Done. Your controller keeps working after updates."), tone: .ok)
        case .declined(let note):
            return StatusRow(title: title, value: note, tone: .warning,
                             action: StatusAction(label: String(localized: "Try Again"), isEnabled: !model.isWorking) {
                                 Task { await model.trustThisMac() }
                             })
        }
    }

    @ViewBuilder
    private var finishStep: some View {
        // Above the tasks, so the button is in view without scrolling.
        if model.needsAppManagement {
            WizardTile(row: StatusRow(title: String(localized: "App Management"),
                                      value: String(localized: "Turn on Bridgeplay in Privacy & Security › App Management. Setup continues by itself once it's on."),
                                      tone: .warning,
                                      detail: String(localized: "After a Bridgeplay update the switch can look on but no longer work. Turn it off and on again, or remove Bridgeplay from the list with − and add it back with +."),
                                      action: StatusAction(label: Remedy.settingsButton, isProminent: true) { model.openAppManagement() }))
        } else if let tool = model.needsSteamRepair {
            WizardTile(row: StatusRow(title: String(localized: "Steam needs repair"),
                                      value: String(localized: "\(tool) is already set up in Steam. Repair Steam to remove it, and Setup continues by itself."),
                                      tone: .warning,
                                      action: StatusAction(label: String(localized: "Repair Steam"), isProminent: true) { confirmingRepair = true }))
                .confirmationDialog(String(localized: "Replace Steam with Valve's bundle?"),
                                    isPresented: $confirmingRepair, titleVisibility: .visible) {
                    Button("Replace Steam", role: .destructive) { Task { await model.repairSteamAndRetry(with: status) } }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text(String(localized: "\(tool) will stop working in Steam, and Steam may quit for a moment."))
                }
        } else if model.tasks.contains(where: { $0.state != .done }) {
            approvals
        }
        ForEach(model.tasks) { task in
            VStack(spacing: 0) {
                WizardTile(row: StatusRow(title: task.title, value: value(of: task), tone: tone(of: task),
                                          action: report(task)),
                           pending: task.state == .running,
                           badge: task.state == .done ? String(localized: "Done") : nil,
                           flat: true)
                if task.state == .running, DownloadMeter.shared.fraction != nil {
                    DownloadStrip().padding(.horizontal, 14).padding(.bottom, 12)
                }
            }
            .modifier(TileBackground())
            .animation(Self.rowSpring, value: task.state)
        }
    }

    // Told before Set Up is pressed, so the macOS dialogs that follow are expected. An older
    // install's certificate in the login keychain makes macOS ask for the login password, once
    // per signed file, until the user picks Always Allow; one in Bridgeplay's own keychain
    // never asks (LocalSigning). App Management can ask too.
    @ViewBuilder
    private var approvals: some View {
        if model.trust == .done, model.trustInLoginKeychain {
            WizardTile(row: StatusRow(title: String(localized: "Confirm the Steam update"),
                                      value: String(localized: "macOS asks for your Mac password once, so Steam keeps working with Bridgeplay. Type it and choose Always Allow, and it won't ask again."),
                                      tone: .info))
        }
        WizardTile(row: StatusRow(title: String(localized: "Allow Bridgeplay in App Management"),
                                  value: String(localized: "If macOS shows the switch, turn it on. Setup carries on by itself."),
                                  tone: .info))
    }

    // Points people who own CrossOver at it, and the rest at buying it, since that funds Wine.
    private var crossOverRow: StatusRow {
        let title = String(localized: "CrossOver")
        if CrossOverSource.discover().contains(where: \.isUsable) {
            return StatusRow(title: title, value: String(localized: "Found. Set it up in Status to play on it."), tone: .ok)
        }
        return StatusRow(title: title,
                         value: String(localized: "Own CrossOver? Bridgeplay can run games on it. Buying it funds Wine."),
                         tone: .neutral,
                         action: StatusAction(label: String(localized: "Get CrossOver")) {
                             NSWorkspace.shared.open(URL(string: "https://www.codeweavers.com/crossover")!)
                         })
    }

    @ViewBuilder
    private var doneStep: some View {
        ReadyHero()
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        checked(0, StatusRow(title: String(localized: "Game Porting Toolkit"),
                             value: model.gptk == nil ? String(localized: "Skipped. Games use DXMT; add it later from Status.") : String(localized: "Linked."),
                             tone: model.gptk == nil ? .neutral : .ok),
                badge: model.gptk == nil ? nil : String(localized: "Ready"))
        checked(1, StatusRow(title: String(localized: "Controllers"),
                             value: String(localized: "The first time a game uses a controller, macOS asks to let Steam use Input Monitoring. Click Allow. If you missed it, turn on Steam in Input Monitoring."),
                             tone: .info,
                             action: StatusAction(label: String(localized: "Open Input Monitoring")) { SystemStatus.openInputMonitoring() }))
        checked(2, crossOverRow)
        Text("For every game")
            .font(BP.sans(13, .semibold))
            .foregroundStyle(Wiz.text)
            .padding(.horizontal, 2)
            .padding(.top, 6)
        WizardTile(row: StatusRow(title: String(localized: "Metal HUD"),
                                  value: String(localized: "Shows frame rate and GPU details in a corner while you play."),
                                  toggle: Binding(get: { model.metalHUD }, set: { model.setGameDefault(.metalHUD, $0) })),
                   symbol: "gauge.with.dots.needle.33percent")
        WizardTile(row: StatusRow(title: String(localized: "High Resolution"),
                                  value: String(localized: "Sharper on Retina displays, but games run slower."),
                                  toggle: Binding(get: { model.highResolution }, set: { model.setGameDefault(.highResolution, $0) })),
                   symbol: "display")
        Footnote("Both start off. You can change them here later, or for one game in its Steam Properties › Bridgeplay.")
    }

    private func value(of task: SetupAssistant.SetupTask) -> String? {
        switch task.state {
        case .waiting: nil
        case .running: DownloadMeter.shared.title ?? status.activity ?? String(localized: "Working…")
        // The Done pill says it.
        case .done: nil
        case .failed(let reason): reason
        }
    }

    // App Management and Repair Steam have their own tile and button.
    private func report(_ task: SetupAssistant.SetupTask) -> StatusAction? {
        guard case .failed(let reason) = task.state, !model.needsAppManagement, model.needsSteamRepair == nil
        else { return nil }
        return StatusAction(label: ErrorReport.reportLabel) { ErrorReport.open(reason, in: "Setup: \(task.title)") }
    }

    private func tone(of task: SetupAssistant.SetupTask) -> StatusTone {
        switch task.state {
        case .waiting: .neutral
        case .running: .info
        case .done: .ok
        case .failed: .bad
        }
    }

    private func chooseImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "dmg") ?? .diskImage]
        panel.directoryURL = GPTKImport.downloads
        panel.prompt = String(localized: "Use This")
        if panel.runModal() == .OK, let url = panel.url { Task { await model.importGPTK(url) } }
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 10) {
            if model.step == .mac {
                Button("Not Now") { model.dismiss(); close() }
                    .buttonStyle(WizardButtonStyle(kind: .secondary))
            } else if model.step != .done {
                Button("Back") { go(forward: false) { model.back() } }
                    .buttonStyle(WizardButtonStyle(kind: .secondary))
                    .disabled(model.isWorking)
            } else {
                // Shown once, where it can't be scrolled past.
                Text("Built on [NotProton](https://github.com/NotProtonNot/NotProton) and CodeWeavers' Wine.\nSupport Wine: [buy CrossOver](https://www.codeweavers.com/crossover).")
                    .font(BP.sans(12))
                    .foregroundStyle(Wiz.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if model.isWorking { ProgressView().controlSize(.small).padding(.trailing, 4) }
            switch model.step {
            case .mac:
                next(enabled: model.macReady && !model.isWorking)
            case .graphics:
                if model.gptk == nil {
                    Button("Skip") { go(forward: true) { model.advance() } }
                        .buttonStyle(WizardButtonStyle(kind: .secondary))
                        .disabled(model.isWorking)
                }
                next(enabled: model.gptk != nil && !model.isWorking)
            case .steam:
                next(enabled: model.steamInstalled && model.signedIn && !model.isWorking)
            case .finish:
                // Secondary while the Repair Steam tile leads, for a tool removed some other way.
                if model.needsSteamRepair == nil {
                    Button(model.failed ? "Try Again" : "Set Up") { Task { await model.finish(with: status) } }
                        .buttonStyle(WizardButtonStyle(kind: .primary))
                        .disabled(model.isWorking || !(model.failed || model.notStarted))
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("Try Again") { Task { await model.finish(with: status) } }
                        .buttonStyle(WizardButtonStyle(kind: .secondary))
                        .disabled(model.isWorking)
                }
            case .done:
                Button("Close") { model.dismiss(); close() }
                    .buttonStyle(WizardButtonStyle(kind: .secondary))
                Button { model.openSteamAndClose(); model.dismiss(); close() } label: {
                    Label("Launch Steam & Play", systemImage: "bolt.fill")
                }
                .buttonStyle(WizardButtonStyle(kind: .primary))
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func next(enabled: Bool) -> some View {
        Button { go(forward: true) { model.advance() } } label: {
            HStack(spacing: 6) {
                Text("Next Step")
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
            }
        }
        .buttonStyle(WizardButtonStyle(kind: .primary))
        .disabled(!enabled)
        .keyboardShortcut(.defaultAction)
    }
}

// MARK: - Look

// The wizard's palette: a deep violet canvas, glassy tiles, a blue accent and emerald for
// what's done.
private enum Wiz {
    static let accent = Color(hex: 0x3B82F6)
    static let accentStrong = Color(hex: 0x2563EB)
    static let purple = Color(hex: 0x8B5CF6)
    static let emerald = Color(hex: 0x34D399)
    static let amber = Color(hex: 0xFBBF24)
    static let rose = Color(hex: 0xFB7185)

    static let text = Color(hex: 0xF3F4F6)
    static let text2 = Color.white.opacity(0.6)
    static let text3 = Color.white.opacity(0.5)
    static let text4 = Color.white.opacity(0.4)

    static let hairline = Color.white.opacity(0.06)
    static let cardBorder = Color.white.opacity(0.10)
    static let tile = Color.white.opacity(0.05)
    static let tileBorder = Color.white.opacity(0.06)

    static let background = RadialGradient(colors: [Color(hex: 0x17112C), Color(hex: 0x08060F)],
                                           center: .top, startRadius: 0, endRadius: 560)

    static let current = LinearGradient(colors: [accent, purple], startPoint: .leading, endPoint: .trailing)
    static let complete = LinearGradient(colors: [accent, emerald], startPoint: .leading, endPoint: .trailing)
    static let hero = LinearGradient(colors: [accentStrong, Color(hex: 0x7C3AED)], startPoint: .bottomLeading, endPoint: .topTrailing)
}

// Four labelled bars: done stages full in blue to emerald, the current one filled as far as
// it has got, the rest empty. The overall share sits underneath.
private struct StageBar: View {
    let stage: Int
    let progress: Double

    private var overall: Double {
        (Double(stage - 1) + progress) / Double(SetupAssistant.Step.stageCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                ForEach(1...SetupAssistant.Step.stageCount, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: "\(index). \(SetupAssistant.Step.stageTitle(index))")
                            .font(BP.sans(11, index == stage ? .semibold : .medium))
                            .foregroundStyle(index < stage ? Wiz.emerald : index == stage ? Wiz.accent : Wiz.text4)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        bar(index)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Text("\(Text(overall, format: .percent.precision(.fractionLength(0)))) complete")
                .font(BP.sans(11, .medium))
                .monospacedDigit()
                .foregroundStyle(Wiz.text4)
                .contentTransition(.numericText(value: overall))
        }
        .animation(SetupAssistantView.pageSpring, value: stage)
        .animation(SetupAssistantView.rowSpring, value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(stage) of \(SetupAssistant.Step.stageCount), \(SetupAssistant.Step.stageTitle(stage))")
    }

    private func bar(_ index: Int) -> some View {
        let fill: Double = index < stage ? 1 : index == stage ? max(progress, 0.04) : 0
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule()
                    .fill(index < stage ? Wiz.complete : Wiz.current)
                    .frame(width: proxy.size.width * fill)
            }
        }
        .frame(height: 6)
    }
}

// A tile's glass: a faint fill and hairline, rounded like the card around it.
private struct TileBackground: ViewModifier {
    var highlighted: Color?

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content
            .background(highlighted.map { $0.opacity(0.10) } ?? Wiz.tile, in: shape)
            .overlay(shape.strokeBorder(highlighted.map { $0.opacity(0.30) } ?? Wiz.tileBorder, lineWidth: 1))
    }
}

// An engine's tiles grouped on one glass panel, with a coloured edge for the recommended one.
private struct EngineCard<Content: View>: View {
    let accent: Color
    let highlighted: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .modifier(TileBackground(highlighted: highlighted ? accent : nil))
    }
}

private struct WizardHairline: View {
    var body: some View {
        Rectangle().fill(Wiz.hairline).frame(height: 1).padding(.leading, 52)
    }
}

private struct Footnote: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(BP.sans(12))
            .foregroundStyle(Wiz.text3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
    }
}

// A StatusRow as one of the wizard's tiles: a round tone dot, the title and value, and a
// status pill, switch or buttons on the right.
private struct WizardTile: View {
    let row: StatusRow
    var pending = false
    // "Compatible", "Ready": what a passed check says on the right.
    var badge: String?
    // A step number in place of the tone, for rows that are instructions.
    var number: Int?
    // A symbol in place of the tone, for rows that are settings rather than checks.
    var symbol: String?
    var badgeColor: Color = Wiz.emerald
    var trailingColor: Color?
    // Inside an EngineCard, which draws the glass.
    var flat = false

    var body: some View {
        let tile = HStack(alignment: .center, spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(row.title)
                        .font(BP.sans(14, .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(Wiz.text)
                    if let trailing = row.trailing {
                        Text(trailing)
                            .font(BP.sans(10, .semibold))
                            .foregroundStyle(trailingColor ?? Wiz.text2)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background((trailingColor ?? .white).opacity(trailingColor == nil ? 0.08 : 0.18), in: Capsule())
                    }
                }
                if let value = row.value {
                    Text(value)
                        .font(BP.sans(12))
                        .foregroundStyle(Wiz.text3)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .textSelection(.enabled)
                }
                if let detail = row.detail {
                    Text(detail)
                        .font(BP.sans(11))
                        .foregroundStyle(Wiz.text4)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let badge {
                Text(badge)
                    .font(BP.sans(11, .medium))
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(badgeColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .fixedSize()
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
            if let toggle = row.toggle {
                Toggle(row.title, isOn: toggle)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .tint(Wiz.accentStrong)
            }
            if row.secondaryAction != nil || row.action != nil {
                HStack(spacing: 8) {
                    if let secondary = row.secondaryAction { button(secondary, prominent: false) }
                    if let action = row.action { button(action, prominent: action.isProminent) }
                }
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)

        if flat {
            tile
        } else {
            tile.modifier(TileBackground())
        }
    }

    @ViewBuilder
    private var leading: some View {
        if let number {
            Text("\(number)")
                .font(BP.sans(11, .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Wiz.current, in: Circle())
        } else if let symbol {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Wiz.text2)
                .frame(width: 24, height: 24)
                .background(Color.white.opacity(0.08), in: Circle())
                .accessibilityHidden(true)
        } else {
            ToneDot(tone: row.tone, pending: pending)
        }
    }

    private func button(_ action: StatusAction, prominent: Bool) -> some View {
        Button(action.label, role: action.role, action: action.perform)
            .buttonStyle(WizardButtonStyle(kind: prominent ? .tilePrimary : .tile))
            .fixedSize()
            .disabled(!action.isEnabled)
            .help(action.help ?? "")
    }
}

private struct ToneDot: View {
    let tone: StatusTone?
    var pending = false

    var body: some View {
        ZStack {
            Circle().fill(pending ? Color.white.opacity(0.06) : color.opacity(0.20))
            if pending {
                ProgressView().controlSize(.mini)
            } else if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }

    private var color: Color {
        switch tone {
        case .ok: Wiz.emerald
        case .warning: Wiz.amber
        case .bad: Wiz.rose
        case .info: Wiz.accent
        case .neutral, nil: Color.white.opacity(0.5)
        }
    }

    private var symbol: String? {
        switch tone {
        case .ok: "checkmark"
        case .warning: "exclamationmark"
        case .bad: "xmark"
        case .info: "arrow.right"
        case .neutral, nil: nil
        }
    }
}

// The last stage's centrepiece: the play mark on its glowing tile.
private struct ReadyHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glow = false

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "play.circle")
                .font(.system(size: 38, weight: .regular))
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(Wiz.hero, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Wiz.accent.opacity(glow ? 0.45 : 0.2), radius: 22)
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text("Ready to Play Windows Games")
                    .font(BP.sans(19, .bold))
                    .foregroundStyle(Wiz.text)
                Text("Open Steam, install a Windows game and press Play. Status, Prefixes and Prefix Backups in this window change engines, fix a game or undo everything.")
                    .font(BP.sans(13))
                    .foregroundStyle(Wiz.text2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 440)
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}

// Rounded-rectangle buttons in the wizard's blue: primary for the way forward, secondary
// for Back and Skip, and smaller tile buttons beside a row.
private struct WizardButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, tilePrimary, tile }
    let kind: Kind

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let large = kind == .primary || kind == .secondary
        let shape = RoundedRectangle(cornerRadius: large ? 11 : 8, style: .continuous)
        return configuration.label
            .font(BP.sans(large ? 13 : 12, kind == .primary ? .semibold : .medium))
            .lineLimit(1)
            .padding(.horizontal, large ? 18 : 11)
            .frame(height: large ? 36 : 28)
            .foregroundStyle(foreground)
            .background(fill(pressed: configuration.isPressed), in: shape)
            .overlay(shape.strokeBorder(border, lineWidth: 1))
            .shadow(color: kind == .primary && isEnabled ? Wiz.accentStrong.opacity(0.35) : .clear, radius: 10, y: 4)
            .contentShape(shape)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
    }

    private var foreground: Color {
        switch kind {
        case .primary: .white
        case .tilePrimary: Color(hex: 0x93C5FD)
        case .secondary, .tile: Wiz.text
        }
    }

    private func fill(pressed: Bool) -> Color {
        switch kind {
        case .primary: pressed ? Wiz.accent : Wiz.accentStrong
        case .tilePrimary: Wiz.accentStrong.opacity(pressed ? 0.35 : 0.22)
        case .secondary: Color.white.opacity(pressed ? 0.10 : 0.05)
        case .tile: Color.white.opacity(pressed ? 0.18 : 0.10)
        }
    }

    private var border: Color {
        kind == .secondary ? Color.white.opacity(0.06) : .clear
    }
}

struct GradientProgress: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(BP.raise2)
                Capsule().fill(BP.iridescent)
                    .frame(width: max(4, proxy.size.width * fraction))
            }
        }
        .frame(height: 4)
    }
}
