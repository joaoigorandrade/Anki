# Anki - Native iOS Flashcard App

A beautiful, native iOS flashcard application built with Swift, SwiftUI, and SwiftData. Features spaced repetition learning, image occlusion, text-to-speech, and a GitHub-style activity heatmap.

## Features

### Core Functionality
- **Spaced Repetition (SM-2)**: Optimized learning intervals based on your recall performance
- **Swipe-Based Review**: Intuitive Tinder-style card swiping for quick reviews
- **Multiple Rating Options**: Again, Hard, Good, Easy - each affecting the next review interval

### Card Types
- **Text Cards**: Simple question and answer flashcards
- **Image Cards**: Add images to either side of your cards
- **Image Occlusion**: Hide parts of images to test visual recall (great for diagrams, anatomy, etc.)

### Study Tools
- **Text-to-Speech**: Offline audio playback using iOS Neural Engine voices
- **Auto-Language Detection**: Automatically selects the right voice for your content
- **Haptic Feedback**: Tactile responses for card flips and ratings

### Statistics & Tracking
- **GitHub-Style Heatmap**: Visualize your study activity over time
- **Retention Metrics**: Track your learning progress
- **Streak Tracking**: Stay motivated with daily study streaks
- **Deck Performance**: Compare retention rates across decks

### Data Management
- **Local Storage**: All data stored securely on your device
- **Backup/Restore**: Export and import your entire collection as ZIP files
- **Media Management**: Automatic image compression and organization

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+

## Installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/anki-ios.git
cd anki-ios
```

2. Open the project in Xcode:
```bash
open Anki.xcodeproj
```

3. Build and run on your device or simulator.

## Project Structure

```
anki-app/
├── Anki.xcodeproj/
├── Anki/
│   ├── AnkiApp.swift           # App entry point
│   ├── Info.plist              # App configuration
│   ├── Assets.xcassets/        # Images and colors
│   ├── Models/
│   │   └── Models.swift        # SwiftData models (Deck, Card, ReviewLog)
│   ├── Services/
│   │   ├── SpacedRepetitionAlgorithm.swift
│   │   ├── ImageManager.swift
│   │   ├── AudioManager.swift
│   │   ├── HapticManager.swift
│   │   └── BackupManager.swift
│   └── Views/
│       ├── ContentView.swift
│       ├── Decks/
│       │   ├── DecksView.swift
│       │   ├── AddDeckView.swift
│       │   └── DeckDetailView.swift
│       ├── Cards/
│       │   ├── AddCardView.swift
│       │   └── ImageOcclusionEditor.swift
│       ├── Study/
│       │   └── StudySessionView.swift
│       ├── Browse/
│       │   └── BrowseView.swift
│       ├── Statistics/
│       │   └── StatisticsView.swift
│       └── Settings/
│           └── SettingsView.swift
└── README.md
```

## Architecture

### Technology Stack
- **Swift 6** with modern concurrency
- **SwiftUI** for declarative UI
- **SwiftData** for persistence (lazy loading, automatic UI updates)
- **AVFoundation** for text-to-speech
- **Charts** for statistics visualization

### Design Principles
- **Metal-to-Glass**: Pure Apple stack, no WebViews or hybrid frameworks
- **120fps Animations**: Smooth, native SwiftUI animations
- **Offline-First**: All features work without internet connection

### Data Model

```swift
Deck
├── id: UUID
├── name: String
├── color: String (hex)
├── cards: [Card] (relationship)
└── computed: totalCards, dueCards, newCards

Card
├── id: UUID
├── front: String
├── back: String
├── frontImageFilename: String?
├── backImageFilename: String?
├── occlusionRects: [OcclusionRect]
├── status: CardStatus (.new, .learning, .review, .relearning)
├── interval: Double (days)
├── easeFactor: Double (SM-2)
├── nextReviewDate: Date
└── reviewLogs: [ReviewLog] (relationship)

ReviewLog
├── id: UUID
├── reviewedAt: Date
├── rating: ReviewRating
├── intervalBefore/After: Double
└── easeFactorBefore/After: Double
```

## Spaced Repetition Algorithm

The app implements the SM-2 algorithm with customizable parameters:

- **Learning Steps**: 1min, 10min (configurable)
- **Graduating Interval**: 1 day
- **Easy Interval**: 4 days
- **Starting Ease**: 250%
- **Minimum Ease**: 130%

### Rating Effects
- **Again**: Reset to learning, decrease ease by 20%
- **Hard**: Increase interval by 1.2x, decrease ease by 15%
- **Good**: Multiply interval by ease factor
- **Easy**: Multiply interval by ease factor × 1.3, increase ease by 15%

## Usage Guide

### Creating a Deck
1. Tap the + button on the Decks tab
2. Enter a name and optional description
3. Choose a color for easy identification

### Adding Cards
1. Open a deck and tap +
2. Enter front (question) and back (answer)
3. Optionally add images using the photo picker

### Image Occlusion
1. From a deck, long-press the + button
2. Select "Image Occlusion"
3. Choose an image
4. Draw rectangles over areas to hide
5. Each rectangle becomes a separate card

### Studying
1. Tap on a deck to start studying
2. View the question, tap or swipe up to reveal answer
3. Rate your recall:
   - Swipe left or tap "Again" if you forgot
   - Swipe down or tap "Hard" if it was difficult
   - Swipe right or tap "Good" for normal recall
   - Swipe up or tap "Easy" for instant recall

### Backup & Restore
1. Go to Settings > Data
2. Tap "Export Backup" to create a ZIP file
3. Share or save the backup file
4. Use "Import Backup" to restore

## Customization

### Algorithm Settings
Navigate to Settings > Spaced Repetition to adjust:
- Learning steps
- Graduating/easy intervals
- Starting ease factor
- Maximum interval

### Audio Settings
- Choose from 30+ languages and voice options
- Adjust speech rate
- Enable auto-play for cards

### Display Settings
- Toggle haptic feedback
- Show/hide answer timer

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit changes: `git commit -m 'Add amazing feature'`
4. Push to branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- [Anki](https://apps.ankiweb.net/) for pioneering spaced repetition software
- [SM-2 Algorithm](https://www.supermemo.com/en/archives1990-2015/english/ol/sm2) by Piotr Wozniak
- Apple's SwiftUI and SwiftData teams for excellent frameworks

## Roadmap

- [ ] iCloud sync
- [ ] FSRS algorithm option
- [ ] Markdown support in cards
- [ ] LaTeX math rendering
- [ ] Import from Anki Desktop (.apkg files)
- [ ] Widgets for due card count
- [ ] Apple Watch companion app
- [ ] Shortcuts integration
