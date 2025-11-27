//
//  HapticManager.swift
//  Anki
//
//  Provides haptic feedback for various interactions
//

import Foundation
import UIKit

// MARK: - Haptic Manager

@MainActor
class HapticManager {
    
    static let shared = HapticManager()
    
    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let notificationGenerator = UINotificationFeedbackGenerator()
    private let selectionGenerator = UISelectionFeedbackGenerator()
    
    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "hapticsEnabled")
        }
    }
    
    private init() {
        isEnabled = UserDefaults.standard.bool(forKey: "hapticsEnabled")
        // Default to enabled if not set
        if !UserDefaults.standard.bool(forKey: "hapticsEnabledSet") {
            isEnabled = true
            UserDefaults.standard.set(true, forKey: "hapticsEnabledSet")
        }
        prepareGenerators()
    }
    
    // MARK: - Prepare Generators
    
    private func prepareGenerators() {
        lightGenerator.prepare()
        mediumGenerator.prepare()
        heavyGenerator.prepare()
        notificationGenerator.prepare()
        selectionGenerator.prepare()
    }
    
    // MARK: - Card Review Haptics
    
    /// Light tap for card flip
    func cardFlip() {
        guard isEnabled else { return }
        lightGenerator.impactOccurred()
    }
    
    /// Heavy tap for "Again" - negative reinforcement
    func reviewAgain() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.error)
    }
    
    /// Medium tap for "Hard"
    func reviewHard() {
        guard isEnabled else { return }
        mediumGenerator.impactOccurred()
    }
    
    /// Success tap for "Good"
    func reviewGood() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.success)
    }
    
    /// Extra positive for "Easy"
    func reviewEasy() {
        guard isEnabled else { return }
        softGenerator.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.notificationGenerator.notificationOccurred(.success)
        }
    }
    
    // MARK: - Navigation Haptics
    
    /// Selection changed
    func selection() {
        guard isEnabled else { return }
        selectionGenerator.selectionChanged()
    }
    
    /// Button tap
    func buttonTap() {
        guard isEnabled else { return }
        lightGenerator.impactOccurred()
    }
    
    // MARK: - Card Swipe Haptics
    
    /// Swipe threshold reached
    func swipeThreshold() {
        guard isEnabled else { return }
        rigidGenerator.impactOccurred()
    }
    
    /// Card dismissed via swipe
    func cardDismissed() {
        guard isEnabled else { return }
        mediumGenerator.impactOccurred()
    }
    
    // MARK: - Achievement Haptics
    
    /// Study session complete
    func sessionComplete() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.notificationGenerator.notificationOccurred(.success)
        }
    }
    
    /// Streak milestone
    func streakMilestone() {
        guard isEnabled else { return }
        heavyGenerator.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.mediumGenerator.impactOccurred()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.lightGenerator.impactOccurred()
        }
    }
    
    // MARK: - Error Haptic
    
    func error() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.error)
    }
    
    /// Warning haptic
    func warning() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.warning)
    }
    
    // MARK: - Haptic for Review Rating
    
    func hapticForRating(_ rating: ReviewRating) {
        switch rating {
        case .again: reviewAgain()
        case .hard: reviewHard()
        case .good: reviewGood()
        case .easy: reviewEasy()
        }
    }
}
