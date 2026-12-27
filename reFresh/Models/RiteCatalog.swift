import Foundation

enum RiteSlot: String, Codable, Hashable {
    case morning
    case day
    case night
    case weather
}

/// The kinds of things a block is sorted into.
enum RiteCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case wake, care, food, movement, work, mind, people, creative, home, windDown, prepare, weather

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wake: return "Wake up"
        case .care: return "Body care"
        case .food: return "Food & drink"
        case .movement: return "Sports & movement"
        case .work: return "Work & study"
        case .mind: return "Mind"
        case .people: return "People"
        case .creative: return "Creative"
        case .home: return "Home & errands"
        case .windDown: return "Wind down"
        case .prepare: return "Get ready"
        case .weather: return "Weather"
        }
    }

    /// Short enough to sit at the end of a row.
    var shortTitle: String {
        switch self {
        case .care: return "Body care"
        case .food: return "Food"
        case .movement: return "Sports"
        case .work: return "Work"
        case .home: return "Home"
        default: return title
        }
    }

    /// The ones worth asking for by name, with a label short enough for a button.
    static let requestable: [RiteCategory] = [.movement, .work, .mind, .people, .creative, .home]
}

struct StatDelta: Hashable {
    var fog: Int = 0
    var energy: Int = 0
    var focus: Int = 0
    var body: Int = 0
    var calm: Int = 0
    var social: Int = 0
    var discipline: Int = 0
}

struct Rite: Identifiable, Hashable {
    var id: String
    var title: String
    var detail: String
    var slot: RiteSlot
    var category: RiteCategory
    var icon: String
    var effects: StatDelta
    var negative: Bool = false

    var habitCategory: HabitCategory {
        switch slot {
        case .morning: return .morning
        case .day, .weather: return .dayHabits
        case .night: return .night
        }
    }

    var asHabit: Habit {
        Habit(id: id, title: title, category: habitCategory)
    }
}

extension Rite {
    /// For the small tiles of the daily basics.
    var shortTitle: String {
        switch id {
        case "811f066c-cc88-4656-8e7c-f2de212f1cc9": return "Brush teeth"
        case "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4": return "Face, sunscreen"
        case "rite.shower": return "Shower"
        case "rite.meal": return "Real meal"
        case "2ac3a37b-3d1d-4fc9-ad38-819e4e586186": return "2L water"
        case "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b": return "Night brush"
        case "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e": return "Face, lip balm"
        case "rite.bedontime": return "Bed on time"
        case "29f867cb-d114-4b44-8726-4166f59e7716": return "Vitamins"
        case "rite.noscroll": return "No scrolling"
        default: return title
        }
    }
}

enum RiteCatalog {
    static let rites: [Rite] = morning + day + night + weather

    static let morning: [Rite] = [
        Rite(id: "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4", title: "Face wash + sunscreen", detail: "Wake the skin. Start clean.", slot: .morning, category: .care, icon: "drop.fill", effects: StatDelta(fog: -4, body: 6, discipline: 4)),
        Rite(id: "29f867cb-d114-4b44-8726-4166f59e7716", title: "Vitamins + creatine", detail: "Fuel the system.", slot: .morning, category: .food, icon: "pills.fill", effects: StatDelta(fog: -8, energy: 10, body: 8)),
        Rite(id: "811f066c-cc88-4656-8e7c-f2de212f1cc9", title: "Brush + water floss", detail: "Small rite, real discipline.", slot: .morning, category: .care, icon: "drop.circle.fill", effects: StatDelta(body: 4, discipline: 6)),
        Rite(id: "rite.sunlight", title: "Get sunlight", detail: "Open the day outside or by a window.", slot: .morning, category: .wake, icon: "sun.max.fill", effects: StatDelta(fog: -10, energy: 8, calm: 6)),
        Rite(id: "rite.bed", title: "Make the bed", detail: "First finished thing of the day.", slot: .morning, category: .wake, icon: "bed.double.fill", effects: StatDelta(calm: 4, discipline: 10)),
        Rite(id: "rite.coldwater", title: "Cold water or shower", detail: "Shock the fog loose.", slot: .morning, category: .wake, icon: "snowflake", effects: StatDelta(fog: -12, energy: 12, focus: 6)),
        Rite(id: "rite.morningstretch", title: "Morning stretch", detail: "Wake the nerves.", slot: .morning, category: .movement, icon: "figure.walk", effects: StatDelta(fog: -4, body: 10, calm: 6)),
    ] + MoreRites.rites(.morning)

