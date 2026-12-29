// Services/ClearMailMessage.swift
// The words in the "Clear all mail?" alert.

import Foundation

enum ClearMailMessage {

    /// For example "This deletes all 3 letters from Sobre. You can't undo this."
    static func text(letterCount: Int) -> String {
        let letters = letterCount == 1 ? "1 letter" : "all \(letterCount) letters"
        return "This deletes \(letters) from Sobre. You can't undo this."
    }
}
