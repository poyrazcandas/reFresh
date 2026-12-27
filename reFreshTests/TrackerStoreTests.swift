import XCTest

/// Runs against a throwaway folder. The app's sources are compiled into this bundle, so the
/// app never launches and the real tracker is never opened.
@MainActor
final class TrackerStoreTests: XCTestCase {
    private var folder: URL!
    private var trackerURL: URL { folder.appendingPathComponent("tracker.json") }
    private let meditation = "0245dcd9-e641-4bca-9aa7-8f37b6d8da82"

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("reFreshTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: folder) }

    private func openStore() async throws -> TrackerStore {
        let store = TrackerStore(directory: folder, importsLegacyData: false)
        for _ in 0..<200 where !store.loaded { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(store.loaded)
        return store
    }

    private func saved() throws -> TrackerData {
        try JSONDecoder().decode(TrackerData.self, from: Data(contentsOf: trackerURL))
    }

    private func seed(_ logs: [DailyLog], at url: URL? = nil) throws {
        let data = TrackerData(habits: [], logs: Dictionary(uniqueKeysWithValues: logs.map { ($0.date, $0) }), todos: [], todoTags: [], calendarSources: [])
        try JSONEncoder().encode(data).write(to: url ?? trackerURL)
    }

    func testEditingAnOldDayKeepsRetiredHabits() async throws {
        try seed([DailyLog(date: "2026-05-24", completedHabitIds: ["retired-habit", "__complete-todos__"], highlight: "Kept")])
        let store = try await openStore()
        store.toggleHabit(meditation, dateKey: "2026-05-24")
        store.flushBeforeQuit()
        let log = try XCTUnwrap(saved().logs["2026-05-24"])
        XCTAssertEqual(log.completedHabitIds, ["retired-habit", "__complete-todos__", meditation])
        XCTAssertEqual(log.highlight, "Kept")
        XCTAssertEqual(store.displayLog(for: "2026-05-24").completedHabitIds, [meditation])
    }

    func testTextTypedJustBeforeQuittingIsSaved() async throws {
        let store = try await openStore()
        store.setHighlight("last words", dateKey: "2026-12-27")
        store.flushBeforeQuit()
        XCTAssertEqual(try saved().logs["2026-12-27"]?.highlight, "last words")
    }

    func testUnreadableFileIsKeptAndBackupRestored() async throws {
        try Data("{broken".utf8).write(to: trackerURL)
        try seed([DailyLog(date: "2026-05-24", rating: 9)], at: folder.appendingPathComponent("tracker.backup.json"))
        let store = try await openStore()
        store.flushBeforeQuit()
        XCTAssertEqual(store.logs["2026-05-24"]?.rating, 9)
        XCTAssertNotNil(store.storageWarning)
        let aside = try FileManager.default.contentsOfDirectory(atPath: folder.path).first { $0.hasPrefix("tracker.unreadable-") }
        XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent(XCTUnwrap(aside)), encoding: .utf8), "{broken")
    }

    func testPlanIsSavedAndUndone() async throws {
        let store = try await openStore()
        let undo = UndoManager()
        store.undoManager = undo
        let plan = DayPlan(sleep: .low, energy: .high, aims: [.calm], riteIds: ["rite.bed", "rite.walk", "rite.plan"], setAsideIds: ["rite.walk"])
        store.setPlan(plan, dateKey: "2026-12-20")
        store.toggleHabit("rite.bed", dateKey: "2026-12-20")
        store.flushBeforeQuit()
        XCTAssertEqual(try saved().logs["2026-12-20"]?.plan, plan)
        undo.undo()
        XCTAssertNil(store.log(for: "2026-12-20").plan)
    }

    func testChosenBasicsAreSavedAndMoveInTodaysPlan() async throws {
        let store = try await openStore()
        XCTAssertEqual(store.essentials, Set(RiteCatalog.defaultEssentials))
        store.setPlan(DayPlan(sleep: .middle, energy: .middle, aims: [.fog], riteIds: ["rite.shower", "rite.plan"], bonusIds: ["rite.screens"]), dateKey: store.todayKey)

        store.setEssential("rite.screens", true)
        XCTAssertEqual(store.log(for: store.todayKey).plan?.riteIds.contains("rite.screens"), true)
        XCTAssertEqual(store.log(for: store.todayKey).plan?.bonusIds, [])
        store.setEssential("rite.shower", false)
        XCTAssertEqual(store.log(for: store.todayKey).plan?.riteIds.contains("rite.shower"), false)
        XCTAssertFalse(store.basics.contains { $0.id == "rite.shower" })
        store.flushBeforeQuit()
        XCTAssertEqual(Set(try saved().essentialIds ?? []), store.essentials)

        store.setEssentialIds(nil)
        XCTAssertEqual(store.essentials, Set(RiteCatalog.defaultEssentials))
    }

    func testSessionStaysInsideItsSteps() async throws {
        let store = try await openStore()
        let rite = try XCTUnwrap(RiteCatalog.rite(id: "rite.walk"))
        store.startSession(rite)
        store.moveSession(by: -1)
        XCTAssertEqual(store.session?.step, 0)
        for _ in 0..<9 { store.moveSession(by: 1) }
        XCTAssertEqual(store.session?.step, rite.guide.steps.count - 1)
        store.toggleHabit(rite.id)
        XCTAssertNil(store.session, "Ticking the rite ends its session")
    }

    func testAPlanThatCannotBeReadDoesNotLoseTheDay() async throws {
        let json = #"{"logs":{"2026-12-20":{"date":"2026-12-20","completedHabitIds":["rite.bed"],"rating":7,"plan":{"aim":"future"}}}}"#
        try Data(json.utf8).write(to: trackerURL)
        let store = try await openStore()
        XCTAssertNil(store.storageWarning)
        XCTAssertNil(store.log(for: "2026-12-20").plan)
        XCTAssertEqual(store.log(for: "2026-12-20").rating, 7)
    }

    func testUndoAndRedo() async throws {
        let store = try await openStore()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        func step(_ change: () -> Void) { undo.beginUndoGrouping(); change(); undo.endUndoGrouping() }
        let day = "2026-12-20"
        step { store.toggleHabit(meditation, dateKey: day) }
        step { store.setRating(8, dateKey: day) }
        step { store.setRest(true, dateKey: day) }
        undo.undo()
        XCTAssertFalse(store.log(for: day).rest)
        undo.undo()
        XCTAssertNil(store.log(for: day).rating)
        undo.undo()
        XCTAssertEqual(store.log(for: day).completedHabitIds, [])
        XCTAssertEqual(store.selectedDateKey, day)
        undo.redo(); undo.redo()
        XCTAssertEqual(store.log(for: day).completedHabitIds, [meditation])
        XCTAssertEqual(store.log(for: day).rating, 8)
    }
}
