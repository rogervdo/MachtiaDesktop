//
//  LessonDetailView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

/// Detailed view of a lesson showing all its sources and chunks
struct LessonDetailView: View {
    @EnvironmentObject var lessonManager: LessonManager
    @State private var lesson: Lesson
    @State private var selectedSourceId: UUID?
    @State private var showAddSourceSheet = false

    init(lesson: Lesson) {
        _lesson = State(initialValue: lesson)
        _selectedSourceId = State(initialValue: lesson.sources.first?.id)
    }

    var body: some View {
        HSplitView {
            // Left: Sources list
            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text(lesson.title)
                        .font(.title2)
                        .bold()
                    Text(lesson.description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Divider()

                // Stats
                HStack(spacing: 20) {
                    StatBadge(
                        icon: "doc.text",
                        value: "\(lesson.sources.count)",
                        label: "Fuentes"
                    )
                    StatBadge(
                        icon: "square.split.2x2",
                        value: "\(lesson.totalChunks)",
                        label: "Fragmentos"
                    )
                    StatBadge(
                        icon: "textformat.size",
                        value: "\(lesson.totalWords)",
                        label: "Palabras"
                    )
                }
                .font(.caption)

                Divider()

                // Sources header
                HStack {
                    Text("Fuentes de Contenido")
                        .font(.headline)

                    Spacer()

                    Button {
                        showAddSourceSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .buttonStyle(.borderless)
                }

                // Sources list
                if lesson.sources.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("No hay fuentes")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Button("Agregar Primera Fuente") {
                            showAddSourceSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(lesson.sources) { source in
                                SourceRow(
                                    source: source,
                                    isSelected: selectedSourceId == source.id
                                ) {
                                    selectedSourceId = source.id
                                }
                            }
                        }
                    }
                }

                Spacer()
            }
            .padding()
            .frame(minWidth: 300, maxWidth: 400)

            // Right: Source detail with chunks
            if let selectedSource = lesson.sources.first(where: { $0.id == selectedSourceId }) {
                SourceDetailView(source: selectedSource)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "square.stack.3d.up.slash")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Selecciona una fuente para ver sus fragmentos")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showAddSourceSheet) {
            AddSourceSheet(lesson: $lesson)
        }
        .onReceive(lessonManager.$lessons) { lessons in
            // Update lesson when it changes in the manager
            if let updatedLesson = lessons.first(where: { $0.id == lesson.id }) {
                lesson = updatedLesson
            }
        }
    }
}

// MARK: - Supporting Views

struct StatBadge: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(value)
                    .bold()
            }
            Text(label)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct SourceRow: View {
    let source: ContentSource
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: iconName)
                .font(.title3)
                .foregroundColor(isSelected ? .white : .blue)
                .frame(width: 30)

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(source.displayTitle)
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : .primary)

                HStack(spacing: 12) {
                    Label("\(source.chunks.count)", systemImage: "square.split.2x2")
                    Label("\(source.wordCount)", systemImage: "textformat.size")
                }
                .font(.caption)
                .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
            }

            Spacer()
        }
        .padding(12)
        .background(isSelected ? Color.blue : Color.gray.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.blue : Color.gray.opacity(0.2), lineWidth: 1)
        )
        .onTapGesture {
            onSelect()
        }
    }

    private var iconName: String {
        switch source.type {
        case .youtube:
            return "play.rectangle.fill"
        case .text:
            return "doc.text.fill"
        }
    }
}

struct SourceDetailView: View {
    let source: ContentSource

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(source.displayTitle)
                        .font(.title2)
                        .bold()
                    Text(source.type.displayName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text("\(source.chunks.count) fragmentos")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Chunks
            if source.chunks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "xmark.square")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("No hay fragmentos")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(source.chunks) { chunk in
                            ChunkDetailCard(chunk: chunk)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
        .padding()
    }
}

struct ChunkDetailCard: View {
    let chunk: TextChunk

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text(chunk.displayTitle)
                    .font(.headline)

                if chunk.hasOverlap {
                    Image(systemName: "link")
                        .font(.caption)
                        .foregroundColor(.orange)
                }

                Spacer()

                Text("\(chunk.wordCount) palabras")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(wordCountColor.opacity(0.2))
                    .foregroundColor(wordCountColor)
                    .cornerRadius(4)
            }

            Divider()

            // Text
            Text(chunk.text)
                .font(.body)
                .lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Translation status
            if let translation = chunk.translation {
                Divider()
                HStack(spacing: 8) {
                    Image(systemName: "globe")
                        .foregroundColor(.green)
                    Text("Traducción disponible")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "globe")
                        .foregroundColor(.gray)
                    Text("Sin traducción")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }

    private var wordCountColor: Color {
        if chunk.wordCount < 300 {
            return .orange
        } else if chunk.wordCount > 500 {
            return .red
        } else {
            return .green
        }
    }
}

struct AddSourceSheet: View {
    @EnvironmentObject var lessonManager: LessonManager
    @Environment(\.dismiss) var dismiss
    @Binding var lesson: Lesson

    @State private var sourceType: SourceType = .text
    @State private var sourceTitle: String = ""
    @State private var content: String = ""
    @State private var cleanWithLLM: Bool = true
    @State private var isProcessing: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 20) {
            Text("Agregar Nueva Fuente")
                .font(.title2)
                .bold()

            Divider()

            // Source type picker
            Picker("Tipo", selection: $sourceType) {
                Text("Texto").tag(SourceType.text)
                Text("YouTube").tag(SourceType.youtube(url: ""))
            }
            .pickerStyle(.segmented)

            // Source title
            TextField("Título de la fuente (opcional)", text: $sourceTitle)
                .textFieldStyle(.roundedBorder)

            // Content input
            if case .youtube = sourceType {
                TextField("URL de YouTube", text: $content)
                    .textFieldStyle(.roundedBorder)
            } else {
                TextEditor(text: $content)
                    .font(.body)
                    .frame(minHeight: 200)
                    .border(Color.gray.opacity(0.3), width: 1)
            }

            // Clean with LLM toggle
            Toggle("Limpiar texto con LLM", isOn: $cleanWithLLM)

            // Error message
            if let error = errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
            }

            Spacer()

            // Buttons
            HStack {
                Button("Cancelar") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                .disabled(isProcessing)

                Button(isProcessing ? "Procesando..." : "Agregar Fuente") {
                    addSource()
                }
                .buttonStyle(.borderedProminent)
                .disabled(content.isEmpty || isProcessing)
            }
        }
        .padding(30)
        .frame(width: 600, height: 500)
    }

    private func addSource() {
        isProcessing = true
        errorMessage = nil

        Task {
            do {
                let finalSourceType: SourceType
                if case .youtube = sourceType {
                    finalSourceType = .youtube(url: content)
                } else {
                    finalSourceType = .text
                }

                let _ = try await lessonManager.addSource(
                    to: lesson,
                    type: finalSourceType,
                    title: sourceTitle.isEmpty ? finalSourceType.displayName : sourceTitle,
                    content: content,
                    cleanWithLLM: cleanWithLLM
                )

                await MainActor.run {
                    isProcessing = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isProcessing = false
                }
            }
        }
    }
}

#Preview {
    let sampleLesson = Lesson(
        title: "Cultivo de Café",
        description: "Introducción al cultivo de café",
        sources: []
    )
    return LessonDetailView(lesson: sampleLesson)
        .environmentObject(LessonManager())
        .frame(width: 1200, height: 700)
}
