<p align="center">
  <img src="LetterExplainer/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" alt="Sobre app icon: an open airmail envelope">
</p>

<h1 align="center">Sobre</h1>

<p align="center"><strong>Know what it says. Know what to do.</strong></p>

Sobre is an iPhone app that explains confusing bills, medical letters and government letters in plain words, in the language you read best. The AI runs on the phone, so your letters stay private.

<p align="center">
  <img src="docs/screenshots/welcome.png" width="240" alt="Welcome screen with an open envelope">
  <img src="docs/screenshots/explained.png" width="240" alt="A sample hospital bill explained in English">
  <img src="docs/screenshots/translated.png" width="240" alt="The same bill explained in another language">
</p>

*The letters in these pictures are made up.*

## What it does

- **Scan** a letter with the camera, or pick a photo.
- **Explain** who sent it, what it says and what to do next.
- **Check** every date, amount and phone number against the original letter.
- **Translate** the explanation, including right-to-left languages.
- **Listen** to the explanation out loud.

## It doesn't just trust the AI

AI can make things up, and a wrong due date can cost someone money. So Sobre checks the AI's work with ordinary Swift code:

1. The AI must give the exact sentence each fact came from.
2. `FactChecker` confirms that the sentence is really in the letter.
3. It confirms that the date, amount or phone number is in that sentence. `$85` does not match `$850`.
4. Confirmed facts get a green check and a link to the sentence in the letter. For anything else, the app hides the value and asks you to look at the letter.

Translations are checked too. `NumberGuard` compares the numbers before and after. If one changed, that part stays in English.

## How it works

```
Photo → Read the text → Detect the language → Explain → Check the facts → Translate → Show
```

| Step | Apple framework |
|---|---|
| Scan the page | VisionKit |
| Read the text | Vision |
| Detect the language | Natural Language |
| Explain the letter | Foundation Models (Apple Intelligence) |
| Translate | Translation, with Foundation Models as a backup |
| Read out loud | AVFoundation |
| Save letters | SwiftData |

If the AI can't read the letter's language, Sobre translates the letter to English first, then links each fact back to the original paragraph.

## Privacy

Reading, explaining and translating all happen on the phone. Sobre has no accounts, ads or analytics, and it doesn't send your letters to a server. Your phone may download a language from Apple the first time you use it.

## Run it

You need Xcode 26 and an iPhone that supports Apple Intelligence (iPhone 15 Pro or newer) with iOS 26 or later.

1. Clone this repository and open `LetterExplainer.xcodeproj`.
2. Choose your team under **Signing & Capabilities**.
3. Pick your iPhone and press **Command + R**.

It also runs in the simulator on a Mac with Apple Intelligence turned on. Tap **Try a sample letter**, because the simulator has no camera. It offers fewer languages there, because Apple's Translation framework needs a real iPhone.

Press **Command + U** to run the tests.

## Project structure

```
LetterExplainer/
├── Models/       Letters, explanations and languages
├── Services/     Reading, explaining, checking and translating
├── Views/        Welcome, Home, Scanning, ReviewText, Explanation, Language
├── Theme/        Airmail colors, fonts and buttons
└── Resources/    Three made-up sample letters
LetterExplainerTests/   Tests for the fact checker, translations and languages
```

## What's next

- Translate every button and message, not only the explanation
- Add deadlines to the calendar
- Measure accuracy on a larger set of sample letters

## Disclaimer

Sobre can make mistakes. It is not legal, medical or financial advice. Always check important facts in the original letter.

© 2026 Stacey A. All rights reserved.
