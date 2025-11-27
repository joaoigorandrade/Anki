//
//  AddCardView.swift
//  Anki
//
//  View for creating new flashcards
//

import SwiftUI
import SwiftData
import PhotosUI

struct AddCardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let deck: Deck
    
    @State private var front = ""
    @State private var back = ""
    @State private var frontImage: PhotosPickerItem?
    @State private var backImage: PhotosPickerItem?
    @State private var frontImagePreview: UIImage?
    @State private var backImagePreview: UIImage?
    @State private var isSaving = false
    @State private var showingImageOcclusion = false
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case front, back
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Front side
                    CardSideEditor(
                        title: "Front",
                        text: $front,
                        image: $frontImage,
                        imagePreview: $frontImagePreview,
                        placeholder: "Question or prompt...",
                        focused: $focusedField,
                        field: .front
                    )
                    
                    // Divider
                    HStack {
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(height: 1)
                        
                        Image(systemName: "arrow.up.arrow.down")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(height: 1)
                    }
                    .padding(.horizontal)
                    
                    // Back side
                    CardSideEditor(
                        title: "Back",
                        text: $back,
                        image: $backImage,
                        imagePreview: $backImagePreview,
                        placeholder: "Answer or explanation...",
                        focused: $focusedField,
                        field: .back
                    )
                    
                    // Quick add another
                    if !front.isEmpty && !back.isEmpty {
                        Button {
                            saveAndAddAnother()
                        } label: {
                            Label("Save & Add Another", systemImage: "plus.circle")
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding()
            }
            .navigationTitle("New Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCard()
                    }
                    .disabled(front.isEmpty || back.isEmpty || isSaving)
                }
                
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button("Done") {
                            focusedField = nil
                        }
                    }
                }
            }
            .disabled(isSaving)
            .overlay {
                if isSaving {
                    ProgressView()
                        .scaleEffect(1.5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                }
            }
        }
    }
    
    // MARK: - Save Actions
    
    private func saveCard() {
        Task {
            isSaving = true
            
            let card = Card(
                front: front.trimmingCharacters(in: .whitespacesAndNewlines),
                back: back.trimmingCharacters(in: .whitespacesAndNewlines),
                deck: deck
            )
            
            // Save images if present
            if let frontImage = frontImage {
                card.frontImageFilename = await ImageManager.shared.saveImage(from: frontImage)
            }
            
            if let backImage = backImage {
                card.backImageFilename = await ImageManager.shared.saveImage(from: backImage)
            }
            
            modelContext.insert(card)
            try? modelContext.save()
            
            HapticManager.shared.buttonTap()
            isSaving = false
            dismiss()
        }
    }
    
    private func saveAndAddAnother() {
        Task {
            isSaving = true
            
            let card = Card(
                front: front.trimmingCharacters(in: .whitespacesAndNewlines),
                back: back.trimmingCharacters(in: .whitespacesAndNewlines),
                deck: deck
            )
            
            if let frontImage = frontImage {
                card.frontImageFilename = await ImageManager.shared.saveImage(from: frontImage)
            }
            
            if let backImage = backImage {
                card.backImageFilename = await ImageManager.shared.saveImage(from: backImage)
            }
            
            modelContext.insert(card)
            try? modelContext.save()
            
            // Reset form
            front = ""
            back = ""
            frontImage = nil
            backImage = nil
            frontImagePreview = nil
            backImagePreview = nil
            focusedField = .front
            
            HapticManager.shared.reviewGood()
            isSaving = false
        }
    }
}

// MARK: - Card Side Editor

struct CardSideEditor: View {
    let title: String
    @Binding var text: String
    @Binding var image: PhotosPickerItem?
    @Binding var imagePreview: UIImage?
    let placeholder: String
    var focused: FocusState<AddCardView.Field?>.Binding
    let field: AddCardView.Field
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                PhotosPicker(selection: $image, matching: .images) {
                    Image(systemName: imagePreview == nil ? "photo.badge.plus" : "photo.fill")
                        .foregroundStyle(imagePreview == nil ? .blue : .green)
                }
            }
            
            // Image preview
            if let preview = imagePreview {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Button {
                        image = nil
                        imagePreview = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.white, .red)
                            .font(.title2)
                    }
                    .padding(8)
                }
            }
            
            // Text editor
            TextField(placeholder, text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(4...10)
                .focused(focused, equals: field)
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal)
        .onChange(of: image) { _, newValue in
            Task {
                if let newValue,
                   let data = try? await newValue.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    imagePreview = uiImage
                } else {
                    imagePreview = nil
                }
            }
        }
    }
}

// MARK: - Edit Card View

