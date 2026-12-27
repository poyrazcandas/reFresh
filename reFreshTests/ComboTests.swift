import AppKit
import XCTest

final class ComboTests: XCTestCase {
    private let teeth = "811f066c-cc88-4656-8e7c-f2de212f1cc9"
    private let nightFace = "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e"

    func testEveryComboCanBeFinishedWithRealRites() {
        XCTAssertEqual(Combo.all.map(\.kind), Combo.Kind.allCases)
        for combo in Combo.all {
            XCTAssertEqual(combo.parts.count, 3, combo.title)
            XCTAssertNotNil(NSImage(systemSymbolName: combo.icon, accessibilityDescription: nil), combo.icon)
            var seen: Set<String> = []
            for part in combo.parts {
                XCTAssertFalse(part.riteIds.isEmpty, part.title)
                XCTAssertTrue(part.riteIds.isSubset(of: RiteCatalog.ids), "\(combo.title), \(part.title)")
                XCTAssertTrue(part.riteIds.allSatisfy { RiteCatalog.rite(id: $0)?.negative == false }, part.title)
                XCTAssertTrue(seen.isDisjoint(with: part.riteIds), "One rite must not fill two parts of \(combo.title)")
                seen.formUnion(part.riteIds)
            }
            XCTAssertTrue(Combo.active(Set(combo.parts.compactMap(\.riteIds.first))).contains(combo))
        }
    }

    func testComboLandsWithItsLastPartAndLeavesWithIt() {
        XCTAssertEqual(Combo.active([]), [])
        XCTAssertEqual(Combo.close([]), [])
        let two: Set = ["rite.shower", teeth]
        XCTAssertFalse(Combo.active(two).contains { $0.kind == .clean })
        XCTAssertEqual(Combo.close(two).map(\.kind), [.clean])
        XCTAssertEqual(Combo.finished(by: nightFace, two)?.kind, .clean)
        XCTAssertNil(Combo.finished(by: "rite.warmshower", two), "A second shower is not the missing part")
        XCTAssertTrue(Combo.active(two.union([nightFace])).contains { $0.kind == .clean })
        XCTAssertNil(Combo.finished(by: nightFace, two.union([nightFace])))
    }

    func testTheDailyBasicsAloneReachHygiene() {
        XCTAssertTrue(Combo.active(Set(RiteCatalog.defaultEssentials)).contains { $0.kind == .clean })
    }
}
