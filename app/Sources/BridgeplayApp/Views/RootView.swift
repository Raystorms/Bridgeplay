import SwiftUI
import BridgeplayUI

enum Pane: String, CaseIterable, Identifiable, Hashable {
    case status
    case gameDefaults
    case prefixes
    case backups
    case guide

    var id: String { rawValue }

    var label: String {
        switch self {
        case .status: String(localized: "Status")
        case .gameDefaults: String(localized: "Game Defaults")
        case .prefixes: String(localized: "Prefixes")
        case .backups: String(localized: "Prefix Backups")
        case .guide: String(localized: "Guide")
        }
    }

    var symbol: String {
        switch self {
        case .status: "checklist"
        case .gameDefaults: "slider.horizontal.3"
        case .prefixes: "externaldrive"
        case .backups: "externaldrive.badge.timemachine"
        case .guide: "book"
        }
    }
}

struct RootView: View {

    @Binding var pane: Pane
    var showsSetup = false
    @Environment(SystemStatus.self) private var status
    @Environment(PrefixesModel.self) private var prefixes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            // Above NavigationSplitView, not inside its detail column: NavigationSplitView
            // mis-reconciles its two columns' geometry once the detail column's content has
            // resized more than once after the initial layout pass, which a banner that
            // only starts showing after launch (the patch check, a background update
            // finishing) and then keeps changing (an update's progress stages) reliably
            // triggers, shifting the whole window's content — sidebar included — off-screen.
            // Living outside the split view entirely sidesteps that.
            if MigrationLaunch.shared.pending, MigrationLaunch.shared.failure == nil {
                MigrationBanner()
            } else if let banner = status.patchBanner {
                PatchBanner(banner: banner)
            }
            UpdateNotice(busy: status.isBusy || prefixes.isBusy)

            NavigationSplitView {
                // The system sidebar: its material, selection in the accent colour, the
                // View menu's Show/Hide Sidebar and the toolbar's toggle.
                List(selection: Binding<Pane?>(get: { pane }, set: { if let new = $0 { pane = new } })) {
                    Section {
                        ForEach([Pane.status, .gameDefaults]) { item in
                            Label(item.label, systemImage: item.symbol).tag(item)
                        }
                    }
                    Section {
                        ForEach([Pane.prefixes, .backups]) { item in
                            Label(item.label, systemImage: item.symbol).tag(item)
                        }
                    }
                    Section {
                        Label(Pane.guide.label, systemImage: Pane.guide.symbol).tag(Pane.guide)
                    }
                }
                .listStyle(.sidebar)
                // The black canvas runs under the sidebar too
                .scrollContentBackground(.hidden)
                .background(BP.bg)
                .safeAreaInset(edge: .top, spacing: 0) { lockup }
                .safeAreaInset(edge: .bottom, spacing: 0) { credits }
                .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 260)
            } detail: {
                Group {
                    switch pane {
                    case .status: StatusView()
                    case .gameDefaults: GameDefaultsView()
                    case .prefixes: PrefixesView()
                    case .backups: BackupsView()
                    case .guide: GuideView()
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    // Not over a play report question. StarPrompt.check waits for the scan that may raise one.
                    let reports = PlayReports.shared
                    let shows = StarPrompt.shared.pending && !reports.isAsking && !showsSetup && !MigrationLaunch.shared.pending
                    ZStack {
                        if shows {
                            StarPromptCard()
                                .padding(16)
                                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(duration: 0.45, bounce: 0.18), value: shows)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if let nudge = PlayReports.shared.nudge {
                        PlayReportCard(nudge: nudge)
                    } else if PlayReports.shared.thanking {
                        PlayReportThanks()
                    }
                }
                .scrollContentBackground(.hidden)
                .background(BP.bg)
                .toolbarBackground(BP.bg, for: .windowToolbar)
            }
        }
        // While Report Your Games… is open, it presents the consent sheet itself.
        .sheet(isPresented: Binding(get: { PlayReports.shared.consentRequest != nil && PlayReports.shared.bulk == nil },
                                    set: { if !$0 { PlayReports.shared.consentRequest = nil } })) {
            PlayReportConsent()
        }
        .sheet(isPresented: Binding(get: { PlayReports.shared.bulk != nil },
                                    set: { if !$0 { PlayReports.shared.closeBulk() } })) {
            BulkReportSheet()
        }
        .font(BP.sans(13))
        .tint(BP.blue)
        .preferredColorScheme(.dark)
        // The window closed: a Later for the star card, which stays away this run.
        .onDisappear { StarPrompt.shared.later() }
    }

    // The brand lockup: the mark on its tile and the gradient wordmark, on one line.
    private var lockup: some View {
        HStack(spacing: 6) {
            BridgeplayMark(size: 20)
            Text(verbatim: "Bridgeplay")
                .font(BP.display(13))
                .foregroundStyle(BP.iridescent)
                .lineLimit(1)
                .fixedSize()
            Spacer(minLength: 0)
        }
        .padding(.leading, 18)
        .padding(.top, 2)
        .padding(.bottom, 10)
        .accessibilityHidden(true)
    }

    // Who Bridgeplay is built on, and the version, at the foot of the sidebar
    private var credits: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A fork of [NotProton](https://github.com/NotProtonNot/NotProton), running on [CodeWeavers](https://www.codeweavers.com)' open-source Wine and Apple's Game Porting Toolkit.")
            Text("If CrossOver works for you,\n[buy it](https://www.codeweavers.com/crossover) to support Wine.")
            Text(verbatim: ProductVersion.display)
                .font(BP.sans(11, .medium))
                .monospacedDigit()
                .padding(.top, 4)
        }
        .font(BP.sans(11))
        .lineSpacing(2)
        .foregroundStyle(BP.fg3)
        .tint(BP.fg2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .overlay(alignment: .top) {
            Rectangle().fill(BP.line).frame(height: 1).padding(.horizontal, 12)
        }
    }
}

// Shown while the 3.0.0 folder move waits for Steam or a game to close.
private struct MigrationBanner: View {
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ProgressView().controlSize(.small)
            VStack(alignment: .leading, spacing: 2) {
                Text("Finishing the update to Bridgeplay 3")
                    .font(BP.sans(13, .semibold))
                Text(MigrationLaunch.shared.bannerMessage)
                    .font(BP.sans(12))
                    .foregroundStyle(BP.fg2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(BP.raise)
        .overlay(alignment: .bottom) { Rectangle().fill(BP.line).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}
