// Models/LetterExplanation.swift

import Foundation
import FoundationModels

// ── How guided generation works ────────────────────────────────────────────
// @Generable tells FoundationModels the shape of the value the AI must produce.
// @Guide annotates each property with a plain-English description the model uses.
// We also add Codable so we can store the result as JSON in SwiftData.
// ───────────────────────────────────────────────────────────────────────────

// MARK: – LetterType

@Generable
enum LetterType: String, Codable, CaseIterable, Equatable {
    case bill        = "bill"
    case medical     = "medical"
    case government  = "government"
    case insurance   = "insurance"
    case school      = "school"
    case legal       = "legal"
    case other       = "other"

    var displayName: String {
        switch self {
        case .bill:       return "Bill"
        case .medical:    return "Medical"
        case .government: return "Government"
        case .insurance:  return "Insurance"
        case .school:     return "School"
        case .legal:      return "Legal"
        case .other:      return "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .bill:       return "dollarsign.circle"
        case .medical:    return "cross.case"
        case .government: return "building.columns"
        case .insurance:  return "shield"
        case .school:     return "graduationcap"
        case .legal:      return "doc.text"
        case .other:      return "envelope"
        }
    }
}

// MARK: – LetterAction

@Generable
struct LetterAction: Codable, Equatable {
    @Guide(description: "One clear action step written in plain English.")
    var step: String

    @Guide(description: "The date by which this step must be done, copied exactly as it appears in the letter. If the letter says to pay or reply by a date, put that date here. Leave empty if none is stated.")
    var deadline: String?

    @Guide(description: "Any money amount tied to this step, copied exactly as it appears in the letter. Leave empty if none is stated.")
    var amount: String?

    @Guide(description: "The exact sentence from the letter that led to this step, including its date and amount if it has them. Keep it in the letter's original language.")
    var quote: String
}

// MARK: – LetterPhoneNumber

@Generable
struct LetterPhoneNumber: Codable, Equatable {
    @Guide(description: "The phone number exactly as printed in the letter.")
    var number: String

    @Guide(description: "The sentence from the letter that mentions this phone number, in the letter's original language.")
    var quote: String
}

// MARK: – LetterExplanation

@Generable
struct LetterExplanation: Codable, Equatable {
    @Guide(description: "The type of letter. bill: asks for a payment, even from a hospital or school. medical: health care, tests or appointments. government: a public agency, taxes or benefits. insurance: a policy, claim or coverage. school: a school or college. legal: a court, lawyer, contract or lease. other: only if nothing else fits.")
    var letterType: LetterType

    @Guide(description: "The name of the organisation or person who sent this letter, copied exactly as it appears.")
    var sender: String

    @Guide(description: "3 to 5 short, plain-English sentences that summarise what the letter says. Write for someone who finds formal letters confusing.")
    var summary: String

    @Guide(description: "The list of things the recipient needs to do, in order of importance.")
    var actions: [LetterAction]

    @Guide(description: "A phone number the recipient can call, if the letter includes one. Leave empty if none is present.")
    var phoneNumber: LetterPhoneNumber?
}

// MARK: – Sender name

extension LetterExplanation {
    /// The sender in normal writing: "VALLEY GENERAL HOSPITAL" becomes
    /// "Valley General Hospital". Short names such as "IRS" stay as they are.
    var senderName: String {
        guard sender == sender.uppercased() else { return sender }
        let words = sender.split(separator: " ").map(String.init)
        if words.count == 1 && sender.count <= 4 { return sender }

        let small: Set = ["OF", "AND", "THE", "FOR", "IN"]
        let initials: Set = ["IRS", "DMV", "USA", "US", "UK", "LLC", "PO", "NHS", "SSA", "USCIS"]
        return words.enumerated().map { index, word in
            if initials.contains(word) { return word }
            if index > 0 && small.contains(word) { return word.lowercased() }
            return word.capitalized
        }
        .joined(separator: " ")
    }
}

// MARK: – Persistence helpers

extension LetterExplanation {
    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    static func decode(from data: Data) throws -> LetterExplanation {
        try JSONDecoder().decode(LetterExplanation.self, from: data)
    }
}
