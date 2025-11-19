//
//  ExportView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct ExportView: View {
    @State private var selectedLessons: Set<UUID> = []
    @State private var exportFormat: ExportFormat = .lessonpack
    @State private var isExporting: Bool = false
    @State private var exportProgress: Double = 0.0
    @State private var lessons: [LessonItem] = LessonItem.sampleData

    enum ExportFormat: String, CaseIterable {
        case lessonpack = "Lesson Pack (.lessonpack)"
        case sqlite = "SQLite Database (.db)"
    }

    var body: some View {
        VStack(spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Exportar Lecciones")
                    .font(.largeTitle)
                    .bold()
                Text("Selecciona las lecciones para exportar al app móvil")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // Export Format Selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Formato de exportación")
                    .font(.headline)
                Picker("Formato", selection: $exportFormat) {
                    ForEach(ExportFormat.allCases, id: \.self) { format in
                        Text(format.rawValue).tag(format)
                    }
                }
                .pickerStyle(.radioGroup)
                .frame(maxWidth: 400)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Lesson Selection
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Lecciones disponibles")
                        .font(.headline)
                    Spacer()
                    Button(selectedLessons.count == lessons.count ? "Deseleccionar todo" : "Seleccionar todo") {
                        if selectedLessons.count == lessons.count {
                            selectedLessons.removeAll()
                        } else {
                            selectedLessons = Set(lessons.map { $0.id })
                        }
                    }
                    .buttonStyle(.link)
                }

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(lessons) { lesson in
                            ExportLessonRow(
                                lesson: lesson,
                                isSelected: selectedLessons.contains(lesson.id)
                            ) { selected in
                                if selected {
                                    selectedLessons.insert(lesson.id)
                                } else {
                                    selectedLessons.remove(lesson.id)
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: 300)
                .border(Color.gray.opacity(0.3), width: 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Export Stats
            if !selectedLessons.isEmpty {
                HStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Lecciones seleccionadas")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(selectedLessons.count)")
                            .font(.title2)
                            .bold()
                    }

                    Divider()
                        .frame(height: 40)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total de fragmentos")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(totalChunks)")
                            .font(.title2)
                            .bold()
                    }

                    Divider()
                        .frame(height: 40)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tamaño estimado")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(estimatedSize)
                            .font(.title2)
                            .bold()
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }

            Spacer()

            // Export Progress
            if isExporting {
                VStack(spacing: 12) {
                    ProgressView(value: exportProgress, total: 1.0)
                        .frame(maxWidth: 600)
                    Text("Exportando lecciones... \(Int(exportProgress * 100))%")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: 600)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }

            // Action Buttons
            HStack(spacing: 16) {
                Button("Cancelar") {
                    selectedLessons.removeAll()
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)

                Button("Exportar") {
                    exportLessons()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedLessons.isEmpty || isExporting)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var totalChunks: Int {
        lessons.filter { selectedLessons.contains($0.id) }
            .reduce(0) { $0 + $1.chunkCount }
    }

    private var estimatedSize: String {
        let chunks = totalChunks
        let sizeInMB = Double(chunks) * 0.5 // Rough estimate: 0.5MB per chunk
        return String(format: "%.1f MB", sizeInMB)
    }

    private func exportLessons() {
        isExporting = true
        exportProgress = 0.0

        // TODO: Implement actual export logic
        // - Create .lessonpack file (SQLite database)
        // - Copy selected lesson chunks and embeddings
        // - Compress if needed
        // - Save to user-selected location

        // Simulate export progress
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { timer in
            exportProgress += 0.05
            if exportProgress >= 1.0 {
                timer.invalidate()
                isExporting = false
                exportProgress = 0.0
            }
        }
    }
}

struct ExportLessonRow: View {
    let lesson: LessonItem
    let isSelected: Bool
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Toggle("", isOn: Binding(
                get: { isSelected },
                set: { onToggle($0) }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()

            Image(systemName: lesson.sourceType == .youtube ? "play.rectangle.fill" : "doc.text.fill")
                .foregroundColor(lesson.sourceType == .youtube ? .red : .blue)

            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title)
                    .font(.subheadline)
                Text("\(lesson.chunkCount) fragmentos")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(12)
        .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        .cornerRadius(6)
    }
}

#Preview {
    ExportView()
}
