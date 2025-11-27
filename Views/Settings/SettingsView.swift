//
//  SettingsView.swift
//  Anki
//
//  App settings and configuration
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var cards: [Card]
    @Query private var decks: [Deck]
    
    @StateObject private var backupManager = BackupManager.shared
    @StateObject private var audioManager = AudioManager.shared
    
    @State private var showingBackupSheet = false
    @State private var showingImportPicker = false
    @State private var showingResetAlert = false
    @State private var showingExportSuccess = false
    @State private var exportURL: URL?
    
    // Algorithm settings
    @AppStorage("learningSteps") private var learningSteps = "1,10"
    @AppStorage("graduatingInterval") private var graduatingInterval = 1.0
    @AppStorage("easyInterval") private var easyInterval = 4.0
    @AppStorage("startingEase") private var startingEase = 2.5
    @AppStorage("maximumInterval") private var maximumInterval = 365.0
    
    // Display settings
    @AppStorage("showAnswerTimer") private var showAnswerTimer = true
    @AppStorage("autoPlayAudio") private var autoPlayAudio = false
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    
    // Daily limits
    @AppStorage("newCardsPerDay") private var newCardsPerDay = 20
    @AppStorage("reviewsPerDay") private var reviewsPerDay = 200
    
    var body: some View {
        NavigationStack {
            List {
                // Account section
                accountSection
                
                // Study settings
                studySettingsSection
                
                // Algorithm settings
                algorithmSection
                
                // Audio settings
                audioSection
                
                // Display settings
                displaySection
                
                // Data management
                dataSection
                
                // About
                aboutSection
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingBackupSheet) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
            .fileImporter(
                isPresented: $showingImportPicker,
                allowedContentTypes: [.zip],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert("Reset All Data", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    resetAllData()
                }
            } message: {
                Text("This will delete all decks, cards, and review history. This action cannot be undone.")
            }
            .alert("Backup Created", isPresented: $showingExportSuccess) {
                Button("OK") {}
            } message: {
                Text("Your backup has been created successfully.")
            }
        }
    }
    
    // MARK: - Account Section
    
    private var accountSection: some View {
        Section {
            HStack {
                Image(systemName: "person.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading) {
                    Text("Local Storage")
                        .font(.headline)
                    Text("All data stored on device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }
    
    // MARK: - Study Settings Section
    
    private var studySettingsSection: some View {
        Section("Daily Limits") {
            Stepper("New cards: \(newCardsPerDay)", value: $newCardsPerDay, in: 0...100)
            
            Stepper("Reviews: \(reviewsPerDay)", value: $reviewsPerDay, in: 0...1000, step: 10)
        }
    }
    
    // MARK: - Algorithm Section
    
    private var algorithmSection: some View {
        Section("Spaced Repetition") {
            HStack {
                Text("Learning Steps")
                Spacer()
                TextField("1,10", text: $learningSteps)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 100)
                    .multilineTextAlignment(.trailing)
            }
            
            HStack {
                Text("Graduating Interval")
                Spacer()
                Text("\(Int(graduatingInterval)) day\(graduatingInterval == 1 ? "" : "s")")
                    .foregroundStyle(.secondary)
                Stepper("", value: $graduatingInterval, in: 1...30)
                    .labelsHidden()
            }
            
            HStack {
                Text("Easy Interval")
                Spacer()
                Text("\(Int(easyInterval)) days")
                    .foregroundStyle(.secondary)
                Stepper("", value: $easyInterval, in: 1...30)
                    .labelsHidden()
            }
            
            VStack(alignment: .leading) {
                HStack {
                    Text("Starting Ease")
                    Spacer()
                    Text("\(Int(startingEase * 100))%")
                        .foregroundStyle(.secondary)
                }
                Slider(value: $startingEase, in: 1.3...3.0, step: 0.1)
            }
            
            HStack {
                Text("Maximum Interval")
                Spacer()
                Text("\(Int(maximumInterval)) days")
                    .foregroundStyle(.secondary)
                Stepper("", value: $maximumInterval, in: 30...36500, step: 30)
                    .labelsHidden()
            }
        }
    }
    
    // MARK: - Audio Section
    
    private var audioSection: some View {
        Section("Audio") {
            NavigationLink {
                VoiceSettingsView()
            } label: {
                HStack {
                    Text("Text-to-Speech Voice")
                    Spacer()
                    Text(selectedVoiceName)
                        .foregroundStyle(.secondary)
                }
            }
            
            VStack(alignment: .leading) {
                HStack {
                    Text("Speech Rate")
                    Spacer()
                    Text(speechRateLabel)
                        .foregroundStyle(.secondary)
                }
                Slider(value: $audioManager.speechRate, in: 0.1...1.0)
            }
            
            Toggle("Auto-play Audio", isOn: $autoPlayAudio)
        }
    }
    
    private var selectedVoiceName: String {
        if let id = audioManager.selectedVoiceIdentifier,
           let voice = audioManager.availableVoices.first(where: { $0.identifier == id }) {
            return voice.name
        }
        return "Default"
    }
    
    private var speechRateLabel: String {
        if audioManager.speechRate < 0.3 {
            return "Slow"
        } else if audioManager.speechRate < 0.6 {
            return "Normal"
        } else {
            return "Fast"
        }
    }
    
    // MARK: - Display Section
    
    private var displaySection: some View {
        Section("Display") {
            Toggle("Show Answer Timer", isOn: $showAnswerTimer)
            
            Toggle("Haptic Feedback", isOn: $hapticsEnabled)
                .onChange(of: hapticsEnabled) { _, newValue in
                    HapticManager.shared.isEnabled = newValue
                }
        }
    }
    
    // MARK: - Data Section
    
    private var dataSection: some View {
        Section("Data") {
            // Storage info
            HStack {
                Text("Cards")
                Spacer()
                Text("\(cards.count)")
                    .foregroundStyle(.secondary)
            }
            
            HStack {
                Text("Decks")
                Spacer()
                Text("\(decks.count)")
                    .foregroundStyle(.secondary)
            }
            
            HStack {
                Text("Media Storage")
                Spacer()
                Text(ImageManager.shared.formattedStorageUsed)
                    .foregroundStyle(.secondary)
            }
            
            // Backup
            Button {
                createBackup()
            } label: {
                HStack {
                    Text("Export Backup")
                    Spacer()
                    if backupManager.isExporting {
                        ProgressView()
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .disabled(backupManager.isExporting)
            
            Button {
                showingImportPicker = true
            } label: {
                HStack {
                    Text("Import Backup")
                    Spacer()
                    if backupManager.isImporting {
                        ProgressView()
                    } else {
                        Image(systemName: "square.and.arrow.down")
                    }
                }
            }
            .disabled(backupManager.isImporting)
            
            if let lastBackup = backupManager.lastBackupDate {
                HStack {
                    Text("Last Backup")
                    Spacer()
                    Text(lastBackup, style: .relative)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Reset
            Button(role: .destructive) {
                showingResetAlert = true
            } label: {
                Text("Reset All Data")
            }
        }
    }
    
    // MARK: - About Section
    
    private var aboutSection: some View {
        Section("About") {
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    .foregroundStyle(.secondary)
            }
            
            HStack {
                Text("Build")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                    .foregroundStyle(.secondary)
            }
            
            Link(destination: URL(string: "https://github.com")!) {
                HStack {
                    Text("Source Code")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
            
            Link(destination: URL(string: "https://apps.ankiweb.net/docs/manual.html")!) {
                HStack {
                    Text("Spaced Repetition Guide")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func createBackup() {
        Task {
            do {
                let url = try await backupManager.createBackup(modelContext: modelContext)
                exportURL = url
                showingBackupSheet = true
            } catch {
                print("Backup failed: \(error)")
            }
        }
    }
    
    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            Task {
                do {
                    // Need to access security-scoped resource
                    guard url.startAccessingSecurityScopedResource() else { return }
                    defer { url.stopAccessingSecurityScopedResource() }
                    
                    try await backupManager.restoreBackup(from: url, modelContext: modelContext)
                    
                    // Notify user to restart app
                    // In a real app, you'd want to reload the model container
                } catch {
                    print("Import failed: \(error)")
                }
            }
            
        case .failure(let error):
            print("File picker failed: \(error)")
        }
    }
    
    private func resetAllData() {
        // Delete all cards
        for card in cards {
            if let filename = card.frontImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
            if let filename = card.backImageFilename {
                ImageManager.shared.deleteImage(filename: filename)
            }
            modelContext.delete(card)
        }
        
        // Delete all decks
        for deck in decks {
            modelContext.delete(deck)
        }
        
        try? modelContext.save()
        HapticManager.shared.warning()
    }
}

// MARK: - Voice Settings View

struct VoiceSettingsView: View {
    @StateObject private var audioManager = AudioManager.shared
    @State private var searchText = ""
    @State private var selectedLanguage: String?
    
    var filteredVoices: [VoiceOption] {
        var voices = audioManager.availableVoices
        
        if let language = selectedLanguage {
            voices = voices.filter { $0.language.hasPrefix(language) }
        }
        
        if !searchText.isEmpty {
            voices = voices.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.languageName.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return voices
    }
    
    var body: some View {
        List {
            // Language filter
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        FilterPill(label: "All", isSelected: selectedLanguage == nil) {
                            selectedLanguage = nil
                        }
                        
                        ForEach(audioManager.commonLanguages, id: \.self) { lang in
                            FilterPill(
                                label: Locale.current.localizedString(forLanguageCode: lang) ?? lang,
                                isSelected: selectedLanguage == lang
                            ) {
                                selectedLanguage = lang
                            }
                        }
                    }
                }
            }
            
            // Voices
            Section("Voices") {
                ForEach(filteredVoices) { voice in
                    VoiceRow(
                        voice: voice,
                        isSelected: audioManager.selectedVoiceIdentifier == voice.identifier,
                        onSelect: {
                            audioManager.selectedVoiceIdentifier = voice.identifier
                            audioManager.saveSettings()
                            audioManager.speak("Hello, this is a sample of my voice.")
                        }
                    )
                }
            }
        }
        .navigationTitle("Voice")
        .searchable(text: $searchText, prompt: "Search voices")
    }
}

// MARK: - Filter Pill

struct FilterPill: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

// MARK: - Voice Row

struct VoiceRow: View {
    let voice: VoiceOption
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading) {
                    HStack {
                        Text(voice.name)
                        
                        if voice.quality == .enhanced {
                            Text("Enhanced")
                                .font(.caption2)
                                .foregroundStyle(.blue)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text(voice.languageName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.blue)
                }
            }
        }
        .foregroundStyle(.primary)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