    static let day: [Rite] = [
        Rite(id: "3c0e6538-7fda-41a7-b1f7-9784655bcdf5", title: "Running", detail: "Clear the head with miles.", slot: .day, category: .movement, icon: "figure.run", effects: StatDelta(fog: -8, energy: 14, body: 16, calm: 6)),
        Rite(id: "e3cc2f27-78c7-4962-95d7-09194a9e834a", title: "Meditative activity", detail: "Garden, slow hands, quiet mind.", slot: .day, category: .mind, icon: "leaf.fill", effects: StatDelta(fog: -12, focus: 8, calm: 16)),
        Rite(id: "0245dcd9-e641-4bca-9aa7-8f37b6d8da82", title: "Meditation", detail: "Sit. Watch the fog thin.", slot: .day, category: .mind, icon: "brain.head.profile", effects: StatDelta(fog: -16, focus: 16, calm: 18)),
        Rite(id: "7c0b4993-e4b0-4e7e-b669-e62e4af419ab", title: "Gym workout", detail: "Load the body.", slot: .day, category: .movement, icon: "dumbbell.fill", effects: StatDelta(fog: -6, energy: 16, body: 20, discipline: 8)),
        Rite(id: "e491665b-2c52-4f93-b766-27e5f576590a", title: "Coffee or variant", detail: "A clean lift, not a spiral.", slot: .day, category: .food, icon: "cup.and.saucer.fill", effects: StatDelta(fog: -14, energy: 14, focus: 10, calm: -4)),
        Rite(id: "741E87EB-1952-4F36-A2B1-D6E30306539A", title: "Play drums", detail: "Rhythm as focus practice.", slot: .day, category: .creative, icon: "music.note", effects: StatDelta(fog: -6, energy: 8, focus: 12, calm: 8)),
        Rite(id: "26303633-ABCC-46C6-B624-E7AC00002003", title: "Sports", detail: "Move with other people.", slot: .day, category: .movement, icon: "sportscourt.fill", effects: StatDelta(fog: -6, energy: 12, body: 14, social: 10)),
        Rite(id: "2ac3a37b-3d1d-4fc9-ad38-819e4e586186", title: "Drink 2L water", detail: "Steady water, steady head.", slot: .day, category: .food, icon: "waterbottle.fill", effects: StatDelta(fog: -8, energy: 8, focus: 6, body: 10)),
        Rite(id: "1e1d2058-5271-41b3-a55e-81bd27be4202", title: "Talk to someone new", detail: "Leave the cave for a while.", slot: .day, category: .people, icon: "person.2.fill", effects: StatDelta(calm: 4, social: 18, discipline: 4)),
        Rite(id: "5204b6aa-5c0c-415d-be05-dedb21b7c7cc", title: "Read a book", detail: "Long attention, on purpose.", slot: .day, category: .mind, icon: "book.fill", effects: StatDelta(fog: -10, focus: 16, calm: 8)),
        Rite(id: "rite.deepwork", title: "Deep work block", detail: "One hard thing, undistracted.", slot: .day, category: .work, icon: "laptopcomputer", effects: StatDelta(fog: -6, focus: 18, discipline: 14)),
        Rite(id: "rite.meal", title: "Eat a real meal", detail: "Not just caffeine and luck.", slot: .day, category: .food, icon: "fork.knife", effects: StatDelta(fog: -6, energy: 12, body: 8)),
        Rite(id: "rite.walk", title: "Walk outside", detail: "Let the day have air.", slot: .day, category: .movement, icon: "figure.walk", effects: StatDelta(fog: -8, energy: 8, body: 8, calm: 10)),
        Rite(id: "rite.noscroll", title: "One hour without scrolling", detail: "Protect the attention span.", slot: .day, category: .mind, icon: "iphone.slash", effects: StatDelta(fog: -12, focus: 12, discipline: 12)),
        Rite(id: "rite.tidy", title: "Tidy the space", detail: "Clear room, clearer head.", slot: .day, category: .home, icon: "sparkles", effects: StatDelta(fog: -6, calm: 10, discipline: 8)),
    ] + MoreRites.rites(.day)

