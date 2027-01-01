import Foundation

/// The wider catalog: each rite sits next to its own guide.
enum MoreRites {
    private struct Entry {
        var rite: Rite
        var guide: RiteGuide
    }

    static func rites(_ slot: RiteSlot) -> [Rite] { entries.filter { $0.rite.slot == slot }.map(\.rite) }
    static var guides: [String: RiteGuide] { Dictionary(uniqueKeysWithValues: entries.map { ($0.rite.id, $0.guide) }) }

    private static let entries: [Entry] = morning + day + night + weather

    private static let morning: [Entry] = [
        Entry(
            rite: Rite(id: "rite.phonefree", title: "No phone first thing", detail: "Your head first, the feed later.", slot: .morning, category: .wake, icon: "iphone.slash", effects: StatDelta(fog: -10, focus: 8, calm: 6)),
            guide: RiteGuide(
                why: "Whatever you look at first sets the tone. Give yourself a little quiet before the world gets in.",
                steps: ["Leave the phone where it charged overnight.", "Get up, wash and drink something first.", "Then decide what you are opening it for."],
                easy: "Skip the feeds. Messages only.")),
        Entry(
            rite: Rite(id: "rite.dress", title: "Get properly dressed", detail: "Dress for the day you want.", slot: .morning, category: .care, icon: "tshirt.fill", effects: StatDelta(energy: 4, discipline: 8)),
            guide: RiteGuide(
                why: "Changing out of what you slept in draws a line between night and day, even if you stay home.",
                steps: ["Pick something you would be happy to be seen in.", "Put it all on, shoes included if that helps.", "Put your night clothes away."],
                easy: "A clean shirt.")),
        Entry(
            rite: Rite(id: "rite.breakfast", title: "Eat breakfast", detail: "Something real, before the rush.", slot: .morning, category: .food, icon: "fork.knife", effects: StatDelta(fog: -6, energy: 12, body: 6)),
            guide: RiteGuide(
                why: "Eating early helps many people keep steady energy until lunch. If you do better without it, swap this one out.",
                steps: ["Include some protein: eggs, yogurt, cheese, beans.", "Add fruit or whole grains.", "Sit down for it."],
                easy: "A banana and some yogurt.")),
        Entry(
            rite: Rite(id: "rite.morningwater", title: "Glass of water", detail: "Before the coffee.", slot: .morning, category: .food, icon: "drop.fill", effects: StatDelta(fog: -6, energy: 4, body: 4)),
            guide: RiteGuide(
                why: "You wake up after hours without a drink. This is the easiest win of the morning.",
                steps: ["Fill a full glass.", "Drink it before your coffee.", "Refill it and keep it near you."],
                easy: "Half a glass.")),
        Entry(
            rite: Rite(id: "rite.morningwalk", title: "Morning walk", detail: "Out before the day decides.", slot: .morning, category: .movement, icon: "figure.walk.motion", effects: StatDelta(fog: -10, energy: 10, body: 8, calm: 6)),
            guide: RiteGuide(
                why: "Daylight and movement together wake you up better than either one alone.",
                steps: ["Put on shoes and leave without checking your phone.", "Walk at whatever pace feels easy.", "On the way back, think about the first thing you will do."], guided: true,
                easy: "To the corner and back.")),
        Entry(
            rite: Rite(id: "rite.morningworkout", title: "Morning workout", detail: "Done before anyone needs you.", slot: .morning, category: .movement, icon: "figure.strengthtraining.functional", effects: StatDelta(fog: -8, energy: 14, body: 16, discipline: 10)),
            guide: RiteGuide(
                why: "Nothing can cancel it once it is done, and the rest of the day feels easier.",
                steps: ["Warm up until you feel loose.", "Alternate squats, push-ups and rows or planks.", "Stop while your form is still good.", "Cool down and drink some water."], guided: true,
                easy: "One round of squats and push-ups.", effort: .hard, kind: .workout)),
        Entry(
            rite: Rite(id: "rite.breathing", title: "Breathing exercise", detail: "Slow the engine down.", slot: .morning, category: .mind, icon: "wind", effects: StatDelta(fog: -6, focus: 6, calm: 12)),
            guide: RiteGuide(
                why: "Slow breathing is one of the few quick ways to calm your body on purpose.",
                steps: ["Sit upright and breathe out fully.", "Breathe in through your nose, slowly.", "Breathe out for longer than you breathed in.", "Repeat until your shoulders have dropped."], guided: true,
                easy: "Five slow breaths.")),
        Entry(
            rite: Rite(id: "rite.news", title: "Morning news", detail: "Know what is going on, then move on.", slot: .morning, category: .mind, icon: "newspaper.fill", effects: StatDelta(focus: 6, social: 4, discipline: 4)),
            guide: RiteGuide(
                why: "One set time for the news keeps you informed without checking it all day.",
                steps: ["Pick one or two sources you trust.", "Read the main stories, not the comments.", "Stop when you have the picture."],
                easy: "Just the headlines.")),
        Entry(
            rite: Rite(id: "rite.intention", title: "Set one intention", detail: "What would make today good?", slot: .morning, category: .mind, icon: "target", effects: StatDelta(focus: 10, discipline: 6)),
            guide: RiteGuide(
                why: "A day with one clear aim is much easier to steer than a day with twenty.",
                steps: ["Ask what would make today feel worth it.", "Say it in one sentence.", "Put it where you will see it."],
                easy: "One word for the day.")),
        Entry(
            rite: Rite(id: "rite.gratitude", title: "Three good things", detail: "Start from what is already fine.", slot: .morning, category: .mind, icon: "heart.fill", effects: StatDelta(calm: 10, social: 4)),
            guide: RiteGuide(
                why: "Attention goes to problems on its own. This points it at the rest for a moment.",
                steps: ["Name three things you are glad about.", "Make at least one of them small.", "If one is a person, tell them."],
                easy: "Just one.")),
        Entry(
            rite: Rite(id: "rite.dayahead", title: "Check the day ahead", detail: "No surprises at noon.", slot: .morning, category: .prepare, icon: "calendar", effects: StatDelta(fog: -4, focus: 8, discipline: 8)),
            guide: RiteGuide(
                why: "Knowing what is fixed shows you where your free time really is.",
                steps: ["Look through your calendar and deadlines.", "Note anything that needs preparing.", "Choose when you will do the most important thing."],
                easy: "Check only your first appointment.")),
    ]

