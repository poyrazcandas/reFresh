import SwiftUI

/// Set once, then forgotten: the routines, the weekly targets and the usual bedtime.
struct SetupView: View {
    @EnvironmentObject private var store: TrackerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Your setup").font(.display(17))
                Spacer()
                GuideButton(title: "Done", role: .primary) { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(20)
            Divider().overlay(AppTheme.hairline)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    section("Sleep", "The same times every day matter most. Coffee and training are timed from your bedtime.") {
                        time("In bed by", \.bed)
                        time("Up at", \.wake)
                        row("No coffee before bed") {
                            Stepper("\(store.sleep.coffeeGap) hours", value: Binding(get: { store.sleep.coffeeGap }, set: { var next = store.sleep; next.coffeeGap = $0; store.setSleep(next) }), in: 4...12)
                                .monospacedDigit()
                        }
                    }
                    section("Each week", "Together they should come to about 150 minutes of movement, with strength on two days.") {
                        ForEach(store.weekly) { weekly($0) }
                        addMenu("Add an activity", RiteCatalog.rites.filter { rite in !rite.negative && !store.essentials.contains(rite.id) && !store.weekly.contains { $0.riteId == rite.id } }) { rite in
                            store.setWeekly(store.weekly + [WeeklyTarget(riteId: rite.id, times: 1)])
                        }
                    }
                    section("Routines", "Each step is the cue for the next, so put them in the order you really do them.") {
                        ForEach(DayPhase.allCases) { routine($0) }
                    }
                }
                .padding(20)
            }
        }
        .frame(width: 480, height: 640)
        .background(AppTheme.card)
        .foregroundStyle(AppTheme.text)
        .preferredColorScheme(.dark)
    }

    private func section<Content: View>(_ title: String, _ note: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.display(14))
            Text(note).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).fixedSize(horizontal: false, vertical: true).padding(.bottom, 4)
            content()
        }
    }

    private func routine(_ phase: DayPhase) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label(phase.title, systemImage: phase.symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(AppTheme.mutedText)
                Spacer()
                addMenu("Add", RiteCatalog.rites.filter { !$0.negative && !store.essentials.contains($0.id) }) { store.setEssential($0.id, true, in: phase) }
            }
            .frame(height: 30)
            ForEach(store.routines.steps(phase)) { rite in
                row(rite.title) {
                    icon("chevron.up", "Move \(rite.title) up") { store.moveStep(rite.id, up: true) }
                    icon("chevron.down", "Move \(rite.title) down") { store.moveStep(rite.id, up: false) }
                    icon("xmark", "Remove \(rite.title)") { store.setEssential(rite.id, false) }
                }
            }
        }
    }

    private func weekly(_ target: WeeklyTarget) -> some View {
        row(target.rite?.title ?? "") {
            Stepper("\(target.times)×", value: Binding(get: { target.times }, set: { times in
                store.setWeekly(store.weekly.map { $0.riteId == target.riteId ? WeeklyTarget(riteId: $0.riteId, times: times) : $0 })
            }), in: 1...7)
            .monospacedDigit()
            icon("xmark", "Remove \(target.rite?.title ?? "")") { store.setWeekly(store.weekly.filter { $0.riteId != target.riteId }) }
        }
    }

    private func time(_ title: String, _ part: WritableKeyPath<SleepWindow, Int>) -> some View {
        row(title) {
            DatePicker(title, selection: Binding(
                get: { Calendar.current.date(bySettingHour: store.sleep[keyPath: part] / 60, minute: store.sleep[keyPath: part] % 60, second: 0, of: Date()) ?? Date() },
                set: { date in
                    let clock = Calendar.current.dateComponents([.hour, .minute], from: date)
                    var next = store.sleep
                    next[keyPath: part] = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
                    store.setSleep(next)
                }
            ), displayedComponents: .hourAndMinute)
            .labelsHidden()
        }
    }

    private func row<Content: View>(_ title: String, @ViewBuilder controls: () -> Content) -> some View {
        HStack(spacing: 2) {
            Text(title).font(.system(size: 13, weight: .medium))
            Spacer()
            controls().font(.system(size: 13))
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.bottom, 3)
    }

    private func icon(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .bold)).foregroundStyle(AppTheme.mutedText).frame(width: 26, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private func addMenu(_ title: String, _ rites: [Rite], pick: @escaping (Rite) -> Void) -> some View {
        Menu(title) {
            ForEach(RiteCatalog.grouped(rites), id: \.category) { group in
                Menu(group.category.title) { ForEach(group.rites) { rite in Button(rite.title) { pick(rite) } } }
            }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(AppTheme.cyan)
    }
}