struct EditCardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @Bindable var card: Card
    
    @State private var front: String
    @State private var back: String
    @State private var frontImage: PhotosPickerItem?
    @State private var backImage: PhotosPickerItem?
    @State private var frontImagePreview: UIImage?
    @State private var backImagePreview: UIImage?
    @State private var isSaving = false
    @State private var showingResetAlert = false
    
    @FocusState private var focusedField: AddCardView.Field?
    
    init(card: Card) {
        self.card = card
        _front = State(initialValue: card.front)
        _back = State(initialValue: card.back)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Front side
                    EditCardSideEditor(
                        title: "Front",
                        text: $front,
                        existingFilename: card.frontImageFilename,
                        newImage: $frontImage,
                        imagePreview: $frontImagePreview
                    )
                    
                    // Divider
                    HStack {
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(height: 1)
                        
                        Image(systemName: "arrow.up.arrow.down")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(height: 1)
                    }
                    .padding(.horizontal)
                    
                    // Back side
                    EditCardSideEditor(
                        title: "Back",
                        text: $back,
                        existingFilename: card.backImageFilename,
                        newImage: $backImage,
                        imagePreview: $backImagePreview
                    )
                    
                    // Card info
                    VStack(spacing: 8) {
                        InfoRow(label: "Status", value: card.status.rawValue.capitalized)
                        InfoRow(label: "Interval", value: formatInterval(card.interval))
                        InfoRow(label: "Ease Factor", value: String(format: "%.0f%%", card.easeFactor * 100))
                        InfoRow(label: "Reviews", value: "\(card.repetitions)")
                        InfoRow(label: "Lapses", value: "\(card.lapses)")
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                    
                    // Reset button
                    Button(role: .destructive) {
                        showingResetAlert = true
                    } label: {
                        Label("Reset Progress", systemImage: "arrow.counterclockwise")
                    }
                    .padding(.top)
                }
                .padding(.vertical)
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCard()
                    }
                    .disabled(front.isEmpty || back.isEmpty || isSaving)
                }
            }
            .alert("Reset Progress", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    resetCard()
                }
            } message: {
                Text("This will reset the card to 'new' status and clear all learning progress.")
            }
            .disabled(isSaving)
        }
        .onAppear {
            loadExistingImages()
        }
    }
    
    // MARK: - Load Images
    
    private func loadExistingImages() {
        if let filename = card.frontImageFilename {
            frontImagePreview = ImageManager.shared.loadImage(filename: filename)
        }
        if let filename = card.backImageFilename {
            backImagePreview = ImageManager.shared.loadImage(filename: filename)
        }
    }
    
    // MARK: - Save
    
    private func saveCard() {
        Task {
            isSaving = true
            
            card.front = front.trimmingCharacters(in: .whitespacesAndNewlines)
            card.back = back.trimmingCharacters(in: .whitespacesAndNewlines)
            card.modifiedAt = Date()
            
            // Update front image if changed
            if let frontImage = frontImage {
                // Delete old image
                if let oldFilename = card.frontImageFilename {
                    ImageManager.shared.deleteImage(filename: oldFilename)
                }
                card.frontImageFilename = await ImageManager.shared.saveImage(from: frontImage)
            }
            
            // Update back image if changed
            if let backImage = backImage {
                if let oldFilename = card.backImageFilename {
                    ImageManager.shared.deleteImage(filename: oldFilename)
                }
                card.backImageFilename = await ImageManager.shared.saveImage(from: backImage)
            }
            
            try? modelContext.save()
            
            HapticManager.shared.buttonTap()
            isSaving = false
            dismiss()
        }
    }
    
    // MARK: - Reset
    
    private func resetCard() {
        card.status = .new
        card.interval = 0
        card.easeFactor = 2.5
        card.repetitions = 0
        card.nextReviewDate = Date()
        card.lapses = 0
        card.modifiedAt = Date()
        
        try? modelContext.save()
        HapticManager.shared.reviewAgain()
    }
    
    private func formatInterval(_ days: Double) -> String {
        if days < 1 {
            let minutes = Int(days * 24 * 60)
            return "\(max(1, minutes)) minutes"
        } else if days < 30 {
            return "\(Int(ceil(days))) days"
        } else if days < 365 {
            return String(format: "%.1f months", days / 30)
        } else {
            return String(format: "%.1f years", days / 365)
        }
    }
}

// MARK: - Edit Card Side Editor

struct EditCardSideEditor: View {
    let title: String
    @Binding var text: String
    let existingFilename: String?
    @Binding var newImage: PhotosPickerItem?
    @Binding var imagePreview: UIImage?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                PhotosPicker(selection: $newImage, matching: .images) {
                    Image(systemName: imagePreview == nil ? "photo.badge.plus" : "photo.fill")
                        .foregroundStyle(imagePreview == nil ? .blue : .green)
                }
            }
            
            // Image preview
            if let preview = imagePreview {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Button {
                        newImage = nil
                        imagePreview = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.white, .red)
                            .font(.title2)
                    }
                    .padding(8)
                }
            }
            
            // Text editor
            TextField("Enter text...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(4...10)
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal)
        .onChange(of: newImage) { _, newValue in
            Task {
                if let newValue,
                   let data = try? await newValue.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    imagePreview = uiImage
                }
            }
        }
    }
}

// MARK: - Info Row

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }
}

#Preview {
    AddCardView(deck: Deck(name: "Test"))
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
