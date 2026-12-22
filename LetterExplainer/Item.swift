//
//  Item.swift
//  LetterExplainer
//
//  Created by Stacey A on 12/22/26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
