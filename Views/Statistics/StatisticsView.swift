//
//  StatisticsView.swift
//  Anki
//
//  Statistics and analytics with GitHub-style heatmap
//

import SwiftUI
import SwiftData
import Charts

struct StatisticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var reviewLogs: [ReviewLog]
    @Query private var cards: [Card]
    @Query private var decks: [Deck]
    
    @State private var selectedTimeRange: TimeRange = .month
    
    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
        case all = "All Time"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Summary cards
                    summarySection
                    
                    // Heatmap
                    heatmapSection
                    
                    // Review chart
                    reviewChartSection
                    
                    // Card status breakdown
                    cardStatusSection
                    
                    // Deck performance
                    deckPerformanceSection
                }
                .padding()
            }
            .navigationTitle("Statistics")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Picker("Time Range", selection: $selectedTimeRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
    }
    
    // MARK: - Summary Section
    
    private var summarySection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            SummaryCard(
                title: "Total Reviews",
                value: "\(filteredLogs.count)",
                icon: "checkmark.circle.fill",
                color: .blue
            )
            
            SummaryCard(
                title: "Cards Studied",
                value: "\(uniqueCardsStudied)",
                icon: "rectangle.stack.fill",
                color: .green
            )
            
            SummaryCard(
                title: "Current Streak",
                value: "\(currentStreak) days",
                icon: "flame.fill",
                color: .orange
            )
            
            SummaryCard(
                title: "Retention Rate",
                value: String(format: "%.0f%%", retentionRate * 100),
                icon: "brain.head.profile",
                color: .purple
            )
        }
    }
    
    // MARK: - Heatmap Section
    
    private var heatmapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Activity")
                .font(.headline)
            
            ReviewHeatmap(reviewLogs: reviewLogs)
                .frame(height: 140)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
    
    // MARK: - Review Chart Section
    
    private var reviewChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Reviews Over Time")
                .font(.headline)
            
            Chart(dailyReviewData) { data in
                BarMark(
                    x: .value("Date", data.date, unit: .day),
                    y: .value("Reviews", data.count)
                )
                .foregroundStyle(Color.blue.gradient)
            }
            .frame(height: 200)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month())
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
    
    // MARK: - Card Status Section
    
    private var cardStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Card Status")
                .font(.headline)
            
            HStack(spacing: 20) {
                ForEach(cardStatusData, id: \.status) { data in
                    VStack {
                        Text("\(data.count)")
                            .font(.title2.bold())
                            .foregroundStyle(data.color)
                        
                        Text(data.status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            
            // Status bar
            GeometryReader { geometry in
                HStack(spacing: 2) {
                    ForEach(cardStatusData, id: \.status) { data in
                        let width = cards.isEmpty ? 0 : (geometry.size.width * CGFloat(data.count) / CGFloat(cards.count))
                        
                        Rectangle()
                            .fill(data.color)
                            .frame(width: max(width, data.count > 0 ? 4 : 0))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 12)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
    
    // MARK: - Deck Performance Section
    
    private var deckPerformanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Deck Performance")
                .font(.headline)
            
            ForEach(decks) { deck in
                DeckPerformanceRow(deck: deck, reviewLogs: reviewLogs)
            }
            
            if decks.isEmpty {
                Text("No decks yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
    
    // MARK: - Computed Properties
    
    private var filteredLogs: [ReviewLog] {
        let startDate: Date
        switch selectedTimeRange {
        case .week:
            startDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        case .month:
            startDate = Calendar.current.date(byAdding: .month, value: -1, to: Date())!
        case .year:
            startDate = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
        case .all:
            return reviewLogs
        }
        
        return reviewLogs.filter { $0.reviewedAt >= startDate }
    }
    
    private var uniqueCardsStudied: Int {
        Set(filteredLogs.compactMap { $0.card?.id }).count
    }
    
    private var currentStreak: Int {
        var streak = 0
        var currentDate = Calendar.current.startOfDay(for: Date())
        
        while true {
            let hasReview = reviewLogs.contains { log in
                Calendar.current.isDate(log.reviewedAt, inSameDayAs: currentDate)
            }
            
            if hasReview {
                streak += 1
                currentDate = Calendar.current.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    private var retentionRate: Double {
        guard !filteredLogs.isEmpty else { return 0 }
        let passed = filteredLogs.filter { $0.rating == .good || $0.rating == .easy }.count
        return Double(passed) / Double(filteredLogs.count)
    }
    
    private var dailyReviewData: [DailyReviewData] {
        let calendar = Calendar.current
        var data: [Date: Int] = [:]
        
        // Initialize with zeros for the selected range
        let daysToShow: Int
        switch selectedTimeRange {
        case .week: daysToShow = 7
        case .month: daysToShow = 30
        case .year: daysToShow = 365
        case .all: daysToShow = 90
        }
        
        for i in 0..<daysToShow {
            if let date = calendar.date(byAdding: .day, value: -i, to: Date()) {
                let startOfDay = calendar.startOfDay(for: date)
                data[startOfDay] = 0
            }
        }
        
        // Count reviews per day
        for log in filteredLogs {
            let startOfDay = calendar.startOfDay(for: log.reviewedAt)
            data[startOfDay, default: 0] += 1
        }
        
        return data.map { DailyReviewData(date: $0.key, count: $0.value) }
            .sorted { $0.date < $1.date }
    }
    
    private var cardStatusData: [(status: String, count: Int, color: Color)] {
        [
            ("New", cards.filter { $0.status == .new }.count, .blue),
            ("Learning", cards.filter { $0.status == .learning }.count, .orange),
            ("Review", cards.filter { $0.status == .review }.count, .green),
            ("Relearn", cards.filter { $0.status == .relearning }.count, .red)
        ]
    }
}

// MARK: - Daily Review Data

struct DailyReviewData: Identifiable {
    var id: Date { date }
    let date: Date
    let count: Int
}

// MARK: - Summary Card

struct SummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.title2.bold())
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

// MARK: - Review Heatmap

struct ReviewHeatmap: View {
    let reviewLogs: [ReviewLog]
    
    private let columns = 52 // weeks
    private let rows = 7 // days
    
    var body: some View {
        GeometryReader { geometry in
            let cellSize = max(min(
                (geometry.size.width - CGFloat(columns - 1) * 2) / CGFloat(columns),
                (geometry.size.height - CGFloat(rows - 1) * 2 - 20) / CGFloat(rows)
            ), 0)
            
            VStack(alignment: .leading, spacing: 0) {
                // Day labels
                HStack(spacing: 2) {
                    Text("Mon")
                        .font(.system(size: 8))
                        .foregroundStyle(.secondary)
                        .frame(width: 20, alignment: .leading)
                    
                    Spacer()
                }
                .frame(height: 10)
                
                // Heatmap grid
                HStack(alignment: .top, spacing: 2) {
                    // Day labels column
                    VStack(spacing: 2) {
                        ForEach(0..<rows, id: \.self) { row in
                            if row == 0 || row == 2 || row == 4 || row == 6 {
                                Text(dayLabel(row))
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20, height: cellSize, alignment: .leading)
                            } else {
                                Color.clear
                                    .frame(width: 20, height: cellSize)
                            }
                        }
                    }
                    
                    // Grid
                    LazyHGrid(rows: Array(repeating: GridItem(.fixed(cellSize), spacing: 2), count: rows), spacing: 2) {
                        ForEach(0..<(columns * rows), id: \.self) { index in
                            let date = dateForIndex(index)
                            let count = reviewCount(for: date)
                            
                            RoundedRectangle(cornerRadius: 2)
                                .fill(colorForCount(count))
                                .frame(width: cellSize, height: cellSize)
                        }
                    }
                }
                
                // Legend
                HStack {
                    Spacer()
                    
                    Text("Less")
                        .font(.system(size: 8))
                        .foregroundStyle(.secondary)
                    
                    ForEach([0, 1, 5, 10, 20], id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(colorForCount(level))
                            .frame(width: 10, height: 10)
                    }
                    
                    Text("More")
                        .font(.system(size: 8))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 4)
            }
        }
    }
    
    private func dayLabel(_ row: Int) -> String {
        let days = ["S", "M", "T", "W", "T", "F", "S"]
        return days[row]
    }
    
    private func dateForIndex(_ index: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let todayWeekday = calendar.component(.weekday, from: today)
        
        // Calculate the start date (Sunday of the first week)
        let daysFromStart = (columns * rows) - 1 - index
        let startOffset = -(daysFromStart + (todayWeekday - 1))
        
        return calendar.date(byAdding: .day, value: startOffset + (columns * rows - 1), to: today)!
    }
    
    private func reviewCount(for date: Date) -> Int {
        let calendar = Calendar.current
        return reviewLogs.filter { calendar.isDate($0.reviewedAt, inSameDayAs: date) }.count
    }
    
    private func colorForCount(_ count: Int) -> Color {
        if count == 0 {
            return Color(.systemGray5)
        } else if count < 5 {
            return Color.green.opacity(0.3)
        } else if count < 10 {
            return Color.green.opacity(0.5)
        } else if count < 20 {
            return Color.green.opacity(0.7)
        } else {
            return Color.green
        }
    }
}

// MARK: - Deck Performance Row

struct DeckPerformanceRow: View {
    let deck: Deck
    let reviewLogs: [ReviewLog]
    
    var deckLogs: [ReviewLog] {
        reviewLogs.filter { $0.card?.deck?.id == deck.id }
    }
    
    var retentionRate: Double {
        guard !deckLogs.isEmpty else { return 0 }
        let passed = deckLogs.filter { $0.rating == .good || $0.rating == .easy }.count
        return Double(passed) / Double(deckLogs.count)
    }
    
    var body: some View {
        HStack {
            Circle()
                .fill(Color(hex: deck.color) ?? .blue)
                .frame(width: 12, height: 12)
            
            Text(deck.name)
                .lineLimit(1)
            
            Spacer()
            
            Text("\(deck.totalCards) cards")
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Text(String(format: "%.0f%%", retentionRate * 100))
                .font(.subheadline.bold())
                .foregroundStyle(retentionRate > 0.8 ? .green : retentionRate > 0.6 ? .orange : .red)
                .frame(width: 45, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    StatisticsView()
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
