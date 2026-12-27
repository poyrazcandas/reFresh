import Foundation

/// The substance behind a rite: why, how, how long, and a version for bad days.
struct RiteGuide: Hashable {
    enum Effort: Hashable { case light, medium, hard }
    enum Kind: Hashable { case workout, stillness }

    struct Step: Hashable {
        var text: String
        /// Minutes inside a guided session. Zero for rites without a timer.
        var minutes: Int = 0
    }

    var why: String
    var steps: [Step]
    var minutes: Int
    var easy: String
    var easyMinutes: Int
    var effort: Effort = .light
    var kind: Kind?
    /// Worth suggesting on almost any day.
    var essential = false
    /// Belongs at the very end of the night.
    var closesDay = false

    var timed: Bool { steps.contains { $0.minutes > 0 } }

    func step(at elapsedMinutes: Double) -> Step? {
        var end = 0.0
        for step in steps {
            end += Double(step.minutes)
            if elapsedMinutes < end { return step }
        }
        return steps.last
    }
}

extension Rite {
    var guide: RiteGuide { RiteGuides.all[id] ?? RiteGuide(why: detail, steps: [], minutes: 5, easy: "Do the smallest version that still counts.", easyMinutes: 2) }
}

extension RiteCatalog {
    static let coffeeID = "e491665b-2c52-4f93-b766-27e5f576590a"
}

enum RiteGuides {
    private static func plain(_ lines: String...) -> [RiteGuide.Step] { lines.map { RiteGuide.Step(text: $0) } }
    private static func timed(_ steps: (Int, String)...) -> [RiteGuide.Step] { steps.map { RiteGuide.Step(text: $0.1, minutes: $0.0) } }