    static let night: [Rite] = [
        Rite(id: "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e", title: "Face wash + lip protection", detail: "Close the day on the skin.", slot: .night, category: .care, icon: "mouth.fill", effects: StatDelta(body: 6, calm: 4, discipline: 4)),
        Rite(id: "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b", title: "Night brush + floss", detail: "Same small rite, still counts.", slot: .night, category: .care, icon: "drop.circle.fill", effects: StatDelta(body: 4, discipline: 6)),
        Rite(id: "9111f7cc-1d71-4fc1-927b-ed632f32d8f5", title: "Stretching", detail: "Let the body come down.", slot: .night, category: .windDown, icon: "figure.walk", effects: StatDelta(fog: -6, body: 12, calm: 10)),
        Rite(id: "rite.plan", title: "Plan tomorrow", detail: "Give the next day a spine.", slot: .night, category: .prepare, icon: "calendar", effects: StatDelta(fog: -4, focus: 6, discipline: 12)),
        Rite(id: "rite.screens", title: "Screens down", detail: "Stop feeding the fog.", slot: .night, category: .windDown, icon: "moon.zzz.fill", effects: StatDelta(fog: -10, focus: 6, calm: 12)),
        Rite(id: "rite.journal", title: "Write the day down", detail: "One true line is enough.", slot: .night, category: .windDown, icon: "pencil", effects: StatDelta(fog: -6, calm: 10, discipline: 6)),
        Rite(id: "rite.layout", title: "Lay out tomorrow", detail: "Clothes, bag, first move.", slot: .night, category: .prepare, icon: "bag.fill", effects: StatDelta(calm: 6, discipline: 10)),
    ] + MoreRites.rites(.night)

    static let weather: [Rite] = [
        Rite(id: "rite.doomscroll", title: "Doomscrolled", detail: "Fog thickens when the feed wins.", slot: .weather, category: .weather, icon: "cloud.fog.fill", effects: StatDelta(fog: 16, focus: -12, calm: -8, discipline: -10), negative: true),
        Rite(id: "rite.latecaffeine", title: "Late caffeine", detail: "A second wind that steals the night.", slot: .weather, category: .weather, icon: "bolt.fill", effects: StatDelta(fog: 8, energy: 6, focus: -4, calm: -12), negative: true),
        Rite(id: "rite.satallday", title: "Sat most of the day", detail: "The body goes quiet.", slot: .weather, category: .weather, icon: "figure.stand", effects: StatDelta(fog: 8, energy: -10, body: -14), negative: true),
    ] + MoreRites.rites(.weather)

    static var habits: [Habit] { rites.filter { !$0.negative }.map(\.asHabit) }

    /// What most days need whatever else happens. The user can change the set.
    static let defaultEssentials: [String] = [
        "811f066c-cc88-4656-8e7c-f2de212f1cc9", // Brush + water floss
        "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4", // Face wash + sunscreen
        "rite.shower",
        "rite.meal",
        "2ac3a37b-3d1d-4fc9-ad38-819e4e586186", // Drink 2L water
        "0245dcd9-e641-4bca-9aa7-8f37b6d8da82", // Meditation
        "9111f7cc-1d71-4fc1-927b-ed632f32d8f5", // Stretching
        "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b", // Night brush + floss
        "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e", // Face wash + lip protection
        "rite.bedontime",
    ]

    static var ids: Set<String> { Set(rites.map(\.id)) }

    static func rite(id: String) -> Rite? {
        rites.first { $0.id == id }
    }

    /// Rites sorted into categories, in a fixed order, without empty ones.
    static func grouped(_ rites: [Rite]) -> [(category: RiteCategory, rites: [Rite])] {
        RiteCategory.allCases.compactMap { category in
            let matching = rites.filter { $0.category == category }
            return matching.isEmpty ? nil : (category, matching)
        }
    }

    static func rites(slot: RiteSlot) -> [Rite] {
        rites.filter { $0.slot == slot }
    }
}
