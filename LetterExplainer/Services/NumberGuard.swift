// Services/NumberGuard.swift
// Makes sure a translation kept every number. Plain Swift, no AI.
//
// Languages write numbers differently: "$1,250.00" can become "1.250,00 $".
// So we compare the digits and ignore the commas, dots and symbols.

import Foundation

enum NumberGuard {

    /// True if every number in `original` is also in `translation`, and the
    /// translation didn't invent a new one.
    ///
    /// Small extra numbers (1 to 12) are allowed, because some languages write
    /// months as numbers: "December 14" is "12月14日" in Chinese.
    static func numbersMatch(original: String, translation: String) -> Bool {
        var extra = numbers(in: translation)
        for number in numbers(in: original) {
            guard let index = extra.firstIndex(of: number) else { return false }
            extra.remove(at: index)
        }
        return extra.allSatisfy { (1...12).contains(Int($0) ?? 0) }
    }

    /// Every number in the text, as plain digits. "$1,250.00" gives "1250".
    static func numbers(in text: String) -> [String] {
        // Turn digits from other scripts, such as ٣, into 0 to 9.
        var plain = ""
        for character in text {
            if character.unicodeScalars.first?.properties.numericType == .decimal,
               let digit = character.wholeNumberValue {
                plain += String(digit)
            } else {
                plain.append(character == "٫" ? "." : character == "٬" ? "," : character)
            }
        }
        // Join "1 250" into "1250". Some languages group thousands with a space.
        plain = plain.replacingOccurrences(of: "(?<=\\d)[ \\u00A0\\u202F](?=\\d{3}(?!\\d))",
                                           with: "", options: .regularExpression)

        var found: [String] = []
        var rest = plain[...]
        while let range = rest.range(of: "\\d+(?:[.,]\\d+)*", options: .regularExpression) {
            var number = String(rest[range])
            // "$808.00" and "$808" are the same amount.
            if number.hasSuffix(".00") || number.hasSuffix(",00") { number.removeLast(3) }
            // Skip the "00" in "8:00", because many languages write only "8".
            if number != "00" { found.append(number.filter(\.isNumber)) }
            rest = rest[range.upperBound...]
        }
        return found
    }
}