    static let all: [String: RiteGuide] = [
        // Morning
        "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4": RiteGuide(
            why: "Cold water on your face is a clear signal that the day has started, and sunscreen is easiest to keep when it rides along with something you already do.",
            steps: plain("Rinse with cool or lukewarm water.", "Work in a gentle cleanser, then pat dry.", "Cover your face, ears and neck with sunscreen."),
            minutes: 4, easy: "Splash your face and put on sunscreen.", easyMinutes: 1),
        "29f867cb-d114-4b44-8726-4166f59e7716": RiteGuide(
            why: "Supplements only do anything when they are taken consistently. Tying them to breakfast takes remembering out of it.",
            steps: plain("Fill a full glass of water.", "Take what you normally take, at your usual dose.", "Finish the glass."),
            minutes: 2, easy: "Set them next to your cup and take them with your first drink.", easyMinutes: 1),
        "811f066c-cc88-4656-8e7c-f2de212f1cc9": RiteGuide(
            why: "It is short, it is the same every day, and it is hard to argue with. That makes it a good first promise to keep.",
            steps: plain("Water floss along the gum line, top and bottom.", "Brush for two minutes, all sides.", "Spit, but skip the rinse so the fluoride stays."),
            minutes: 5, easy: "Two minutes of brushing. Floss tonight.", easyMinutes: 2, essential: true),
        "rite.sunlight": RiteGuide(
            why: "Bright light early in the day helps set your body clock, which makes it easier to feel awake now and sleepy tonight.",
            steps: timed((1, "Step outside, or open the brightest window."), (7, "Stay in the light. Never look straight at the sun."), (2, "Take a few slow breaths before you go back in.")),
            minutes: 10, easy: "Stand by an open window with your first drink.", easyMinutes: 3, essential: true),
        "rite.bed": RiteGuide(
            why: "One finished thing before anything can go wrong, and a room that looks looked after when you come back to it.",
            steps: plain("Shake out the duvet.", "Pull everything straight.", "Put the pillows back."),
            minutes: 2, easy: "Pull the duvet straight and leave it.", easyMinutes: 1),
        "rite.coldwater": RiteGuide(
            why: "The jolt wakes you up fast, and choosing something uncomfortable on purpose carries into the rest of the morning.",
            steps: plain("Take your normal warm shower.", "Turn it cold for the last 30 to 60 seconds.", "Breathe out slowly until your breath settles.", "Skip it if you are ill or have a heart condition."),
            minutes: 3, easy: "Cold water on your face and wrists.", easyMinutes: 1, effort: .medium),
        "rite.morningstretch": RiteGuide(
            why: "Sleep leaves you stiff. A few minutes of easy movement gets you loose before you sit down for the day.",
            steps: timed((1, "Roll your neck and shoulders slowly."), (2, "Reach up, then fold forward with soft knees."), (1, "Lunge on each side to open the hips."), (1, "Stand tall and take five deep breaths.")),
            minutes: 5, easy: "Reach up, fold down, repeat five times.", easyMinutes: 1),
        // Day
        "3c0e6538-7fda-41a7-b1f7-9784655bcdf5": RiteGuide(
            why: "Few things change your state as reliably as a run. Energy, mood and sleep all tend to follow.",
            steps: timed((5, "Walk, then jog very easily to warm up."), (20, "Run at a pace where you could still talk."), (5, "Walk until your breathing settles.")),
            minutes: 30, easy: "Put your shoes on and jog for ten minutes. Turning back is allowed.", easyMinutes: 10, effort: .hard, kind: .workout),
        "e3cc2f27-78c7-4962-95d7-09194a9e834a": RiteGuide(
            why: "Quiet work with your hands gives a busy mind one simple thing to hold. For many people it is easier than sitting still.",
            steps: timed((2, "Pick one task: plants, cooking, drawing, repairing."), (16, "Do it slowly. No podcast, no phone."), (2, "Stop and look at what you did.")),
            minutes: 20, easy: "Water the plants or wash a few dishes, slowly.", easyMinutes: 5, kind: .stillness),
        "0245dcd9-e641-4bca-9aa7-8f37b6d8da82": RiteGuide(
            why: "You are practicing one move: noticing that you drifted, and coming back. That same move is what focus is made of.",
            steps: timed((1, "Sit upright and let your shoulders drop."), (7, "Follow your breath. When you drift, come back without scolding yourself."), (2, "Let go of the breath and just sit before you get up.")),
            minutes: 10, easy: "Sit and count ten slow breaths, three times.", easyMinutes: 3, kind: .stillness),
        "7c0b4993-e4b0-4e7e-b669-e62e4af419ab": RiteGuide(
            why: "Strength builds from showing up regularly, not from any single heroic session.",
            steps: plain("Warm up for five minutes.", "Do two or three big lifts: a push, a pull, legs.", "Stop each set with a rep or two left.", "Write down what you lifted."),
            minutes: 60, easy: "One set each of push-ups, squats and a plank at home.", easyMinutes: 10, effort: .hard, kind: .workout),
        "e491665b-2c52-4f93-b766-27e5f576590a": RiteGuide(
            why: "Caffeine helps most when you use it on purpose, and early enough that it is gone by bedtime.",
            steps: plain("Have it before early afternoon.", "Drink some water with it.", "Sit down for it, away from the screen."),
            minutes: 10, easy: "Make a small one, or tea.", easyMinutes: 5),
        "741E87EB-1952-4F36-A2B1-D6E30306539A": RiteGuide(
            why: "Keeping time leaves no room for anything else in your head. It is focus practice that does not feel like practice.",
            steps: timed((4, "Warm up with singles and doubles on the pad."), (11, "Work one groove or fill slowly, with a click."), (5, "Play something you love, all the way through.")),
            minutes: 20, easy: "Five minutes on a practice pad or your knees.", easyMinutes: 5, effort: .medium),
        "26303633-ABCC-46C6-B624-E7AC00002003": RiteGuide(
            why: "You get the workout and the people in one go, and a teammate who expects you is hard to cancel on.",
            steps: plain("Message someone and set a time.", "Warm up properly before you start.", "Play.", "Stay ten minutes afterwards and talk."),
            minutes: 60, easy: "Shoot, kick or throw a ball around for a bit.", easyMinutes: 15, effort: .hard, kind: .workout),
        "2ac3a37b-3d1d-4fc9-ad38-819e4e586186": RiteGuide(
            why: "Being short on water can feel like tiredness or a dull head. Spread it out and you will not have to think about it.",
            steps: plain("Fill a bottle and keep it in sight.", "Finish about half by lunch.", "Drink the rest before evening, so it does not wake you."),
            minutes: 5, easy: "One full glass now, one with each meal.", easyMinutes: 1, essential: true),
        "1e1d2058-5271-41b3-a55e-81bd27be4202": RiteGuide(
            why: "Small conversations usually go better than you expect, and every one makes the next easier to start.",
            steps: plain("Pick a low-stakes moment: a queue, a class, a café.", "Ask something about the place you are both in.", "Follow up once on what they say.", "Leave while it is still good."),
            minutes: 10, easy: "Say more than thanks to someone who serves you today.", easyMinutes: 2, effort: .medium),
        "5204b6aa-5c0c-415d-be05-dedb21b7c7cc": RiteGuide(
            why: "A book asks for the kind of long attention that short videos wear down. Twenty minutes a day gets through a surprising number of them.",
            steps: timed((1, "Put your phone in another room."), (17, "Read. If your mind wanders, go back a paragraph."), (2, "Note one line worth keeping.")),
            minutes: 20, easy: "Read two pages.", easyMinutes: 4),
        "rite.deepwork": RiteGuide(
            why: "Hard work needs a run-up. One protected block usually moves more than a day of pieces between messages.",
            steps: timed((3, "Write down the one thing you will finish."), (42, "Work on only that. Park other thoughts on paper."), (5, "Note where you stopped and what comes next.")),
            minutes: 50, easy: "One 15-minute block on the first small piece.", easyMinutes: 15, effort: .medium),
        "rite.meal": RiteGuide(
            why: "A proper meal gives you steadier energy than snacks and coffee, and a real break in the day.",
            steps: plain("Get some protein, something green and something filling.", "Sit down at a table.", "Leave the screen out of it."),
            minutes: 30, easy: "Eggs, yogurt or leftovers, on a plate, sitting down.", easyMinutes: 10, essential: true),
        "rite.walk": RiteGuide(
            why: "Walking loosens up stuck thinking and gives your eyes something further away than a screen.",
            steps: timed((2, "Leave, without a podcast if you can."), (15, "Walk at an easy pace. Look at things far away."), (3, "Slow down on the way back.")),
            minutes: 20, easy: "Once around the block.", easyMinutes: 5),
        "rite.noscroll": RiteGuide(
            why: "The pull to check fades once the phone is out of reach. An hour is long enough to notice the difference.",
            steps: timed((2, "Put the phone in another room, on silent."), (56, "Do anything else. Notice each time you reach for it."), (2, "Decide what you are opening before you pick it up again.")),
            minutes: 60, easy: "Fifteen minutes with the phone in a drawer.", easyMinutes: 15),
        "rite.tidy": RiteGuide(
            why: "Every loose thing in view is a small unfinished task. Clear the ones you can see from where you sit.",
            steps: timed((2, "Collect rubbish and dishes."), (6, "Put away whatever is in sight."), (2, "Wipe down one surface.")),
            minutes: 10, easy: "Clear only the desk.", easyMinutes: 3),
        // Night
        "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e": RiteGuide(
            why: "It takes the day off your skin, and doing it in the same order each night tells you that you are winding down.",
            steps: plain("Wash off sunscreen and the day.", "Pat dry.", "Put on moisturizer."),
            minutes: 4, easy: "Rinse with water and moisturize.", easyMinutes: 1),
        "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b": RiteGuide(
            why: "The night brush matters most, because your mouth makes less saliva while you sleep. It also closes the kitchen.",
            steps: plain("Floss between every tooth.", "Brush for two minutes.", "Nothing but water after this."),
            minutes: 5, easy: "Just brush, two minutes.", easyMinutes: 2, essential: true),
        "9111f7cc-1d71-4fc1-927b-ed632f32d8f5": RiteGuide(
            why: "Slow stretches and long exhales help your body shift out of the day's gear.",
            steps: timed((3, "Fold forward and let your head hang."), (4, "Stretch your hips, about a minute on each side, then switch again."), (3, "Lie on your back and breathe out longer than you breathe in.")),
            minutes: 10, easy: "Lie down with your legs up the wall.", easyMinutes: 3),
        "rite.plan": RiteGuide(
            why: "Open tasks keep running in your head at night. Once they are written down, you can stop holding them.",
            steps: plain("Pick the one thing that would make tomorrow count.", "Decide when you will start it.", "Write it in \"One line for tomorrow\"."),
            minutes: 5, easy: "Write one line for tomorrow.", easyMinutes: 1),
        "rite.screens": RiteGuide(
            why: "Feeds are built to keep you going. A set stopping point protects the hour that decides how you sleep.",
            steps: plain("Set tomorrow's alarm first.", "Plug the phone in outside the bedroom.", "Dim the lights and do something quiet."),
            minutes: 45, easy: "Fifteen minutes without a screen before you sleep.", easyMinutes: 15, essential: true, closesDay: true),
        "rite.journal": RiteGuide(
            why: "Putting a day into words helps you leave it behind, and later you can see patterns you would never remember.",
            steps: plain("What happened that mattered?", "How did it feel?", "What would you keep or change?"),
            minutes: 8, easy: "One true sentence in \"Best moment today\".", easyMinutes: 1),
        "rite.layout": RiteGuide(
            why: "Mornings go better with fewer decisions in them. Do a few of them tonight.",
            steps: plain("Put out your clothes.", "Pack your bag.", "Set up the first thing you will do."),
            minutes: 5, easy: "Just the clothes.", easyMinutes: 1),
        // Weather: no goal here, only what it does and how to recover.
        "rite.doomscroll": RiteGuide(
            why: "It happens to everyone. Marking it is there to explain a foggy day, not to punish you.",
            steps: plain("Put the phone in another room.", "Stand up and look out of a window.", "Do one small thing with your hands."),
            minutes: 5, easy: "Close the app and take five breaths.", easyMinutes: 1),
        "rite.latecaffeine": RiteGuide(
            why: "Caffeine stays in your system for hours, so an afternoon cup can still be working at bedtime.",
            steps: plain("Drink water for the rest of the day.", "Keep tonight's lights low.", "Keep tomorrow's cup before early afternoon."),
            minutes: 5, easy: "Switch to water now.", easyMinutes: 1),
        "rite.satallday": RiteGuide(
            why: "Long stretches of sitting leave you stiff and flat, even on days you train.",
            steps: plain("Stand up now.", "Walk for a few minutes.", "Take your next call or break on your feet."),
            minutes: 5, easy: "Stand and stretch once.", easyMinutes: 1),
    ]
}
