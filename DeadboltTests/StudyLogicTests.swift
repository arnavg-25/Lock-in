import Foundation
import Testing
@testable import Deadbolt

struct LeitnerTests {
    @Test func promoteAndDemote() {
        #expect(Leitner.promote(1) == 2)
        #expect(Leitner.promote(5) == 5)
        #expect(Leitner.demote(4) == 1)
    }

    @Test func lowerBoxesWeighMore() {
        #expect(Leitner.weight(box: 1) == 16)
        #expect(Leitner.weight(box: 5) == 1)
        #expect(Leitner.weight(box: 9) == 1)
    }

    @Test func pickIsDistinctAndFavoursNewCards() {
        var rng = SeededRNG(seed: 42)
        let cards = (0..<10).map { (id: $0, box: $0 < 2 ? 1 : 5) }
        var newHits = 0
        for _ in 0..<500 {
            let p = Leitner.pick(3, from: cards, using: &rng)
            #expect(Set(p).count == 3)
            if p.first! < 2 { newHits += 1 }
        }
        // Two box-1 cards carry 32 of 160 weight... per draw ~2/7 overall
        // weight is 32/(32+8) = 80%.
        #expect(newHits > 300)
    }

    @Test func pickNeverExceedsPool() {
        var rng = SeededRNG(seed: 1)
        #expect(Leitner.pick(5, from: [(id: "a", box: 1)], using: &rng) == ["a"])
    }
}

struct CardImportTests {
    @Test func parsesDoubleColonAndTabs() {
        let r = CardImport.parse("Mitosis :: Cell division\nATP\tEnergy currency\n\n  Allele::Gene version  ")
        #expect(r.cards == [
            .init(front: "Mitosis", back: "Cell division"),
            .init(front: "ATP", back: "Energy currency"),
            .init(front: "Allele", back: "Gene version"),
        ])
        #expect(r.rejected.isEmpty)
    }

    @Test func rejectsLinesWithoutASeparatorOrSide() {
        let r = CardImport.parse("just a note\n :: no front\nOK :: fine")
        #expect(r.cards.count == 1)
        #expect(r.rejected.map(\.line) == [1, 2])
    }

    @Test func skipsDuplicatesCaseInsensitively() {
        let r = CardImport.parse("ATP :: one\natp :: two\nNucleus :: three", existingFronts: ["nucleus"])
        #expect(r.cards == [.init(front: "ATP", back: "one")])
        #expect(r.duplicates == ["atp", "Nucleus"])
    }

    @Test func definitionMayContainColons() {
        let r = CardImport.parse("Ratio :: 3:4 :: odd")
        #expect(r.cards.first?.back == "3:4 :: odd")
    }
}

struct GameRulesTests {
    @Test func cardGamesNeedFourCards() {
        #expect(GameKind.match.unavailableReason(cardCount: 3) == "Needs 4 cards, has 3")
        #expect(GameKind.rapidFire.unavailableReason(cardCount: 0) == "Needs cards in this course")
        #expect(GameKind.match.unavailableReason(cardCount: 4) == nil)
        #expect(GameKind.lockPick.unavailableReason(cardCount: 0) == nil)
        #expect(GameKind.allCases.filter(\.usesCards).count == 3)
    }

