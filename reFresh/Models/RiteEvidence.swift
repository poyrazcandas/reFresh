import Foundation

/// What research says about a rite, only where a source was checked. Everything else is common sense.
struct RiteEvidence: Hashable {
    enum Weight: String { case good = "Good evidence", some = "Some evidence", mixed = "Mixed evidence" }
    var weight: Weight
    var text: String
    var source: String
    var link: String

    static func about(_ id: String) -> RiteEvidence? { all[id] }

    private static let exercise = RiteEvidence(
        weight: .good, text: "Across 97 reviews, being active eased low mood, anxiety and distress by a medium amount.",
        source: "Singh et al., 2023", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC10579187/")
    private static let gratitude = RiteEvidence(
        weight: .some, text: "Across 145 papers, gratitude exercises raised wellbeing a little. Nice to have, not a cure.",
        source: "Choi et al., 2025", link: "https://www.nature.com/nature-index/article/10.1073/pnas.2425193122")
    private static let stretching = RiteEvidence(
        weight: .mixed, text: "An expert panel agrees it improves flexibility, but not posture or recovery. Avoid holding one stretch over a minute right before jumping or sprinting.",
        source: "Delphi consensus, 2025", link: "https://pubmed.ncbi.nlm.nih.gov/40513717/")
    private static let caffeine = RiteEvidence(
        weight: .good, text: "Caffeine cut sleep by about 45 minutes across 24 studies. A cup is best about 9 hours before bed, though one trial found a small one harmless at 4.",
        source: "Gardiner et al., 2023", link: "https://www.pubmed.gov/36870101/")
    private static let phone = RiteEvidence(
        weight: .some, text: "Blocking mobile internet for two weeks improved attention and wellbeing in people who wanted to cut down.",
        source: "Castelo et al., 2025", link: "https://academic.oup.com/pnasnexus/article/4/2/pgaf017/8016017")

    private static let all: [String: RiteEvidence] = [
        "7c0b4993-e4b0-4e7e-b669-e62e4af419ab": RiteEvidence(
            weight: .good, text: "Adults are advised to train their muscles on two or more days a week.",
            source: "WHO, 2020", link: "https://bjsm.bmj.com/content/54/24/1451"),
        "3c0e6538-7fda-41a7-b1f7-9784655bcdf5": exercise,
        "rite.basketball": exercise,
        "26303633-ABCC-46C6-B624-E7AC00002003": exercise,
        "rite.walk": exercise,
        "rite.bedontime": RiteEvidence(
            weight: .some, text: "In about 61,000 adults, regular sleep went with a longer life more closely than long sleep did. It is a link, not proof of cause.",
            source: "Windred et al., 2024", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC10782501"),
        "rite.sunlight": RiteEvidence(
            weight: .some, text: "Sun before 10 went with earlier and better sleep, in studies where people reported both themselves.",
            source: "BMC Public Health, 2025", link: "https://pubmed.ncbi.nlm.nih.gov/41053799/"),
        "0245dcd9-e641-4bca-9aa7-8f37b6d8da82": RiteEvidence(
            weight: .some, text: "Mindfulness apps eased anxiety and low mood by a small amount across 43 trials.",
            source: "Linardon et al., 2024", link: "https://pubmed.ncbi.nlm.nih.gov/38056219/"),
        "2ac3a37b-3d1d-4fc9-ad38-819e4e586186": RiteEvidence(
            weight: .mixed, text: "Needs differ a lot, and a fixed 2 liters is more than many people need, because food holds water too.",
            source: "Yamada et al., 2022", link: "https://www.roehampton.ac.uk/news/2022/november/drinking-recommended-two-litres-of-water-per-day-likely-too-high-research-reveals/"),
        "rite.coldwater": RiteEvidence(
            weight: .mixed, text: "A small review found better sleep and quality of life, but no better mood. Regular cold baths after lifting may cost you strength.",
            source: "Cain et al., 2025", link: "https://pubmed.ncbi.nlm.nih.gov/39879231/"),
        "9111f7cc-1d71-4fc1-927b-ed632f32d8f5": stretching,
        "rite.morningstretch": stretching,
        "rite.warmshower": RiteEvidence(
            weight: .some, text: "Warm water one to two hours before bed helped people fall asleep sooner.",
            source: "Haghayegh et al., 2019", link: "https://pubmed.ncbi.nlm.nih.gov/31102877/"),
        "rite.plan": RiteEvidence(
            weight: .some, text: "In a small sleep lab study, writing down what is still to do helped people fall asleep sooner.",
            source: "Scullin et al., 2018", link: "https://pubmed.ncbi.nlm.nih.gov/29058942/"),
        "rite.gratitude": gratitude,
        "rite.thanks": gratitude,
        "e491665b-2c52-4f93-b766-27e5f576590a": caffeine,
        "rite.latecaffeine": caffeine,
        "rite.noscroll": phone,
        "rite.phonefree": phone,
        "1e1d2058-5271-41b3-a55e-81bd27be4202": RiteEvidence(
            weight: .some, text: "After a week of talking to strangers, students felt less awkward and expected less rejection.",
            source: "Sandstrom et al., 2022", link: "https://www.psypost.org/psychology-researchers-find-that-a-simple-talking-to-strangers-intervention-is-surprisingly-effective/"),
        "rite.realbreak": RiteEvidence(
            weight: .good, text: "Breaks of up to ten minutes gave people a little more energy and less fatigue across 22 samples.",
            source: "Albulescu et al., 2022", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC9432722/"),
    ]
}
