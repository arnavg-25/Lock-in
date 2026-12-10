import Foundation
import SwiftData

/// One sample course and deck so the break games work on day one.
/// SYNTHETIC SAMPLE DATA: labelled as a sample in its name; delete it from
/// the Card Catalog any time.
enum SampleDeck {
    static let courseName = "Sample: Cell Biology"
    static let seededKey = "sample.seeded"

    static let cards: [(String, String)] = [
        ("Mitochondria", "Makes ATP through cellular respiration"),
        ("Ribosome", "Builds proteins from mRNA"),
        ("Nucleus", "Holds the cell's DNA"),
        ("Osmosis", "Water crossing a membrane toward more solute"),
        ("Enzyme", "Protein that speeds up a reaction"),
        ("Chloroplast", "Runs photosynthesis in plant cells"),
        ("Mitosis", "Division into two identical cells"),
        ("Allele", "One version of a gene"),
        ("Cell membrane", "Lipid bilayer that controls what enters"),
        ("ATP", "The cell's energy currency"),
        ("Diffusion", "Movement from high to low concentration"),
        ("Homeostasis", "Keeping internal conditions stable"),
    ]

    /// Seed once per install. Never again after the user deletes it.
    @MainActor
    static func seedIfNeeded(_ context: ModelContext, defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: seededKey) else { return }
        defaults.set(true, forKey: seededKey)
        insert(into: context)
    }

    @MainActor
    static func insert(into context: ModelContext) {
        let course = Course(name: courseName, colorToken: "verdigris",
                            createdAt: Date(timeIntervalSince1970: 0))
        context.insert(course)
        let deck = course.ensureDeck(in: context)
        for (f, b) in cards { context.insert(Card(front: f, back: b, deck: deck)) }
        try? context.save()
    }
}
