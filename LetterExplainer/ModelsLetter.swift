// Models/Letter.swift

import Foundation
import SwiftData

@Model
final class Letter {
    var dateAdded: Date
    var pages: [String]
    var languageCode: String
    var explanationJSON: Data?

    var displayTitle: String {
        "Letter – \(dateAdded.formatted(date: .abbreviated, time: .omitted))"
    }

    init(pages: [String], languageCode: String = "und") {
        self.dateAdded    = Date()
        self.pages        = pages
        self.languageCode = languageCode
    }
}
