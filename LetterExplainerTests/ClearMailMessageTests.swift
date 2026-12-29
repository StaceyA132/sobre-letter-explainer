// LetterExplainerTests/ClearMailMessageTests.swift

import Testing
@testable import LetterExplainer

struct ClearMailMessageTests {

    @Test("Says how many letters will be deleted")
    func manyLetters() {
        #expect(ClearMailMessage.text(letterCount: 3)
                == "This deletes all 3 letters from Sobre. You can't undo this.")
        #expect(ClearMailMessage.text(letterCount: 2)
                == "This deletes all 2 letters from Sobre. You can't undo this.")
    }

    @Test("Uses the right words for one letter")
    func oneLetter() {
        #expect(ClearMailMessage.text(letterCount: 1)
                == "This deletes 1 letter from Sobre. You can't undo this.")
    }
}
