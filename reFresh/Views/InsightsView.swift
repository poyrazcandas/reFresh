import SwiftUI

struct InsightsView: View {
    @EnvironmentObject private var store: TrackerStore

    var body: some View {
        let data = Insights.compute(store.data, today: store.todayKey)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summary(data)
                HistoryGrid()
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 16) {
                        impacts(data)
                        habits
                    }
                    dayLines(data.highlights).frame(width: 380)
                }
            }
            .frame(maxWidth: 1180)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private func panel<Content: View>(_ title: String, _ note: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.display(14))
                Text(note)
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(padding: 16)
    }

    private func empty(_ text: String) -> some View {
        Text(text).font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).padding(.vertical, 6)
    }

    // MARK: Summary

    private func summary(_ data: InsightsPayload) -> some View {
        HStack(spacing: 0) {
            figure("Days logged", "\(data.loggedDays)", "\(data.week.logged) in the last 7")
            figure("Average rating", one(data.averageRating), data.week.averageRating == nil ? "Not rated this week" : "\(one(data.week.averageRating)) in the last 7")
            figure("Full days", "\(data.fullDays)", "Your whole plan, or \(DailyProgress.fullDayTarget) rites")
            figure("Rites this week", "\(data.week.ritesKept)", data.week.rest == 0 ? "No rest days" : "\(data.week.rest) rest day\(data.week.rest == 1 ? "" : "s")")
        }
        .glassPanel(padding: 16)
    }

    private func figure(_ label: String, _ value: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(AppTheme.mutedText)
            Text(value).font(.display(26).monospacedDigit())
            Text(note).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func one(_ value: Double?) -> String { value.map { String(format: "%.1f", $0) } ?? "–" }

    // MARK: Impact

    private func impacts(_ data: InsightsPayload) -> some View {
        panel("What moves your rating",
              "Average rating on days with the rite, minus days without. It shows what goes together, not what causes what.") {
            if data.impacts.isEmpty {
                empty("Needs at least \(Insights.minimumSample) rated days with a rite and \(Insights.minimumSample) without it.")
            } else {
                let scale = max(data.impacts.map { abs($0.difference) }.max() ?? 1, 0.5)
                VStack(spacing: 2) {
                    ForEach(data.impacts) { impactRow($0, scale) }
                }
            }
        }
    }

    private func impactRow(_ item: RiteImpact, _ scale: Double) -> some View {
        let positive = item.difference >= 0
        let text = Int((item.difference * 10).rounded()) == 0 ? "0.0" : "\(positive ? "+" : "−")\(String(format: "%.1f", abs(item.difference)))"
        return HStack(spacing: 10) {
            Text(item.rite.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                .frame(width: 172, alignment: .leading)
            GeometryReader { geo in
                let half = geo.size.width / 2
                let length = max(2, half * abs(item.difference) / scale)
                ZStack(alignment: .leading) {
                    Rectangle().fill(AppTheme.hairline).frame(width: 1).offset(x: half)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(positive ? AppTheme.cyan : AppTheme.magenta)
                        .frame(width: length, height: 10)
                        .offset(x: positive ? half : half - length)
                }
                .frame(maxHeight: .infinity)
            }
            Text(text)
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .frame(width: 40, alignment: .trailing)
            Text("\(item.daysDone) of \(item.daysDone + item.daysMissed) days")
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: 88, alignment: .trailing)
        }
        .frame(height: 26)
        .help("\(one(item.ratingWhenDone)) on days with it, \(one(item.ratingWhenMissed)) on days without")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.rite.title)
        .accessibilityValue("\(text) rating, \(item.daysDone) days")
    }

    // MARK: Habits

    private var habits: some View {
        let strengths = store.strengths, focus = store.focus, automatic = store.automaticIds
        let steps = store.basics
        let others = RiteCatalog.rites
            .filter { !$0.negative && !store.essentials.contains($0.id) && (strengths[$0.id]?.kept ?? 0) > 0 }
            .sorted { strengths[$0.id]?.value ?? 0 > strengths[$1.id]?.value ?? 0 }
        return panel("Habit strength", "It grows and fades slowly, so one miss barely moves it. Most habits take months, anywhere from weeks to most of a year. Rest days are left out.") {
            VStack(spacing: 0) {
                ForEach(steps.sorted { strengths[$0.id]?.value ?? 0 > strengths[$1.id]?.value ?? 0 } + others) { rite in
                    habitRow(rite, strengths[rite.id] ?? .none, focus: focus.contains(rite.id), automatic: automatic.contains(rite.id))
                }
            }
        }
    }

    private func habitRow(_ rite: Rite, _ strength: HabitStrength, focus: Bool, automatic: Bool) -> some View {
        HStack(spacing: 10) {
            Text(rite.title).font(.system(size: 13, weight: .medium)).lineLimit(1).frame(width: 172, alignment: .leading)
            StrengthBar(value: strength.value).frame(height: 6)
            Group {
                if automatic || strength.isStrong {
                    Button { store.setAutomatic(rite.id, !automatic) } label: {
                        HStack(spacing: 4) {
                            if automatic { Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)) }
                            Text(automatic ? "Automatic" : "Automatic now?")
                        }
                        .foregroundStyle(AppTheme.cyan)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(automatic ? "Click if it stopped happening by itself" : "Click if it happens without thinking about it")
                } else {
                    Text(focus ? "Building" : strength.word).foregroundStyle(focus ? AppTheme.text : AppTheme.mutedText)
                }
            }
            .font(.system(size: 12, weight: .medium))
            .frame(width: 106, alignment: .leading)
            Text(strength.total == 0 ? "–" : "\(strength.kept) of \(strength.counted) days")
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: 88, alignment: .trailing)
        }
        .frame(height: 28)
    }

    // MARK: Day lines

    private func dayLines(_ entries: [HighlightEntry]) -> some View {
        panel("Day lines", "The best moments you wrote down. Click one to open that day.") {
            if entries.isEmpty {
                empty("Write a best moment in Sanctum and it will show up here.")
            } else {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(entries) { entry in
                        Button { store.openDay(entry.date) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(DateKeys.formatDisplayDate(entry.date, today: store.todayKey))
                                    Spacer()
                                    if let rating = entry.rating { Text("\(rating) / 10").monospacedDigit() }
                                }
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.mutedText)
                                Text(entry.text)
                                    .font(.system(size: 13))
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

/// The last year of days, coloured by rating. Gaps stay visible.
private struct HistoryGrid: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var width: CGFloat = 1090
    private let gap: CGFloat = 4
    private let weekCount = 52
    private var cell: CGFloat { max(10, (width - gap * CGFloat(weekCount - 1)) / CGFloat(weekCount)) }

    var body: some View {
        let weeks = weeks
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Your last year").font(.display(14))
                    Text("Brighter is a higher rating. Click a day to open it.")
                        .font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                }
                Spacer()
                legend("No entry", AppTheme.raised.opacity(0.5))
                legend("Not rated", AppTheme.haze.opacity(0.45))
                legend("Rest", AppTheme.violet)
                legend("Rated", AppTheme.cyan)
            }
            HStack(alignment: .top, spacing: gap) {
                ForEach(weeks, id: \.self) { start in
                    VStack(alignment: .leading, spacing: gap) {
                        Text(monthLabel(start))
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.mutedText)
                            .fixedSize()
                            .frame(width: cell, height: 14, alignment: .leading)
                        ForEach(0..<7, id: \.self) { day(DateKeys.addDays(start, $0)) }
                    }
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .background(GeometryReader { geo in
                Color.clear.onChange(of: geo.size.width, initial: true) { _, new in width = new }
            })
        }
        .glassPanel(padding: 16)
    }

    private var weeks: [String] {
        let today = store.todayKey
        let monday = DateKeys.addDays(today, -DateKeys.daysFromMonday(DateKeys.parseDateKey(today)))
        return (0..<weekCount).reversed().map { DateKeys.addDays(monday, -$0 * 7) }
    }

    private func monthLabel(_ start: String) -> String {
        guard let day = Int(start.suffix(2)), day <= 7 else { return "" }
        return DateKeys.parseDateKey(start).formatted(.dateTime.month(.abbreviated))
    }

    @ViewBuilder
    private func day(_ key: String) -> some View {
        if key > store.todayKey {
            Color.clear.frame(width: cell, height: cell)
        } else {
            let log = store.log(for: key)
            Button { store.openDay(key) } label: {
                RoundedRectangle(cornerRadius: 3).fill(color(log)).frame(width: cell, height: cell)
            }
            .buttonStyle(.plain)
            .help(label(key, log))
            .accessibilityLabel(label(key, log))
        }
    }

    private func color(_ log: DailyLog) -> Color {
        guard DailyProgress.hasEntry(log) else { return AppTheme.raised.opacity(0.5) }
        if log.rest { return AppTheme.violet }
        guard let rating = log.rating else { return AppTheme.haze.opacity(0.45) }
        return AppTheme.cyan.opacity(0.18 + 0.82 * pow(Double(rating) / 10, 2))
    }

    private func label(_ key: String, _ log: DailyLog) -> String {
        let title = DateKeys.formatDisplayDate(key, today: store.todayKey)
        guard DailyProgress.hasEntry(log) else { return "\(title): no entry" }
        if log.rest { return "\(title): rest day" }
        return "\(title): \(log.rating.map { "\($0) / 10" } ?? "not rated")"
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 11, height: 11)
            Text(title).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
        }
    }
}

struct StrengthBar: View {
    var value: Double

    var body: some View {
        GeometryReader { geo in
            Capsule().fill(AppTheme.raised)
                .overlay(alignment: .leading) {
                    if value > 0.01 { Capsule().fill(AppTheme.cyan).frame(width: max(geo.size.height, geo.size.width * value)) }
                }
        }
        .accessibilityLabel("Strength")
        .accessibilityValue("\(Int((value * 100).rounded())) percent")
    }
}
