import Foundation

/// One of the things a combo needs. Any of its rites will do.
struct ComboPart: Hashable {
    var title: String
    var riteIds: Set<String>
}

/// Related rites that light the body in their own way once all parts are kept on one day.
/// Worked out from what is ticked: nothing is saved, and the day's score does not change.
struct Combo: Identifiable, Hashable {
    enum Kind: String, CaseIterable {
        case sunrise, clean, fuelled, clearHead, zone, power, circle, maker, landing
    }

    var kind: Kind
    var title: String
    /// Said when it lands.
    var line: String
    var icon: String
    var parts: [ComboPart]
    var id: Kind { kind }

    func missing(_ completed: Set<String>) -> [ComboPart] {
        parts.filter { $0.riteIds.isDisjoint(with: completed) }
    }

    /// This many on one day make the whole body radiant.
    static let radiantCount = 3

    static func active(_ completed: Set<String>) -> [Combo] {
        all.filter { $0.missing(completed).isEmpty }
    }

    /// Begun, with one part left.
    static func close(_ completed: Set<String>) -> [Combo] {
        all.filter { $0.missing(completed).count == 1 }
    }

    /// The combo that ticking this rite would finish.
    static func finished(by riteId: String, _ completed: Set<String>) -> Combo? {
        guard !completed.contains(riteId) else { return nil }
        return close(completed).first { $0.missing(completed).first?.riteIds.contains(riteId) == true }
    }

    static let all: [Combo] = [
        Combo(kind: .sunrise, title: "Sunrise", line: "The day starts on your terms.", icon: "sunrise.fill", parts: [
            ComboPart(title: "Light or air", riteIds: ["rite.sunlight", "rite.morningwalk"]),
            ComboPart(title: "Bed or clothes", riteIds: ["rite.bed", "rite.dress"]),
            ComboPart(title: "A clear start", riteIds: ["rite.phonefree", "rite.intention", "rite.gratitude", "rite.dayahead"]),
        ]),
        Combo(kind: .clean, title: "Squeaky clean", line: "Fresh from head to toe.", icon: "bubbles.and.sparkles.fill", parts: [
            ComboPart(title: "Shower", riteIds: ["rite.shower", "rite.warmshower", "rite.coldwater"]),
            ComboPart(title: "Teeth", riteIds: ["811f066c-cc88-4656-8e7c-f2de212f1cc9", "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b"]),
            ComboPart(title: "Face", riteIds: ["a7ee3d5e-a056-44bc-8b32-ae6f741c81f4", "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e"]),
        ]),
        Combo(kind: .fuelled, title: "Fuelled", line: "The tank is full.", icon: "drop.halffull", parts: [
            ComboPart(title: "Water", riteIds: ["2ac3a37b-3d1d-4fc9-ad38-819e4e586186"]),
            ComboPart(title: "A real meal", riteIds: ["rite.meal", "rite.cook", "rite.eattogether"]),
            ComboPart(title: "Something good", riteIds: ["rite.greens", "rite.breakfast", "29f867cb-d114-4b44-8726-4166f59e7716"]),
        ]),
        Combo(kind: .clearHead, title: "Clear head", line: "The fog has nowhere to sit.", icon: "circle.hexagonpath.fill", parts: [
            ComboPart(title: "Stillness", riteIds: ["0245dcd9-e641-4bca-9aa7-8f37b6d8da82", "e3cc2f27-78c7-4962-95d7-09194a9e834a", "rite.breathing", "rite.sleepbreath"]),
            ComboPart(title: "Less screen", riteIds: ["rite.noscroll", "rite.phonefree", "rite.screens"]),
            ComboPart(title: "Outside or a page", riteIds: ["rite.walk", "rite.morningwalk", "rite.sitoutside", "rite.hike", "5204b6aa-5c0c-415d-be05-dedb21b7c7cc", "rite.readbed"]),
        ]),
        Combo(kind: .zone, title: "In the zone", line: "Every signal points one way.", icon: "bolt.fill", parts: [
            ComboPart(title: "Focused work", riteIds: ["rite.deepwork", "rite.study", "rite.sideproject"]),
            ComboPart(title: "Something you put off", riteIds: ["rite.hardthing", "rite.inbox", "rite.money", "rite.errand"]),
            ComboPart(title: "Direction", riteIds: ["rite.priorities", "rite.intention", "rite.dayahead", "rite.plan"]),
        ]),
        Combo(kind: .power, title: "Powerhouse", line: "Worked hard, cared for well.", icon: "figure.strengthtraining.traditional", parts: [
            ComboPart(title: "Sports", riteIds: [
                "3c0e6538-7fda-41a7-b1f7-9784655bcdf5", "7c0b4993-e4b0-4e7e-b669-e62e4af419ab", "26303633-ABCC-46C6-B624-E7AC00002003",
                "rite.morningworkout", "rite.cycling", "rite.swimming", "rite.homeworkout", "rite.football", "rite.basketball", "rite.racket",
                "rite.climbing", "rite.hike", "rite.dance", "rite.martialarts",
            ]),
            ComboPart(title: "Stretching", riteIds: ["9111f7cc-1d71-4fc1-927b-ed632f32d8f5", "rite.morningstretch", "rite.yoga", "rite.movebreak"]),
            ComboPart(title: "Water", riteIds: ["2ac3a37b-3d1d-4fc9-ad38-819e4e586186"]),
        ]),
        Combo(kind: .circle, title: "Warm circle", line: "You reached out, and it shows.", icon: "person.2.wave.2.fill", parts: [
            ComboPart(title: "Time together", riteIds: ["rite.meetup", "rite.eattogether", "1e1d2058-5271-41b3-a55e-81bd27be4202"]),
            ComboPart(title: "A word", riteIds: ["rite.message", "rite.call", "rite.talkday"]),
            ComboPart(title: "Kindness", riteIds: ["rite.help", "rite.compliment"]),
        ]),
        Combo(kind: .maker, title: "Maker", line: "Something exists that did not before.", icon: "paintpalette.fill", parts: [
            ComboPart(title: "Make", riteIds: ["741E87EB-1952-4F36-A2B1-D6E30306539A", "rite.music", "rite.draw", "rite.write", "rite.photo", "rite.craft"]),
            ComboPart(title: "Take in", riteIds: ["rite.album", "rite.learn", "rite.language", "5204b6aa-5c0c-415d-be05-dedb21b7c7cc", "rite.film", "rite.softmusic"]),
            ComboPart(title: "Room to work", riteIds: ["rite.tidy", "rite.noscroll", "rite.clean"]),
        ]),
        Combo(kind: .landing, title: "Soft landing", line: "Nothing left to do but sleep.", icon: "moon.stars.fill", parts: [
            ComboPart(title: "Bed on time", riteIds: ["rite.bedontime"]),
            ComboPart(title: "Lights down", riteIds: ["rite.screens", "rite.dimlights", "rite.readbed"]),
            ComboPart(title: "Unwind", riteIds: ["9111f7cc-1d71-4fc1-927b-ed632f32d8f5", "rite.sleepbreath", "rite.tea", "rite.softmusic", "rite.journal", "rite.warmshower"]),
        ]),
    ]
}
