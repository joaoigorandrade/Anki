//
//  AudioManager.swift
//  Anki
//
//  Handles offline text-to-speech using AVSpeechSynthesizer
//

import Foundation
import AVFoundation
import SwiftUI

// MARK: - Audio Manager

@MainActor
class AudioManager: ObservableObject {
    
    static let shared = AudioManager()
    
    private let synthesizer = AVSpeechSynthesizer()
    
    @Published var isSpeaking = false
    @Published var availableVoices: [VoiceOption] = []
    @Published var selectedVoiceIdentifier: String?
    @Published var speechRate: Float = AVSpeechUtteranceDefaultSpeechRate
    @Published var speechPitch: Float = 1.0
    
    private var delegate: SpeechDelegate?
    
    private init() {
        setupDelegate()
        loadAvailableVoices()
        loadSettings()
    }
    
    // MARK: - Setup
    
    private func setupDelegate() {
        delegate = SpeechDelegate { [weak self] in
            Task { @MainActor in
                self?.isSpeaking = false
            }
        }
        synthesizer.delegate = delegate
    }
    
    private func loadAvailableVoices() {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        
        // Group voices by language
        var voiceOptions: [VoiceOption] = []
        
        for voice in voices {
            // Prefer enhanced/premium voices
            let quality: VoiceQuality = voice.quality == .enhanced ? .enhanced : .standard
            
            let option = VoiceOption(
                identifier: voice.identifier,
                name: voice.name,
                language: voice.language,
                languageName: Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language,
                quality: quality
            )
            voiceOptions.append(option)
        }
        
        // Sort by language name, then by quality (enhanced first)
        availableVoices = voiceOptions.sorted { v1, v2 in
            if v1.languageName != v2.languageName {
                return v1.languageName < v2.languageName
            }
            return v1.quality == .enhanced && v2.quality == .standard
        }
    }
    
    // MARK: - Speech Control
    
    func speak(_ text: String, language: String? = nil) {
        stop()
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = speechRate
        utterance.pitchMultiplier = speechPitch
        
        // Set voice
        if let voiceId = selectedVoiceIdentifier,
           let voice = AVSpeechSynthesisVoice(identifier: voiceId) {
            utterance.voice = voice
        } else if let language = language,
                  let voice = AVSpeechSynthesisVoice(language: language) {
            utterance.voice = voice
        }
        
        isSpeaking = true
        synthesizer.speak(utterance)
    }
    
    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
    }
    
    func pause() {
        synthesizer.pauseSpeaking(at: .word)
    }
    
    func resume() {
        synthesizer.continueSpeaking()
    }
    
    // MARK: - Language Detection
    
    func detectLanguage(for text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue
    }
    
    func speakWithAutoLanguage(_ text: String) {
        let language = detectLanguage(for: text)
        speak(text, language: language)
    }
    
    // MARK: - Settings Persistence
    
    private func loadSettings() {
        let defaults = UserDefaults.standard
        selectedVoiceIdentifier = defaults.string(forKey: "selectedVoiceIdentifier")
        speechRate = defaults.float(forKey: "speechRate")
        speechPitch = defaults.float(forKey: "speechPitch")
        
        // Set defaults if not configured
        if speechRate == 0 {
            speechRate = AVSpeechUtteranceDefaultSpeechRate
        }
        if speechPitch == 0 {
            speechPitch = 1.0
        }
    }
    
    func saveSettings() {
        let defaults = UserDefaults.standard
        defaults.set(selectedVoiceIdentifier, forKey: "selectedVoiceIdentifier")
        defaults.set(speechRate, forKey: "speechRate")
        defaults.set(speechPitch, forKey: "speechPitch")
    }
    
    // MARK: - Get Voices for Language
    
    func voices(for languageCode: String) -> [VoiceOption] {
        return availableVoices.filter { $0.language.hasPrefix(languageCode) }
    }
    
    var commonLanguages: [String] {
        let languages = Set(availableVoices.map { String($0.language.prefix(2)) })
        return Array(languages).sorted()
    }
}

// MARK: - Voice Option

struct VoiceOption: Identifiable, Hashable {
    var id: String { identifier }
    let identifier: String
    let name: String
    let language: String
    let languageName: String
    let quality: VoiceQuality
}

enum VoiceQuality {
    case standard
    case enhanced
    
    var displayName: String {
        switch self {
        case .standard: return "Standard"
        case .enhanced: return "Enhanced"
        }
    }
}

// MARK: - Speech Delegate

import NaturalLanguage

private class SpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    let onFinish: () -> Void
    
    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onFinish()
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        onFinish()
    }
}

// MARK: - Preview Audio Button

struct AudioButton: View {
    let text: String
    @ObservedObject var audioManager = AudioManager.shared
    
    var body: some View {
        Button {
            if audioManager.isSpeaking {
                audioManager.stop()
            } else {
                audioManager.speakWithAutoLanguage(text)
            }
        } label: {
            Image(systemName: audioManager.isSpeaking ? "stop.circle.fill" : "speaker.wave.2.fill")
                .font(.title2)
                .foregroundStyle(audioManager.isSpeaking ? .red : .blue)
        }
        .buttonStyle(.plain)
    }
}
