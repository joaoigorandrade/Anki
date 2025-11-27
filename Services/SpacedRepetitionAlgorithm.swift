import Foundation

struct SpacedRepetitionAlgorithm {

    struct Config {
        var learningSteps: [Double] = [1, 10]
        var relearningSteps: [Double] = [10]
        var graduatingInterval: Double = 1
        var easyInterval: Double = 4
        var startingEaseFactor: Double = 2.5
        var minimumEaseFactor: Double = 1.3
        var easyBonus: Double = 1.3
        var intervalModifier: Double = 1.0
        var maximumInterval: Double = 36500
        var hardIntervalMultiplier: Double = 1.2
        var lapseNewIntervalPercent: Double = 0.0
    }
    
    var config: Config

    init(config: Config = Config()) {
        self.config = config
    }

    struct ReviewResult {
        var newStatus: CardStatus
        var newInterval: Double
        var newEaseFactor: Double
        var nextReviewDate: Date
    }

    func processReview(card: Card, rating: ReviewRating) -> ReviewResult {
        switch card.status {
        case .new, .learning:
            return processLearningCard(card: card, rating: rating)
        case .review:
            return processReviewCard(card: card, rating: rating)
        case .relearning:
            return processRelearningCard(card: card, rating: rating)
        }
    }
    
    // MARK: - Learning Phase
    
    private func processLearningCard(card: Card, rating: ReviewRating) -> ReviewResult {
        var newStatus = card.status
        var newInterval = card.interval
        var newEaseFactor = card.easeFactor
        var nextReviewDate: Date
        
        switch rating {
        case .again:
            // Reset to first learning step
            newStatus = .learning
            newInterval = config.learningSteps[0] / (24 * 60) // Convert minutes to days
            nextReviewDate = Date().addingTimeInterval(config.learningSteps[0] * 60)
            
        case .hard:
            // Repeat current step
            newStatus = .learning
            let currentStep = getCurrentLearningStep(interval: card.interval)
            newInterval = config.learningSteps[currentStep] / (24 * 60)
            nextReviewDate = Date().addingTimeInterval(config.learningSteps[currentStep] * 60)
            
        case .good:
            // Move to next step or graduate
            let currentStep = getCurrentLearningStep(interval: card.interval)
            if currentStep >= config.learningSteps.count - 1 {
                // Graduate the card
                newStatus = .review
                newInterval = config.graduatingInterval
                nextReviewDate = Calendar.current.date(
                    byAdding: .day,
                    value: Int(config.graduatingInterval),
                    to: Date()
                )!
            } else {
                // Move to next step
                newStatus = .learning
                let nextStep = config.learningSteps[currentStep + 1]
                newInterval = nextStep / (24 * 60)
                nextReviewDate = Date().addingTimeInterval(nextStep * 60)
            }
            
        case .easy:
            // Graduate immediately with easy bonus
            newStatus = .review
            newInterval = config.easyInterval
            nextReviewDate = Calendar.current.date(
                byAdding: .day,
                value: Int(config.easyInterval),
                to: Date()
            )!
        }
        
        return ReviewResult(
            newStatus: newStatus,
            newInterval: newInterval,
            newEaseFactor: newEaseFactor,
            nextReviewDate: nextReviewDate
        )
    }
    
    // MARK: - Review Phase (SM-2 Core)
    