    private static let day: [Entry] = [
        Entry(
            rite: Rite(id: "rite.shower", title: "Take a shower", detail: "Morning or evening, both count.", slot: .day, category: .care, icon: "shower.fill", effects: StatDelta(fog: -8, energy: 6, body: 8, calm: 6)),
            guide: RiteGuide(
                why: "Few things reset you as quickly. You feel better afterwards even when you did not feel like it before.",
                steps: ["Lay out a towel and clean clothes.", "Wash properly, hair included if it needs it.", "Dry off and put on something fresh."],
                easy: "Wash your face, underarms and feet.")),
        Entry(
            rite: Rite(id: "rite.cycling", title: "Cycling", detail: "Wind, legs, distance.", slot: .day, category: .movement, icon: "figure.outdoor.cycle", effects: StatDelta(fog: -8, energy: 12, body: 16, calm: 6)),
            guide: RiteGuide(
                why: "It is easy on the joints, and it can replace a trip you had to make anyway.",
                steps: ["Check your tyres, brakes and lights. Wear a helmet.", "Start easy until your legs are warm.", "Ride at a pace you could hold a conversation at.", "Roll the last stretch gently."], guided: true,
                easy: "Ride one errand.", effort: .hard, kind: .workout, daytimeOnly: true, special: true)),
        Entry(
            rite: Rite(id: "rite.swimming", title: "Swimming", detail: "Quiet, weightless work.", slot: .day, category: .movement, icon: "figure.pool.swim", effects: StatDelta(fog: -10, energy: 10, body: 18, calm: 10)),
            guide: RiteGuide(
                why: "It works the whole body, and nobody can message you under water.",
                steps: ["Pack your things and check the pool hours.", "Swim a few easy lengths.", "Alternate steady lengths with short rests.", "Finish slowly."],
                easy: "Just get in and float around.", effort: .hard, kind: .workout, daytimeOnly: true, special: true)),
        Entry(
            rite: Rite(id: "rite.homeworkout", title: "Home workout", detail: "No gym, no excuse.", slot: .day, category: .movement, icon: "figure.core.training", effects: StatDelta(fog: -6, energy: 12, body: 16, discipline: 8)),
            guide: RiteGuide(
                why: "The best workout is the one you do not have to travel to.",
                steps: ["Clear some floor and warm up.", "Do squats, push-ups, lunges and planks in rounds.", "Rest when your form slips.", "Stretch before you sit down."], guided: true,
                easy: "One round, at half effort.", effort: .hard, kind: .workout)),
        Entry(
            rite: Rite(id: "rite.yoga", title: "Yoga", detail: "Strength and breath together.", slot: .day, category: .movement, icon: "figure.yoga", effects: StatDelta(fog: -8, focus: 6, body: 12, calm: 14)),
            guide: RiteGuide(
                why: "It asks for strength, balance and attention at once, so there is little room left for worry.",
                steps: ["Roll out a mat and take a few slow breaths.", "Move through a few sun salutations.", "Hold two or three poses you find hard.", "Lie flat at the end and do nothing."], guided: true,
                easy: "Child's pose and one slow forward fold.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.football", title: "Football", detail: "Find a ball and some people.", slot: .day, category: .movement, icon: "soccerball", effects: StatDelta(fog: -8, energy: 12, body: 16, social: 12)),
            guide: RiteGuide(
                why: "Chasing a ball is the kind of hard work you forget is hard.",
                steps: ["Ask in the group chat who is in.", "Warm up before the first sprint.", "Play.", "Fix the next date before everyone leaves."],
                easy: "Kick a ball against a wall.", effort: .hard, kind: .workout, daytimeOnly: true, special: true)),
        Entry(
            rite: Rite(id: "rite.basketball", title: "Basketball", detail: "Shoot, run, jump, repeat.", slot: .day, category: .movement, icon: "basketball.fill", effects: StatDelta(fog: -8, energy: 12, body: 16, social: 10)),
            guide: RiteGuide(
                why: "Sprints, jumps and people in one hour. It is cardio you do not have to talk yourself into.",
                steps: ["Warm up your ankles, knees and hips.", "Shoot around until you are loose.", "Play.", "Fix the next date before everyone leaves."],
                easy: "Take some shots on your own.", effort: .hard, kind: .workout, special: true)),
        Entry(
            rite: Rite(id: "rite.racket", title: "Tennis or padel", detail: "Fast feet, quiet mind.", slot: .day, category: .movement, icon: "figure.tennis", effects: StatDelta(fog: -8, energy: 10, focus: 8, body: 14, social: 8)),
            guide: RiteGuide(
                why: "You cannot think about anything else while the ball is coming at you.",
                steps: ["Book a court and a partner.", "Rally gently until you are warm.", "Play some games.", "Stretch your shoulder and forearm."],
                easy: "Hit against a wall.", effort: .hard, kind: .workout, special: true)),
        Entry(
            rite: Rite(id: "rite.climbing", title: "Climbing", detail: "Solve it with your hands.", slot: .day, category: .movement, icon: "figure.climbing", effects: StatDelta(fog: -10, focus: 12, body: 16, calm: 4)),
            guide: RiteGuide(
                why: "Every route is a puzzle, and it takes your whole attention to solve one.",
                steps: ["Warm up on easy routes.", "Pick one that is just too hard.", "Rest properly between tries.", "Finish on something you can do well."],
                easy: "A few easy routes only.", effort: .hard, kind: .workout, special: true)),
        Entry(
            rite: Rite(id: "rite.hike", title: "Hike in nature", detail: "Leave the pavement.", slot: .day, category: .movement, icon: "figure.hiking", effects: StatDelta(fog: -14, energy: 8, body: 14, calm: 14)),
            guide: RiteGuide(
                why: "Time among trees tends to quiet the head in a way a treadmill does not.",
                steps: ["Choose a route and tell someone where you are going.", "Take water, a snack and a layer.", "Walk steadily and look around.", "Head back while there is still light."],
                easy: "The nearest park, slowly.", effort: .hard, kind: .workout, daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.dance", title: "Dance", detail: "Badly is fine.", slot: .day, category: .movement, icon: "figure.dance", effects: StatDelta(fog: -8, energy: 12, body: 10, calm: 6, social: 4)),
            guide: RiteGuide(
                why: "Movement and music together lift a mood quickly.",
                steps: ["Put on something you cannot sit still to.", "Close the door if you need to.", "Move until you are smiling or out of breath."],
                easy: "One song.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.martialarts", title: "Martial arts", detail: "Hit something, politely.", slot: .day, category: .movement, icon: "figure.martial.arts", effects: StatDelta(fog: -8, energy: 10, focus: 8, body: 16, discipline: 10)),
            guide: RiteGuide(
                why: "Technique, effort and respect in one session. Very little beats it for getting out of your head.",
                steps: ["Warm up your hips, shoulders and wrists.", "Drill one technique slowly.", "Add speed only once it is clean.", "Cool down and stretch."],
                easy: "Shadow practice at home.", effort: .hard, kind: .workout, special: true)),
        Entry(
            rite: Rite(id: "rite.movebreak", title: "Stand up and stretch", detail: "Undo the chair.", slot: .day, category: .movement, icon: "figure.flexibility", effects: StatDelta(fog: -6, energy: 6, body: 8)),
            guide: RiteGuide(
                why: "Breaking up long sitting is worth doing even on days you train.",
                steps: ["Stand up and shake out your arms and legs.", "Open your chest and roll your shoulders.", "Bend your knees and hang forward for a moment."],
                easy: "Just stand up.")),
        Entry(
            rite: Rite(id: "rite.study", title: "Study session", detail: "Learn it, then prove it.", slot: .day, category: .work, icon: "graduationcap.fill", effects: StatDelta(fog: -4, focus: 16, discipline: 12)),
            guide: RiteGuide(
                why: "Testing yourself makes things stick far better than reading them again.",
                steps: ["Pick one topic, not the whole subject.", "Go through it once with full attention.", "Close the book and write down what you remember.", "Check the gaps and fill only those."], guided: true,
                easy: "Go over one page of notes.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.hardthing", title: "Do the thing you avoid", detail: "It is smaller than it looks.", slot: .day, category: .work, icon: "flag.fill", effects: StatDelta(fog: -14, calm: 8, discipline: 18)),
            guide: RiteGuide(
                why: "Avoided tasks drain you all day long. Starting is usually the worst part.",
                steps: ["Name the thing you have been putting off.", "Find its smallest first action.", "Do only that action.", "Decide whether to go on or set a time for the rest."], guided: true,
                easy: "Open the file or write the first line.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.inbox", title: "Clear the inbox", detail: "Answer, archive, move on.", slot: .day, category: .work, icon: "envelope.fill", effects: StatDelta(fog: -8, calm: 4, discipline: 10)),
            guide: RiteGuide(
                why: "Handled in one go, messages stop interrupting everything else.",
                steps: ["Delete and archive what needs nothing from you.", "Answer whatever is quick.", "Turn the rest into tasks with a date.", "Close it again."],
                easy: "Answer the one that matters most.")),
        Entry(
            rite: Rite(id: "rite.priorities", title: "Pick the top three", detail: "Everything else can wait.", slot: .day, category: .work, icon: "checklist", effects: StatDelta(fog: -6, focus: 10, discipline: 8)),
            guide: RiteGuide(
                why: "A short list gets finished. A long one only gets looked at.",
                steps: ["Write down everything on your mind.", "Circle the three that matter.", "Put them in order and start with the first."],
                easy: "Pick one.")),
        Entry(
            rite: Rite(id: "rite.learn", title: "Learn something new", detail: "Feed your curiosity.", slot: .day, category: .work, icon: "lightbulb.fill", effects: StatDelta(fog: -6, focus: 12, discipline: 4)),
            guide: RiteGuide(
                why: "Being a beginner keeps your mind flexible, and it is fun when nobody is grading you.",
                steps: ["Choose one question you are curious about.", "Find one good source and stay with it.", "Explain it to someone, or to yourself out loud."],
                easy: "Read one good article.")),
        Entry(
            rite: Rite(id: "rite.language", title: "Practice a language", detail: "A little, often.", slot: .day, category: .work, icon: "character.bubble.fill", effects: StatDelta(focus: 10, social: 4, discipline: 8)),
            guide: RiteGuide(
                why: "Languages reward frequency. Small regular contact beats a long weekend session.",
                steps: ["Review the words you already know.", "Listen to or read something slightly too hard.", "Say a few sentences out loud."],
                easy: "Review a handful of words.")),
        Entry(
            rite: Rite(id: "rite.sideproject", title: "Work on a side project", detail: "Something that is yours.", slot: .day, category: .work, icon: "hammer.fill", effects: StatDelta(focus: 14, calm: 4, discipline: 10)),
            guide: RiteGuide(
                why: "Making progress on something you chose gives energy back to everything else.",
                steps: ["Look at where you stopped last time.", "Pick one piece you can finish today.", "Leave a note for next time."],
                easy: "Fix one tiny thing.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.notes", title: "Review your notes", detail: "See it twice, keep it longer.", slot: .day, category: .work, icon: "doc.text.fill", effects: StatDelta(fog: -6, focus: 8, discipline: 6)),
            guide: RiteGuide(
                why: "A quick second look soon after you learn something helps you keep it.",
                steps: ["Open your most recent notes.", "Mark what still matters.", "Rewrite the key idea in one line."],
                easy: "Skim the last page.")),
        Entry(
            rite: Rite(id: "rite.realbreak", title: "Take a real break", detail: "Rest without a screen.", slot: .day, category: .mind, icon: "pause.circle.fill", effects: StatDelta(fog: -10, energy: 8, calm: 10)),
            guide: RiteGuide(
                why: "Switching to your phone is not a break for your attention. Doing nothing much is.",
                steps: ["Step away from the desk.", "Leave the phone behind.", "Look out of a window, sit, or wander."],
                easy: "Close your eyes and breathe.")),
        Entry(
            rite: Rite(id: "rite.nap", title: "Power nap", detail: "Short, early, guilt-free.", slot: .day, category: .mind, icon: "zzz", effects: StatDelta(fog: -12, energy: 14, calm: 6)),
            guide: RiteGuide(
                why: "A short nap can rescue a bad night. Keep it early and brief so it does not cost you the next one.",
                steps: ["Set an alarm so it stays short.", "Lie down somewhere dim.", "Get up when it rings, then find some light."],
                easy: "Lie down with your eyes closed.", daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.sitoutside", title: "Sit outside", detail: "No goal, just air.", slot: .day, category: .mind, icon: "tree.fill", effects: StatDelta(fog: -8, energy: 4, calm: 12)),
            guide: RiteGuide(
                why: "Being outdoors helps even when you do not exercise.",
                steps: ["Find a bench, a step or a balcony.", "Sit without your phone.", "Notice what you can hear."],
                easy: "Stand at an open window.", daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.album", title: "Listen to an album", detail: "Start to finish.", slot: .day, category: .mind, icon: "headphones", effects: StatDelta(fog: -6, focus: 4, calm: 12)),
            guide: RiteGuide(
                why: "Listening to a whole record is a small act of attention, and a pleasure.",
                steps: ["Pick one you love or have never heard.", "Lie down or sit back.", "Let it play without skipping."], guided: true,
                easy: "One song with your eyes closed.")),
        Entry(
            rite: Rite(id: "rite.cook", title: "Cook something", detail: "Make it with your hands.", slot: .day, category: .food, icon: "frying.pan.fill", effects: StatDelta(fog: -6, energy: 8, body: 8, calm: 8)),
            guide: RiteGuide(
                why: "Cooking feeds you twice: once while you make it, once while you eat it.",
                steps: ["Choose something simple that you want to eat.", "Put everything out before you start.", "Make enough for tomorrow too."],
                easy: "Toast with something good on it.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.greens", title: "Eat fruit and vegetables", detail: "Something that grew.", slot: .day, category: .food, icon: "carrot.fill", effects: StatDelta(energy: 6, body: 10)),
            guide: RiteGuide(
                why: "Adding good food is easier than forbidding the rest.",
                steps: ["Add one vegetable to your next meal.", "Keep fruit where you can see it.", "Try to get a few different colors in."],
                easy: "One apple.")),
        Entry(
            rite: Rite(id: "rite.mealprep", title: "Prepare food for later", detail: "Tomorrow says thanks.", slot: .day, category: .food, icon: "takeoutbag.and.cup.and.straw.fill", effects: StatDelta(body: 6, calm: 6, discipline: 10)),
            guide: RiteGuide(
                why: "Most bad meals happen because there was nothing ready.",
                steps: ["Pick one meal to cover.", "Cook or chop a double amount.", "Pack it and put it in the fridge."],
                easy: "Wash and cut some fruit.")),
        Entry(
            rite: Rite(id: "rite.message", title: "Message a friend", detail: "Thinking of you counts.", slot: .day, category: .people, icon: "message.fill", effects: StatDelta(calm: 4, social: 12)),
            guide: RiteGuide(
                why: "Friendships mostly fade from silence, not from arguments. One message is enough to keep one going.",
                steps: ["Think of someone you have not written to lately.", "Mention something specific to them.", "Ask a question they will want to answer."],
                easy: "Send a photo or a song.")),
        Entry(
            rite: Rite(id: "rite.call", title: "Call someone you love", detail: "Voices beat texts.", slot: .day, category: .people, icon: "phone.fill", effects: StatDelta(fog: -4, calm: 8, social: 16)),
            guide: RiteGuide(
                why: "Hearing a voice brings people closer than a day of messages does.",
                steps: ["Pick someone who would be glad to hear from you.", "Call without scheduling it.", "Ask how they really are, then listen."],
                easy: "Send a voice message.")),
        Entry(
            rite: Rite(id: "rite.meetup", title: "Meet up with someone", detail: "In person, same place.", slot: .day, category: .people, icon: "person.2.wave.2.fill", effects: StatDelta(fog: -6, energy: 6, calm: 8, social: 20)),
            guide: RiteGuide(
                why: "Time with people who know you is one of the most reliable ways to feel better.",
                steps: ["Suggest something simple: a walk, a coffee, food.", "Offer a time instead of saying \"sometime\".", "Put your phone away while you are there."],
                easy: "Ask someone to join something you already planned.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.eattogether", title: "Eat with someone", detail: "A table for more than one.", slot: .day, category: .people, icon: "person.3.fill", effects: StatDelta(energy: 4, calm: 8, social: 14)),
            guide: RiteGuide(
                why: "Shared meals are the easiest social plan there is, because you had to eat anyway.",
                steps: ["Ask someone who is around.", "Sit at a table.", "Stay until the plates are empty, and a bit longer."],
                easy: "Have a drink with a housemate or colleague.")),
        Entry(
            rite: Rite(id: "rite.help", title: "Help someone", detail: "Be useful for a moment.", slot: .day, category: .people, icon: "gift.fill", effects: StatDelta(calm: 8, social: 14, discipline: 4)),
            guide: RiteGuide(
                why: "Helping gets you out of your own head, and people remember it.",
                steps: ["Notice who could use a hand today.", "Offer something specific.", "Do it without keeping score."],
                easy: "Hold a door, carry a bag.")),
        Entry(
            rite: Rite(id: "rite.compliment", title: "Give a real compliment", detail: "Say the good thing out loud.", slot: .day, category: .people, icon: "quote.bubble.fill", effects: StatDelta(calm: 4, social: 10)),
            guide: RiteGuide(
                why: "You think kind things about people all the time. They mostly never find out.",
                steps: ["Pick something the person did or chose.", "Say it plainly and mean it.", "Let them take it in."],
                easy: "Write it instead of saying it.")),
        Entry(
            rite: Rite(id: "rite.music", title: "Make music", detail: "Any instrument, any level.", slot: .day, category: .creative, icon: "pianokeys", effects: StatDelta(fog: -6, focus: 10, calm: 12)),
            guide: RiteGuide(
                why: "Playing takes your whole attention and gives a mood somewhere to go.",
                steps: ["Tune up and play something easy.", "Work slowly on one hard part.", "End with something you enjoy."], guided: true,
                easy: "One song you already know.", special: true)),
        Entry(
            rite: Rite(id: "rite.draw", title: "Draw or paint", detail: "Look longer than usual.", slot: .day, category: .creative, icon: "paintbrush.fill", effects: StatDelta(fog: -6, focus: 10, calm: 12)),
            guide: RiteGuide(
                why: "Drawing is mostly looking. It slows you down in a good way.",
                steps: ["Pick something in front of you.", "Draw it without erasing.", "Do it again, looser this time."], guided: true,
                easy: "Doodle on whatever is near.")),
        Entry(
            rite: Rite(id: "rite.write", title: "Write something", detail: "Not for work.", slot: .day, category: .creative, icon: "pencil.and.outline", effects: StatDelta(fog: -8, focus: 12, calm: 6)),
            guide: RiteGuide(
                why: "Writing shows you what you actually think.",
                steps: ["Start with one line, even a bad one.", "Keep going without editing.", "Underline the part you like."], guided: true,
                easy: "Three sentences.")),
        Entry(
            rite: Rite(id: "rite.photo", title: "Take photos", detail: "Hunt for one good frame.", slot: .day, category: .creative, icon: "camera.fill", effects: StatDelta(fog: -6, focus: 6, calm: 8)),
            guide: RiteGuide(
                why: "Looking for a picture makes a street you know interesting again.",
                steps: ["Choose a theme: light, hands, a color.", "Go for a walk with it in mind.", "Keep only the best one."],
                easy: "One photo of your day.", daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.craft", title: "Make something by hand", detail: "Glue, thread, wood, dough.", slot: .day, category: .creative, icon: "scissors", effects: StatDelta(fog: -8, focus: 8, calm: 14)),
            guide: RiteGuide(
                why: "Something you can hold at the end is a good answer to a day of screens.",
                steps: ["Choose something small enough to finish.", "Lay out what you need.", "Work slowly and accept the crooked parts."],
                easy: "Fold one piece of paper into something.")),
        Entry(
            rite: Rite(id: "rite.laundry", title: "Do the laundry", detail: "Wash, dry, and put it away.", slot: .day, category: .home, icon: "washer.fill", effects: StatDelta(calm: 6, discipline: 10)),
            guide: RiteGuide(
                why: "It is only finished when it is back in the drawer.",
                steps: ["Sort and start a load.", "Hang or dry it as soon as it is done.", "Fold it and put it away."],
                easy: "Start one load.")),
        Entry(
            rite: Rite(id: "rite.groceries", title: "Get groceries", detail: "Future meals, sorted.", slot: .day, category: .home, icon: "cart.fill", effects: StatDelta(energy: 4, body: 6, discipline: 10)),
            guide: RiteGuide(
                why: "What is in the kitchen decides what you eat when you are tired.",
                steps: ["Check what you already have.", "Write a list around two or three meals.", "Eat something before you go."],
                easy: "Only the basics.", daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.errand", title: "Run an errand", detail: "Cross it off for good.", slot: .day, category: .home, icon: "bag.fill", effects: StatDelta(fog: -8, calm: 4, discipline: 10)),
            guide: RiteGuide(
                why: "Small open tasks take up more room in your head than they deserve.",
                steps: ["Pick the one that has waited longest.", "Bring everything you need for it.", "Do a second one if it is on the way."],
                easy: "Make the call or fill in the form.", daytimeOnly: true)),
        Entry(
            rite: Rite(id: "rite.dishes", title: "Do the dishes", detail: "An empty sink, a lighter room.", slot: .day, category: .home, icon: "sink.fill", effects: StatDelta(fog: -4, calm: 8, discipline: 8)),
            guide: RiteGuide(
                why: "It is simple, warm and clearly finished at the end.",
                steps: ["Clear and stack everything.", "Wash glasses first, pans last.", "Wipe down the sink."],
                easy: "Only the glasses.")),
        Entry(
            rite: Rite(id: "rite.clean", title: "Clean one room", detail: "One, not all of them.", slot: .day, category: .home, icon: "bubbles.and.sparkles.fill", effects: StatDelta(fog: -6, body: 4, calm: 10, discipline: 12)),
            guide: RiteGuide(
                why: "One properly clean room feels better than four half-clean ones.",
                steps: ["Open a window and put on music.", "Work from top to bottom: surfaces, then floor.", "Take the rubbish out with you."],
                easy: "Vacuum or sweep only.", effort: .medium)),
        Entry(
            rite: Rite(id: "rite.money", title: "Check your money", detail: "Look at it calmly.", slot: .day, category: .home, icon: "creditcard.fill", effects: StatDelta(fog: -8, calm: 6, discipline: 12)),
            guide: RiteGuide(
                why: "Most money worry comes from not looking.",
                steps: ["Look through what went out recently.", "Pay anything that is due.", "Note one thing you want to change."],
                easy: "Check only what is due.")),
        Entry(
            rite: Rite(id: "rite.plantspets", title: "Care for plants or pets", detail: "Something depends on you.", slot: .day, category: .home, icon: "pawprint.fill", effects: StatDelta(calm: 12, social: 4, discipline: 6)),
            guide: RiteGuide(
                why: "Looking after something small is calming, and it gets you out of your own head.",
                steps: ["Food and water first.", "Clean up around them.", "Spend a moment with them, not just on them."],
                easy: "Water one plant or give one good scratch.")),
    ]

    private static let night: [Entry] = [
        Entry(
            rite: Rite(id: "rite.warmshower", title: "Warm shower", detail: "Rinse the day off.", slot: .night, category: .care, icon: "shower.fill", effects: StatDelta(fog: -4, body: 6, calm: 12)),
            guide: RiteGuide(
                why: "Warming up and then cooling down helps many people fall asleep. It works best an hour or two before bed.",
                steps: ["Keep the bathroom light low.", "Make it warm, not hot.", "Put on clean sleep clothes afterwards."],
                easy: "Wash your face and feet with warm water.")),
        Entry(
            rite: Rite(id: "rite.dimlights", title: "Dim the lights", detail: "Tell your body it is evening.", slot: .night, category: .windDown, icon: "lamp.table.fill", effects: StatDelta(fog: -6, calm: 10)),
            guide: RiteGuide(
                why: "Bright light in the evening tells your body it is still daytime.",
                steps: ["Switch off the ceiling lights.", "Use one or two warm lamps.", "Turn down any screens you still need."],
                easy: "Turn off the brightest light.")),
        Entry(
            rite: Rite(id: "rite.readbed", title: "Read in bed", detail: "Paper, not pixels.", slot: .night, category: .windDown, icon: "book.closed.fill", effects: StatDelta(fog: -8, focus: 8, calm: 12)),
            guide: RiteGuide(
                why: "A story gives your mind something softer to hold than tomorrow.",
                steps: ["Pick something you read for pleasure.", "Use a warm, low light.", "Stop when you have read the same line twice."], guided: true,
                easy: "One page.")),
        Entry(
            rite: Rite(id: "rite.softmusic", title: "Calm music", detail: "Lower the volume of the day.", slot: .night, category: .windDown, icon: "music.note.list", effects: StatDelta(fog: -4, calm: 12)),
            guide: RiteGuide(
                why: "Slow music gives the evening a different pace from the afternoon.",
                steps: ["Choose something slow without many words.", "Keep it quiet.", "Let it run while you get ready."],
                easy: "One slow song.")),
        Entry(
            rite: Rite(id: "rite.sleepbreath", title: "Breathe to unwind", detail: "Longer out than in.", slot: .night, category: .windDown, icon: "wind", effects: StatDelta(fog: -4, focus: 4, calm: 14)),
            guide: RiteGuide(
                why: "Long exhales help your body let go of the day.",
                steps: ["Lie down and rest a hand on your belly.", "Breathe in slowly through your nose.", "Breathe out for longer than you breathed in.", "Keep going until your jaw and shoulders are soft."], guided: true,
                easy: "Three long exhales.")),
        Entry(
            rite: Rite(id: "rite.tea", title: "Herbal tea", detail: "Something warm, no caffeine.", slot: .night, category: .windDown, icon: "mug.fill", effects: StatDelta(body: 4, calm: 10)),
            guide: RiteGuide(
                why: "The ritual matters as much as the tea.",
                steps: ["Pick one without caffeine.", "Drink it sitting down.", "Finish it well before bed."],
                easy: "Warm water works too.")),
        Entry(
            rite: Rite(id: "rite.film", title: "One film, no second screen", detail: "Watch it properly.", slot: .night, category: .windDown, icon: "film.fill", effects: StatDelta(fog: -4, focus: 4, calm: 8)),
            guide: RiteGuide(
                why: "One thing chosen on purpose is more restful than an evening of half-watching.",
                steps: ["Decide what to watch before you sit down.", "Put the phone in another room.", "Stop when it ends."],
                easy: "One episode, then off.")),
        Entry(
            rite: Rite(id: "rite.thanks", title: "Name what went well", detail: "End on something true.", slot: .night, category: .mind, icon: "heart.fill", effects: StatDelta(fog: -4, calm: 10, social: 4)),
            guide: RiteGuide(
                why: "Your mind replays what went wrong by itself. Give the good parts a turn.",
                steps: ["Think of three things that went well.", "Ask what you did to help each one along.", "Let the rest go for tonight."],
                easy: "One thing.")),
        Entry(
            rite: Rite(id: "rite.talkday", title: "Talk about the day", detail: "Out loud, with someone.", slot: .night, category: .people, icon: "bubble.left.and.bubble.right.fill", effects: StatDelta(fog: -4, calm: 8, social: 14)),
            guide: RiteGuide(
                why: "A day feels lighter once somebody else has heard about it.",
                steps: ["Ask about their day first.", "Share one good thing and one hard thing.", "Listen without trying to fix it."],
                easy: "Send someone a goodnight message.")),
        Entry(
            rite: Rite(id: "rite.kitchenreset", title: "Reset the kitchen", detail: "Wake up to a clean start.", slot: .night, category: .home, icon: "sink.fill", effects: StatDelta(calm: 8, discipline: 10)),
            guide: RiteGuide(
                why: "Tomorrow morning begins in the room you leave tonight.",
                steps: ["Clear the dishes.", "Wipe the counter.", "Set out what you need for breakfast."],
                easy: "Only clear the sink.")),
        Entry(
            rite: Rite(id: "rite.alarm", title: "Set the alarm", detail: "Then stop thinking about it.", slot: .night, category: .prepare, icon: "alarm.fill", effects: StatDelta(calm: 6, discipline: 8)),
            guide: RiteGuide(
                why: "Regular sleep times go with better health, and the wake-up time is the half you can set with a button.",
                steps: ["Choose the same time as usual.", "Put the alarm out of reach.", "Check it once, not five times."],
                easy: "Just set it.")),
        Entry(
            rite: Rite(id: "rite.nightwater", title: "Water by the bed", detail: "Ready for the morning.", slot: .night, category: .prepare, icon: "waterbottle.fill", effects: StatDelta(body: 4, discipline: 4)),
            guide: RiteGuide(
                why: "The first good thing tomorrow is already done.",
                steps: ["Fill a glass or bottle.", "Put it where you will see it first.", "Only take small sips tonight."],
                easy: "Any clean glass will do.")),
        Entry(
            rite: Rite(id: "rite.bedontime", title: "In bed on time", detail: "Tomorrow starts here.", slot: .night, category: .windDown, icon: "bed.double.fill", effects: StatDelta(fog: -14, energy: 12, body: 8, calm: 8)),
            guide: RiteGuide(
                why: "No morning rite makes up for lost sleep.",
                steps: ["Decide on your time and work backwards from it.", "Be in bed, lights off, by then.", "If you cannot sleep, get up and read until you can."],
                easy: "Earlier than last night, even by a little.", closesDay: true)),
    ]

    private static let weather: [Entry] = [
        Entry(
            rite: Rite(id: "rite.latenight", title: "Stayed up too late", detail: "Borrowed from tomorrow.", slot: .weather, category: .weather, icon: "moon.haze.fill", effects: StatDelta(fog: 14, energy: -14, focus: -8), negative: true),
            guide: RiteGuide(
                why: "One late night explains a lot about the next day. Mark it and be kind to yourself.",
                steps: ["Get some daylight early.", "Keep caffeine to the morning.", "Go to bed at your usual time tonight."],
                easy: "Take today a little easier.")),
        Entry(
            rite: Rite(id: "rite.skippedmeal", title: "Skipped a meal", detail: "Running on empty.", slot: .weather, category: .weather, icon: "fork.knife.circle", effects: StatDelta(fog: 10, energy: -12, focus: -6), negative: true),
            guide: RiteGuide(
                why: "Hunger often shows up as a bad mood or a foggy head first.",
                steps: ["Eat something now, even if it is small.", "Have a proper meal next.", "Keep a snack where you will need it."],
                easy: "Have a snack.")),
        Entry(
            rite: Rite(id: "rite.putoff", title: "Put off what mattered", detail: "It will keep asking.", slot: .weather, category: .weather, icon: "clock.badge.exclamationmark.fill", effects: StatDelta(fog: 8, calm: -10, discipline: -12), negative: true),
            guide: RiteGuide(
                why: "Everyone does it. Noticing is the first step back.",
                steps: ["Say what you avoided and why.", "Make the first step smaller.", "Give it a time tomorrow."],
                easy: "Write down its first step.")),
    ]
}