    @Test func trueFalseFalseRoundsShowAnotherBack() {
        var rng = SeededRNG(seed: 7)
        let backs = ["a", "b", "c", "d"]
        var sawTrue = false, sawFalse = false
        for i in 0..<200 {
            let r = TrueFalseRules.round(cardIndex: i % 4, backs: backs, using: &rng)
            if r.isTrue { #expect(r.shownBack == backs[i % 4]); sawTrue = true }
            else { #expect(r.shownBack != backs[i % 4]); sawFalse = true }
        }
        #expect(sawTrue && sawFalse)
    }

    @Test func streakMultiplier() {
        #expect(TrueFalseRules.multiplier(streak: 0) == 1)
        #expect(TrueFalseRules.multiplier(streak: 3) == 2)
        #expect(TrueFalseRules.multiplier(streak: 6) == 3)
        #expect(TrueFalseRules.multiplier(streak: 30) == 4)
    }

    @Test func lockPickWrapsAroundZero() {
        #expect(LockPickRules.distance(355, 5) == 10)
        #expect(LockPickRules.isHit(pointer: 358, notch: 4, level: 0))
        #expect(!LockPickRules.isHit(pointer: 90, notch: 4, level: 0))
        #expect(LockPickRules.tolerance(level: 20) == 7)
        var rng = SeededRNG(seed: 3)
        for _ in 0..<100 {
            let n = LockPickRules.nextNotch(after: 10, using: &rng)
            #expect(LockPickRules.distance(n, 10) >= 89.9)
        }
    }

    @Test func combinationChecksPrefixes() {
        #expect(CombinationRules.check(input: [1, 2], against: [1, 2, 3]) == .keepGoing)
        #expect(CombinationRules.check(input: [1, 2, 3], against: [1, 2, 3]) == .complete)
        #expect(CombinationRules.check(input: [2], against: [1, 2, 3]) == .wrong)
        var rng = SeededRNG(seed: 9)
        let s = CombinationRules.newSequence(using: &rng)
        #expect(s.count == CombinationRules.startLength)
        #expect(zip(s, s.dropFirst()).allSatisfy { $0 != $1 })
    }

    @Test func ledgerOptionsAreDistinctAndContainTheAnswer() {
        var rng = SeededRNG(seed: 11)
        for level in 0..<8 {
            let p = LedgerRules.problem(level: level, using: &rng)
            #expect(p.options.count == 4)
            #expect(Set(p.options).count == 4)
            #expect(p.options.contains(p.answer))
            #expect(p.options.allSatisfy { $0 > 0 })
        }
        #expect(Set(LedgerRules.options(for: 1, using: &rng)).count == 4)
    }

    @Test func scoreLines() {
        #expect(BreakScore.summary(kind: .match, score: 1) == "1 pair matched")
        #expect(BreakScore.summary(kind: .ledger, score: 6) == "6 sums right")
    }
}

struct CardSourceTests {
    @Test func csvHonoursQuotesAndTakesTwoColumns() {
        let csv = "term,definition\r\n\"Krebs cycle\",\"Makes NADH, FADH2 and \"\"ATP\"\"\"\nOsmosis,Water moves,extra\n"
        let lines = CardImport.fromCSV(csv).components(separatedBy: "\n")
        #expect(lines == ["term :: definition",
                          "Krebs cycle :: Makes NADH, FADH2 and \"ATP\"",
                          "Osmosis :: Water moves"])
    }

    @Test func ankiHeaderLinesAreDropped() {
        let text = "#separator:tab\n#html:false\nMitosis\tCell division\n"
        #expect(CardImport.fromFile(text, isCSV: false) == "Mitosis\tCell division")
        #expect(CardImport.parse(CardImport.fromFile(text, isCSV: false)).cards.count == 1)
    }

    @Test func scanJoinsWrappedDefinitionsAndSplitsOnDashes() {
        let lines = ["Glossary",
                     "Mitosis - division of a cell into",
                     "two identical daughter cells",
                     "ATP: the cell's energy currency",
                     "Ribosome – makes proteins"]
        let out = CardImport.fromScan(lines: lines)
        let r = CardImport.parse(out)
        #expect(r.cards.map(\.front) == ["Mitosis", "ATP", "Ribosome"])
        #expect(r.cards[0].back == "division of a cell into two identical daughter cells")
        #expect(r.rejected.map(\.text) == ["Glossary"])
    }

    @Test func scanIgnoresSentencesWithColons() {
        let line = "Remember that in every one of these experiments the result was: negative"
        #expect(CardImport.parse(CardImport.fromScan(lines: [line])).cards.isEmpty)
    }
}