    private func processReviewCard(card: Card, rating: ReviewRating) -> ReviewResult {
        var newStatus = CardStatus.review
        var newInterval = card.interval
        var newEaseFactor = card.easeFactor
        var nextReviewDate: Date
        
        switch rating {
        case .again:
            // Card lapses - enter relearning
            newStatus = .relearning
            newEaseFactor = max(card.easeFactor - 0.2, config.minimumEaseFactor)
            
            if config.lapseNewIntervalPercent > 0 {
                newInterval = max(1, card.interval * config.lapseNewIntervalPercent)
            } else {
                newInterval = config.relearningSteps[0] / (24 * 60)
            }
            
            nextReviewDate = Date().addingTimeInterval(config.relearningSteps[0] * 60)
            
        case .hard:
            // Slightly increase interval, decrease ease
            newEaseFactor = max(card.easeFactor - 0.15, config.minimumEaseFactor)
            newInterval = card.interval * config.hardIntervalMultiplier
            newInterval = min(newInterval, config.maximumInterval)
            nextReviewDate = Calendar.current.date(
                byAdding: .day,
                value: Int(ceil(newInterval)),
                to: Date()
            )!
            
        case .good:
            // Standard SM-2 interval calculation
            newInterval = card.interval * newEaseFactor * config.intervalModifier
            newInterval = min(newInterval, config.maximumInterval)
            nextReviewDate = Calendar.current.date(
                byAdding: .day,
                value: Int(ceil(newInterval)),
                to: Date()
            )!
            
        case .easy:
            // Increase ease and apply easy bonus
            newEaseFactor = card.easeFactor + 0.15
            newInterval = card.interval * newEaseFactor * config.easyBonus * config.intervalModifier
            newInterval = min(newInterval, config.maximumInterval)
            nextReviewDate = Calendar.current.date(
                byAdding: .day,
                value: Int(ceil(newInterval)),
                to: Date()
            )!
        }
        
        return ReviewResult(
            newStatus: newStatus,
            newInterval: newInterval,
            newEaseFactor: newEaseFactor,
            nextReviewDate: nextReviewDate
        )
    }
    
    // MARK: - Relearning Phase
    
    private func processRelearningCard(card: Card, rating: ReviewRating) -> ReviewResult {
        var newStatus = card.status
        var newInterval = card.interval
        let newEaseFactor = card.easeFactor
        var nextReviewDate: Date
        
        switch rating {
        case .again:
            // Stay in relearning, reset to first step
            newStatus = .relearning
            newInterval = config.relearningSteps[0] / (24 * 60)
            nextReviewDate = Date().addingTimeInterval(config.relearningSteps[0] * 60)
            
        case .hard:
            // Repeat current relearning step
            newStatus = .relearning
            let currentStep = getCurrentRelearningStep(interval: card.interval)
            newInterval = config.relearningSteps[currentStep] / (24 * 60)
            nextReviewDate = Date().addingTimeInterval(config.relearningSteps[currentStep] * 60)
            
        case .good, .easy:
            // Graduate back to review
            newStatus = .review
            newInterval = max(1, card.interval) // At least 1 day
            nextReviewDate = Calendar.current.date(
                byAdding: .day,
                value: Int(ceil(newInterval)),
                to: Date()
            )!
        }
        
        return ReviewResult(
            newStatus: newStatus,
            newInterval: newInterval,
            newEaseFactor: newEaseFactor,
            nextReviewDate: nextReviewDate
        )
    }
    
    // MARK: - Helpers
    
    private func getCurrentLearningStep(interval: Double) -> Int {
        let intervalMinutes = interval * 24 * 60
        for (index, step) in config.learningSteps.enumerated() {
            if intervalMinutes <= step {
                return index
            }
        }
        return config.learningSteps.count - 1
    }
    
    private func getCurrentRelearningStep(interval: Double) -> Int {
        let intervalMinutes = interval * 24 * 60
        for (index, step) in config.relearningSteps.enumerated() {
            if intervalMinutes <= step {
                return index
            }
        }
        return config.relearningSteps.count - 1
    }
    
    // MARK: - Interval Preview
    
    func previewIntervals(for card: Card) -> [ReviewRating: String] {
        var previews: [ReviewRating: String] = [:]
        
        for rating in ReviewRating.allCases {
            let result = processReview(card: card, rating: rating)
            previews[rating] = formatInterval(result.newInterval)
        }
        
        return previews
    }
    
    private func formatInterval(_ days: Double) -> String {
        if days < 1.0 / 24 {
            // Less than an hour - show minutes
            let minutes = Int(days * 24 * 60)
            return "\(max(1, minutes))m"
        } else if days < 1 {
            // Less than a day - show hours
            let hours = Int(days * 24)
            return "\(hours)h"
        } else if days < 30 {
            // Less than a month - show days
            return "\(Int(ceil(days)))d"
        } else if days < 365 {
            // Less than a year - show months
            let months = days / 30
            return String(format: "%.1fmo", months)
        } else {
            // Show years
            let years = days / 365
            return String(format: "%.1fy", years)
        }
    }
}
