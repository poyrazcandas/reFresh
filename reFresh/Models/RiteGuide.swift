import Foundation

/// The substance behind a rite: why, how, and a version for bad days.
struct RiteGuide: Hashable {
    enum Effort: Hashable { case light, medium, hard }
    enum Kind: Hashable { case workout, stillness }

    var why: String
    var steps: [String]
    /// Worth walking through one step at a time.
    var guided = false
    var easy: String
    var effort: Effort = .light
    var kind: Kind?
    /// Spread over the whole day, so it is never the urgent next thing.
    var allDay = false
    /// Belongs at the very end of the night.
    var closesDay = false
    /// Does not suit the evening: it needs daylight, open shops or a long time before bed.
    var daytimeOnly = false
    /// Needs gear, a venue or a skill, so it is only suggested to someone who has done it.
    var special = false
}

extension Rite {
    var guide: RiteGuide { RiteGuides.all[id] ?? RiteGuide(why: detail, steps: [], easy: "Do the smallest version that still counts.") }
}

extension RiteCatalog {
    static let coffeeID = "e491665b-2c52-4f93-b766-27e5f576590a"
}

enum RiteGuides {
    static let all: [String: RiteGuide] = written.merging(MoreRites.guides) { first, _ in first }

    private static let written: [String: RiteGuide] = [
        // Morning
        "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4": RiteGuide(
            why: "Cold water on your face is a clear signal that the day has started, and sunscreen is easiest to keep when it rides along with something you already do.",
            steps: ["Rinse with cool or lukewarm water.", "Work in a gentle cleanser, then pat dry.", "Cover your face, ears and neck with sunscreen."],
            easy: "Splash your face and put on sunscreen."),
        "29f867cb-d114-4b44-8726-4166f59e7716": RiteGuide(
            why: "Supplements only do anything when they are taken consistently. Tying them to breakfast takes remembering out of it.",
            steps: ["Fill a full glass of water.", "Take what you normally take, at your usual dose.", "Finish the glass."],
            easy: "Set them next to your cup and take them with your first drink."),
        "811f066c-cc88-4656-8e7c-f2de212f1cc9": RiteGuide(
            why: "It is short, it is the same every day, and it is hard to argue with. That makes it a good first promise to keep.",
            steps: ["Water floss along the gum line, top and bottom.", "Brush for two minutes, all sides.", "Spit, but skip the rinse so the fluoride stays."],
            easy: "Two minutes of brushing. Floss tonight."),
        "rite.sunlight": RiteGuide(
            why: "Bright light early in the day helps set your body clock, which makes it easier to feel awake now and sleepy tonight.",
            steps: ["Step outside, or open the brightest window.", "Stay in the light. Never look straight at the sun.", "Take a few slow breaths before you go back in."], guided: true,
            easy: "Stand by an open window with your first drink."),
        "rite.bed": RiteGuide(
            why: "One finished thing before anything can go wrong, and a room that looks looked after when you come back to it.",
            steps: ["Shake out the duvet.", "Pull everything straight.", "Put the pillows back."],
            easy: "Pull the duvet straight and leave it."),
        "rite.coldwater": RiteGuide(
            why: "The jolt wakes you up fast. That is the honest reason to do it. Leave it out right after lifting, where cold may work against your training.",
            steps: ["Take your normal warm shower.", "Turn it cold right at the end.", "Breathe out slowly until your breath settles.", "Skip it if you are ill or have a heart condition."],
            easy: "Cold water on your face and wrists.", effort: .medium),
        "rite.morningstretch": RiteGuide(
            why: "Sleep leaves you stiff. A little easy movement gets you loose before you sit down for the day.",
            steps: ["Roll your neck and shoulders slowly.", "Reach up, then fold forward with soft knees.", "Lunge on each side to open the hips.", "Stand tall and take five deep breaths."], guided: true,
            easy: "Reach up, fold down, repeat five times."),
        // Day
        "3c0e6538-7fda-41a7-b1f7-9784655bcdf5": RiteGuide(
            why: "Few things change your state as reliably as a run. Energy, mood and sleep all tend to follow.",
            steps: ["Walk, then jog very easily to warm up.", "Run at a pace where you could still talk.", "Walk until your breathing settles."], guided: true,
            easy: "Put your shoes on and jog to the end of the street. Turning back is allowed.", effort: .hard, kind: .workout, daytimeOnly: true),
        "e3cc2f27-78c7-4962-95d7-09194a9e834a": RiteGuide(
            why: "Quiet work with your hands gives a busy mind one simple thing to hold. For many people it is easier than sitting still.",
            steps: ["Pick one task: plants, cooking, drawing, repairing.", "Do it slowly. No podcast, no phone.", "Stop and look at what you did."], guided: true,
            easy: "Water the plants or wash a few dishes, slowly.", kind: .stillness),
        "0245dcd9-e641-4bca-9aa7-8f37b6d8da82": RiteGuide(
            why: "You are practicing one move: noticing that you drifted, and coming back. The effect on calm is real but modest, and it comes from doing it often.",
            steps: ["Sit upright and let your shoulders drop.", "Follow your breath. When you drift, come back without scolding yourself.", "Let go of the breath and just sit before you get up."], guided: true,
            easy: "Sit and count ten slow breaths, three times.", kind: .stillness),
        "7c0b4993-e4b0-4e7e-b669-e62e4af419ab": RiteGuide(
            why: "Strength builds from showing up regularly, not from any single heroic session.",
            steps: ["Warm up properly.", "Do two or three big lifts: a push, a pull, legs.", "Stop each set with a rep or two left.", "Write down what you lifted."],
            easy: "One set each of push-ups, squats and a plank at home.", effort: .hard, kind: .workout),
        "e491665b-2c52-4f93-b766-27e5f576590a": RiteGuide(
            why: "Caffeine helps most when you use it on purpose, and early enough that it is gone by bedtime.",
            steps: ["Have it early. Your cut-off follows your bedtime.", "Drink some water with it.", "Sit down for it, away from the screen."],
            easy: "Make a small one, or tea.", daytimeOnly: true),
        "741E87EB-1952-4F36-A2B1-D6E30306539A": RiteGuide(
            why: "Keeping time leaves no room for anything else in your head. It is focus practice that does not feel like practice.",
            steps: ["Warm up with singles and doubles on the pad.", "Work one groove or fill slowly, with a click.", "Play something you love, all the way through."], guided: true,
            easy: "Tap one groove on a practice pad or your knees.", effort: .medium, special: true),
        "26303633-ABCC-46C6-B624-E7AC00002003": RiteGuide(
            why: "You get the workout and the people in one go, and a teammate who expects you is hard to cancel on.",
            steps: ["Message someone and set a time.", "Warm up properly before you start.", "Play.", "Stay a while afterwards and talk."],
            easy: "Shoot, kick or throw a ball around for a bit.", effort: .hard, kind: .workout),
        "2ac3a37b-3d1d-4fc9-ad38-819e4e586186": RiteGuide(
            why: "Being short on water can feel like tiredness or a dull head. There is no magic number: drink with meals, when you are thirsty, and more when you sweat.",
            steps: ["Fill a bottle and keep it in sight.", "Drink with every meal, and before and after training.", "Ease off in the evening, so it does not wake you."],
            easy: "One full glass now, one with each meal.", allDay: true),
        "1e1d2058-5271-41b3-a55e-81bd27be4202": RiteGuide(
            why: "Small conversations usually go better than you expect, and every one makes the next easier to start.",
            steps: ["Pick a low-stakes moment: a queue, a class, a café.", "Ask something about the place you are both in.", "Follow up once on what they say.", "Leave while it is still good."],
            easy: "Say more than thanks to someone who serves you today.", effort: .medium, daytimeOnly: true),
        "5204b6aa-5c0c-415d-be05-dedb21b7c7cc": RiteGuide(
            why: "A book asks for the kind of long attention that short videos wear down. A few pages a day gets through a surprising number of them.",
            steps: ["Put your phone in another room.", "Read. If your mind wanders, go back a paragraph.", "Note one line worth keeping."], guided: true,
            easy: "Read two pages."),
        "rite.deepwork": RiteGuide(
            why: "Hard work needs a run-up. One protected block usually moves more than a day of pieces between messages.",
            steps: ["Write down the one thing you will finish.", "Work on only that. Park other thoughts on paper.", "Note where you stopped and what comes next."], guided: true,
            easy: "Only the first small piece.", effort: .medium),
        "rite.meal": RiteGuide(
            why: "A proper meal gives you steadier energy than snacks and coffee, and a real break in the day.",
            steps: ["Get some protein, something green and something filling.", "Sit down at a table.", "Leave the screen out of it."],
            easy: "Eggs, yogurt or leftovers, on a plate, sitting down."),
        "rite.walk": RiteGuide(
            why: "Walking loosens up stuck thinking and gives your eyes something further away than a screen.",
            steps: ["Leave, without a podcast if you can.", "Walk at an easy pace. Look at things far away.", "Slow down on the way back."], guided: true,
            easy: "Once around the block."),
        "rite.noscroll": RiteGuide(
            why: "The pull to check fades once the phone is out of reach. An hour is long enough to notice the difference.",
            steps: ["Put the phone in another room, on silent.", "Do anything else. Notice each time you reach for it.", "Decide what you are opening before you pick it up again."], guided: true,
            easy: "Put the phone in a drawer until your next break."),
        "rite.tidy": RiteGuide(
            why: "Every loose thing in view is a small unfinished task. Clear the ones you can see from where you sit.",
            steps: ["Collect rubbish and dishes.", "Put away whatever is in sight.", "Wipe down one surface."], guided: true,
            easy: "Clear only the desk."),
        // Night
        "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e": RiteGuide(
            why: "Washing off the day gives your skin a clean night, and lips dry out while you sleep because they make no oil of their own.",
            steps: ["Wash off the day with a gentle cleanser.", "Pat dry and moisturise if your skin feels tight.", "Finish with a layer of lip balm."],
            easy: "Rinse your face and put on lip balm."),
        "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b": RiteGuide(
            why: "The night brush matters most, because your mouth makes less saliva while you sleep. It also closes the kitchen.",
            steps: ["Floss between every tooth.", "Brush for two minutes.", "Nothing but water after this."],
            easy: "Just brush, two minutes."),
        "9111f7cc-1d71-4fc1-927b-ed632f32d8f5": RiteGuide(
            why: "It keeps you flexible, and it is an easy first step into the evening. Here it is the cue for the rest of your night routine.",
            steps: ["Fold forward and let your head hang.", "Stretch your hips, one side and then the other. Go slowly.", "Lie on your back and breathe out longer than you breathe in."], guided: true,
            easy: "Lie down with your legs up the wall."),
        "rite.plan": RiteGuide(
            why: "Open tasks keep running in your head at night. Once they are written down, you can stop holding them.",
            steps: ["Pick the one thing that would make tomorrow count.", "Decide when you will start it.", "Write it in \"One line for tomorrow\"."],
            easy: "Write one line for tomorrow."),
        "rite.screens": RiteGuide(
            why: "Feeds are built to keep you going. A set stopping point protects the hour that decides how you sleep.",
            steps: ["Set tomorrow's alarm first.", "Plug the phone in outside the bedroom.", "Dim the lights and do something quiet."],
            easy: "No screen once you are in bed.", closesDay: true),
        "rite.journal": RiteGuide(
            why: "Putting a day into words helps you leave it behind, and later you can see patterns you would never remember.",
            steps: ["What happened that mattered?", "How did it feel?", "What would you keep or change?"],
            easy: "One true sentence in \"Best moment today\"."),
        "rite.layout": RiteGuide(
            why: "Mornings go better with fewer decisions in them. Do a few of them tonight.",
            steps: ["Check tomorrow's weather and plans.", "Put out everything, down to socks and shoes.", "Pack your bag while you are at it."],
            easy: "Just pick the top."),
        // Weather: no goal here, only what it does and how to recover.
        "rite.doomscroll": RiteGuide(
            why: "It happens to everyone. Marking it is there to explain a foggy day, not to punish you.",
            steps: ["Put the phone in another room.", "Stand up and look out of a window.", "Do one small thing with your hands."],
            easy: "Close the app and take five breaths."),
        "rite.latecaffeine": RiteGuide(
            why: "Caffeine stays in your system for hours, so an afternoon cup can still be working at bedtime.",
            steps: ["Drink water for the rest of the day.", "Keep tonight's lights low.", "Keep tomorrow's cup before early afternoon."],
            easy: "Switch to water now."),
        "rite.satallday": RiteGuide(
            why: "Long stretches of sitting leave you stiff and flat, even on days you train.",
            steps: ["Stand up now.", "Walk around for a bit.", "Take your next call or break on your feet."],
            easy: "Stand and stretch once."),
    ]
}
