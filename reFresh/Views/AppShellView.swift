import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var store: TrackerStore
    @Environment(\.undoManager) private var undoManager
    @State private var pickingDate = false
    @State private var keyboardNavigating = false
    @State private var inputMonitor: Any?

    var body: some View {
        VStack(spacing: 0) {
            header
            if let warning = store.storageWarning { banner(warning) }
            if store.loaded {
                tabBody.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spacer()
            }
        }
        .background(BackdropView(phase: store.activePhase))
        .foregroundStyle(AppTheme.text)
        .tint(AppTheme.cyan)
        .ignoresSafeArea(.container, edges: .top)
        // Focus rings appear once Tab is pressed, not around whatever is first at launch.
        .focusEffectDisabled(!keyboardNavigating)
        .onChange(of: undoManager, initial: true) { _, manager in store.undoManager = manager }
        .onAppear {
            guard inputMonitor == nil else { return }
            inputMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { event in
                let tabKey: UInt16 = 48
                if event.type == .leftMouseDown { keyboardNavigating = false }
                else if event.keyCode == tabKey { keyboardNavigating = true }
                return event
            }
        }
        .onDisappear {
            if let inputMonitor { NSEvent.removeMonitor(inputMonitor) }
            inputMonitor = nil
        }
    }

    private var header: some View {
        HStack(spacing: 18) {
            Text("reFresh").font(.display(16, weight: .bold))
            HStack(spacing: 2) {
                ForEach([AppTab.daily, .pursuits, .habits, .insights]) { tab in
                    let selected = store.selectedTab == tab
                    Button { store.selectedTab = tab } label: {
                        Text(tab.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(selected ? AppTheme.text : AppTheme.mutedText)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(selected ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Spacer()
            if store.loaded && store.selectedTab == .daily { dayControls }
        }
        .padding(.leading, 86)
        .padding(.trailing, 16)
        .frame(height: 56)
    }

    private var dayControls: some View {
        let isToday = store.selectedDateKey == store.todayKey
        let resting = store.displayLog(for: store.selectedDateKey).rest
        return HStack(spacing: 6) {
            if !isToday {
                pill("Back to today", active: false) { store.goToToday() }
            }
            arrow("chevron.left", "Previous day") { store.shiftDate(-1) }
            Button { pickingDate = true } label: {
                Text(DateKeys.formatDisplayDate(store.selectedDateKey, today: store.todayKey))
                    .font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 6)
                    .frame(height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Pick a date")
            .popover(isPresented: $pickingDate, arrowEdge: .bottom) {
                DatePicker("Date", selection: Binding(
                    get: { DateKeys.parseDateKey(store.selectedDateKey) },
                    set: { store.changeDate(to: DateKeys.formatDateKey($0)); pickingDate = false }
                ), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(12)
            }
            arrow("chevron.right", "Next day") { store.shiftDate(1) }
            if isToday && !resting {
                pill(store.showsAllRites ? "Guided day" : "All rites", active: false) { store.showsAllRites.toggle() }
                    .help(store.showsAllRites ? "One step at a time (⌘L)" : "Show every rite at once (⌘L)")
            }
            pill(resting ? "Resting" : "Rest day", active: resting) { store.setRest(!resting) }
                .help(resting ? "End the rest day" : "Mark this as a rest day. It will not break streaks.")
        }
    }

    private func pill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(active ? AppTheme.background : AppTheme.text)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(active ? AppTheme.violet : AppTheme.raised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func arrow(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private func banner(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(AppTheme.magenta)
            Text(message).font(.system(size: 13))
            Spacer()
            Button("Dismiss") { store.storageWarning = nil }.buttonStyle(.plain).foregroundStyle(AppTheme.mutedText)
        }
        .glassPanel(padding: 10)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var tabBody: some View {
        switch store.selectedTab {
        case .daily, .todos: SanctumView()
        case .pursuits: PursuitsView()
        case .habits: CodexView()
        case .insights: InsightsView()
        }
    }
}
