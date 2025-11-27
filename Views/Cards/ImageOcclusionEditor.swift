//
//  ImageOcclusionEditor.swift
//  Anki
//
//  Editor for creating image occlusion cards
//

import SwiftUI
import PhotosUI

struct ImageOcclusionEditor: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let deck: Deck
    
    @State private var selectedImage: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var occlusionRects: [OcclusionRect] = []
    @State private var selectedRectId: UUID?
    @State private var isDrawing = false
    @State private var currentDrawRect: CGRect = .zero
    @State private var drawStart: CGPoint = .zero
    @State private var isSaving = false
    @State private var cardTitle = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let image = image {
                    // Image editor
                    imageEditor(image: image)
                    
                    // Toolbar
                    toolbar
                } else {
                    // Image picker
                    imagePicker
                }
            }
            .navigationTitle("Image Occlusion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create Cards") {
                        createCards()
                    }
                    .disabled(image == nil || occlusionRects.isEmpty || isSaving)
                }
            }
            .disabled(isSaving)
            .overlay {
                if isSaving {
                    ProgressView("Creating cards...")
                        .padding()
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(radius: 10)
                }
            }
        }
    }
    
    // MARK: - Image Picker
    
    private var imagePicker: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "rectangle.center.inset.filled.badge.plus")
                .font(.system(size: 60))
                .foregroundStyle(.blue)
            
            Text("Select an Image")
                .font(.title2.bold())
            
            Text("Choose an image to create occlusion cards.\nTap to add rectangles that will hide parts of the image.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            PhotosPicker(selection: $selectedImage, matching: .images) {
                Label("Choose Image", systemImage: "photo.on.rectangle")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            
            Spacer()
        }
        .onChange(of: selectedImage) { _, newValue in
            loadImage(from: newValue)
        }
    }
    
    // MARK: - Image Editor
    
    private func imageEditor(image: UIImage) -> some View {
        GeometryReader { geometry in
            let imageSize = calculateImageSize(image: image, in: geometry.size)
            let imageOrigin = CGPoint(
                x: (geometry.size.width - imageSize.width) / 2,
                y: (geometry.size.height - imageSize.height) / 2
            )
            
            ZStack {
                // Background
                Color.black.opacity(0.1)
                
                // Image
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: imageSize.width, height: imageSize.height)
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                
                // Occlusion rectangles
                ForEach(occlusionRects) { rect in
                    let absoluteRect = normalizedToAbsolute(rect, imageSize: imageSize, imageOrigin: imageOrigin)
                    
                    OcclusionRectView(
                        rect: rect,
                        absoluteRect: absoluteRect,
                        isSelected: selectedRectId == rect.id,
                        onTap: {
                            selectedRectId = rect.id
                        },
                        onDelete: {
                            deleteRect(rect)
                        }
                    )
                }
                
                // Current drawing rect
                if isDrawing {
                    Rectangle()
                        .fill(Color.red.opacity(0.5))
                        .border(Color.red, width: 2)
                        .frame(width: currentDrawRect.width, height: currentDrawRect.height)
                        .position(
                            x: currentDrawRect.midX,
                            y: currentDrawRect.midY
                        )
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        handleDragChange(value: value, imageSize: imageSize, imageOrigin: imageOrigin)
                    }
                    .onEnded { value in
                        handleDragEnd(value: value, imageSize: imageSize, imageOrigin: imageOrigin)
                    }
            )
            .onTapGesture { location in
                // Deselect on tap outside
                selectedRectId = nil
            }
        }
    }
    
    // MARK: - Toolbar
    
    private var toolbar: some View {
        VStack(spacing: 12) {
            // Card title
            TextField("Card title (optional)", text: $cardTitle)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)
            
            HStack {
                // Rect count
                Text("\(occlusionRects.count) rectangle\(occlusionRects.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                // Clear all
                Button(role: .destructive) {
                    occlusionRects.removeAll()
                    selectedRectId = nil
                } label: {
                    Label("Clear All", systemImage: "trash")
                        .font(.subheadline)
                }
                .disabled(occlusionRects.isEmpty)
                
                // Change image
                PhotosPicker(selection: $selectedImage, matching: .images) {
                    Label("Change Image", systemImage: "photo")
                        .font(.subheadline)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Helpers
    
    private func loadImage(from item: PhotosPickerItem?) {
        guard let item else { return }
        
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                image = uiImage
                occlusionRects.removeAll()
            }
        }
    }
    
    private func calculateImageSize(image: UIImage, in containerSize: CGSize) -> CGSize {
        let imageAspect = image.size.width / image.size.height
        let containerAspect = containerSize.width / containerSize.height
        
        if imageAspect > containerAspect {
            // Image is wider
            let width = containerSize.width
            let height = width / imageAspect
            return CGSize(width: width, height: height)
        } else {
            // Image is taller
            let height = containerSize.height
            let width = height * imageAspect
            return CGSize(width: width, height: height)
        }
    }
    
    private func normalizedToAbsolute(_ rect: OcclusionRect, imageSize: CGSize, imageOrigin: CGPoint) -> CGRect {
        CGRect(
            x: imageOrigin.x + rect.x * imageSize.width,
            y: imageOrigin.y + rect.y * imageSize.height,
            width: rect.width * imageSize.width,
            height: rect.height * imageSize.height
        )
    }
    
    private func absoluteToNormalized(_ rect: CGRect, imageSize: CGSize, imageOrigin: CGPoint) -> OcclusionRect {
        OcclusionRect(
            x: (rect.minX - imageOrigin.x) / imageSize.width,
            y: (rect.minY - imageOrigin.y) / imageSize.height,
            width: rect.width / imageSize.width,
            height: rect.height / imageSize.height
        )
    }
    
    private func handleDragChange(value: DragGesture.Value, imageSize: CGSize, imageOrigin: CGPoint) {
        if !isDrawing {
            isDrawing = true
            drawStart = value.startLocation
        }
        
        let minX = min(drawStart.x, value.location.x)
        let minY = min(drawStart.y, value.location.y)
        let width = abs(value.location.x - drawStart.x)
        let height = abs(value.location.y - drawStart.y)
        
        currentDrawRect = CGRect(x: minX, y: minY, width: width, height: height)
    }
    
    private func handleDragEnd(value: DragGesture.Value, imageSize: CGSize, imageOrigin: CGPoint) {
        isDrawing = false
        
        // Only add if rect is meaningful size
        guard currentDrawRect.width > 20 && currentDrawRect.height > 20 else {
            currentDrawRect = .zero
            return
        }
        
        // Check if rect is within image bounds
        let imageRect = CGRect(origin: imageOrigin, size: imageSize)
        let clampedRect = currentDrawRect.intersection(imageRect)
        
        guard !clampedRect.isEmpty else {
            currentDrawRect = .zero
            return
        }
        
        // Convert to normalized coordinates
        let normalizedRect = absoluteToNormalized(clampedRect, imageSize: imageSize, imageOrigin: imageOrigin)
        occlusionRects.append(normalizedRect)
        
        HapticManager.shared.buttonTap()
        currentDrawRect = .zero
    }
    
    private func deleteRect(_ rect: OcclusionRect) {
        occlusionRects.removeAll { $0.id == rect.id }
        if selectedRectId == rect.id {
            selectedRectId = nil
        }
        HapticManager.shared.buttonTap()
    }
    
    // MARK: - Create Cards
    
    private func createCards() {
        guard let image = image else { return }
        
        Task {
            isSaving = true
            
            // Save the base image
            guard let imageFilename = await ImageManager.shared.saveImage(image) else {
                isSaving = false
                return
            }
            
            // Create one card per occlusion rectangle
            for (index, rect) in occlusionRects.enumerated() {
                let card = Card(
                    front: cardTitle.isEmpty ? "What is hidden?" : "\(cardTitle) - Part \(index + 1)",
                    back: "Reveal the hidden area",
                    deck: deck
                )
                
                card.frontImageFilename = imageFilename
                card.occlusionRects = [rect]
                
                modelContext.insert(card)
            }
            
            try? modelContext.save()
            
            HapticManager.shared.sessionComplete()
            isSaving = false
            dismiss()
        }
    }
}

// MARK: - Occlusion Rect View

struct OcclusionRectView: View {
    let rect: OcclusionRect
    let absoluteRect: CGRect
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        ZStack {
            // Rectangle
            Rectangle()
                .fill(Color.red.opacity(0.6))
                .border(isSelected ? Color.yellow : Color.red, width: isSelected ? 3 : 2)
            
            // Delete button when selected
            if isSelected {
                VStack {
                    HStack {
                        Spacer()
                        Button(action: onDelete) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.white, .red)
                                .font(.title2)
                        }
                        .offset(x: 10, y: -10)
                    }
                    Spacer()
                }
            }
            
            // Label
            if !rect.label.isEmpty {
                Text(rect.label)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(4)
                    .background(Color.black.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
        .frame(width: absoluteRect.width, height: absoluteRect.height)
        .position(x: absoluteRect.midX, y: absoluteRect.midY)
        .onTapGesture {
            onTap()
        }
    }
}

// MARK: - Occlusion Card View (for display during study)

struct OcclusionCardView: View {
    let imageFilename: String
    let occlusionRects: [OcclusionRect]
    let showOcclusions: Bool
    
    var body: some View {
        GeometryReader { geometry in
            if let image = ImageManager.shared.loadImage(filename: imageFilename) {
                let imageSize = calculateImageSize(image: image, in: geometry.size)
                
                ZStack {
                    // Base image
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                    
                    // Occlusion overlays
                    if showOcclusions {
                        ForEach(occlusionRects) { rect in
                            Rectangle()
                                .fill(Color.red)
                                .frame(
                                    width: rect.width * imageSize.width,
                                    height: rect.height * imageSize.height
                                )
                                .position(
                                    x: (rect.x + rect.width / 2) * imageSize.width,
                                    y: (rect.y + rect.height / 2) * imageSize.height
                                )
                        }
                    }
                }
            }
        }
    }
    
    private func calculateImageSize(image: UIImage, in containerSize: CGSize) -> CGSize {
        let imageAspect = image.size.width / image.size.height
        let containerAspect = containerSize.width / containerSize.height
        
        if imageAspect > containerAspect {
            let width = containerSize.width
            let height = width / imageAspect
            return CGSize(width: width, height: height)
        } else {
            let height = containerSize.height
            let width = height * imageAspect
            return CGSize(width: width, height: height)
        }
    }
}

#Preview {
    ImageOcclusionEditor(deck: Deck(name: "Test"))
        .modelContainer(for: [Deck.self, Card.self, ReviewLog.self], inMemory: true)
}
