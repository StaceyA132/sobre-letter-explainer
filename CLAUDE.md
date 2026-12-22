# Rules for this project

Sobre is an iPhone app that explains confusing letters in plain words. The person building it is learning Swift, so explain changes in simple words.

## Where files go

| Kind of file | Folder |
|---|---|
| Data types | `LetterExplainer/Models/` |
| Logic (reading, AI, checking) | `LetterExplainer/Services/` |
| Screens | `LetterExplainer/Views/<ScreenName>/` |
| Colors and fonts in code | `LetterExplainer/Theme/` |
| Sample letters | `LetterExplainer/Resources/SampleLetters/` |
| Color sets | `LetterExplainer/Assets.xcassets/<name>.colorset/Contents.json` |
| Unit tests only | `LetterExplainerTests/` |

- Never put Swift files in the project's top folder, next to `LetterExplainer.xcodeproj`.
- Never put app files in `LetterExplainerTests/`, or test files in `LetterExplainer/`.
- Use real subfolders. `Services/FactChecker.swift` is right. `ServicesFactChecker.swift` is wrong.
- Edit an existing file where it is. Never make a second copy of it.
- Xcode adds files in these folders to the right target by itself. Do not edit `project.pbxproj` to add files, and do not add file references by hand.
- Do not delete, move or rename files without asking first.

## Building

- Target iOS 26.0 with Xcode 26.3. Do not use APIs from iOS 26.4 or later.
- SwiftUI, SwiftData and Swift Testing. No outside packages.
- Use the colors, fonts and card style in `Theme/Airmail.swift`.
- After a change, build and run the tests. If you see "Multiple commands produce" or "No such module 'Testing'", a file is duplicated or in the wrong folder.

## Safety

- Everything stays on the phone. Do not send letter text to the internet.
- Never show a date, amount or phone number as true unless `FactChecker` confirmed it.
- This repository is public. Never add real letters, passwords, tokens or API keys.
