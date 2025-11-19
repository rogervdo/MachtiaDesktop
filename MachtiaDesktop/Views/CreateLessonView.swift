//
//  CreateLessonView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct CreateLessonView: View {
    @EnvironmentObject var lessonManager: LessonManager

    @State private var inputText: String = ""
    @State private var inputType: InputType = .youtube
    @State private var lessonTitle: String = ""
    @State private var lessonDescription: String = ""
    @State private var sourceTitle: String = ""
    @State private var cleanWithLLM: Bool = true
    @State private var isProcessing: Bool = false
    @State private var processingStep: String = ""
    @State private var errorMessage: String?
    @State private var showSuccess: Bool = false
    @State private var createdLesson: Lesson?

    enum InputType: String, CaseIterable {
        case youtube = "YouTube URL"
        case text = "Texto directo"
    }

    var body: some View {
        VStack(spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Crear Nueva Lección")
                    .font(.largeTitle)
                    .bold()
                Text("Pega un URL de YouTube o texto para crear una lección")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // Input Type Selector
            Picker("Tipo de entrada", selection: $inputType) {
                ForEach(InputType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 400)

            // Lesson Title
            VStack(alignment: .leading, spacing: 8) {
                Text("Título de la lección")
                    .font(.headline)
                TextField("Ej: Introducción al Cultivo de Café", text: $lessonTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 600)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Lesson Description
            VStack(alignment: .leading, spacing: 8) {
                Text("Descripción (opcional)")
                    .font(.headline)
                TextField("Breve descripción de la lección", text: $lessonDescription)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 600)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Source Title
            VStack(alignment: .leading, spacing: 8) {
                Text("Título de la fuente (opcional)")
                    .font(.headline)
                TextField(inputType == .youtube ? "Ej: Video sobre técnicas de riego" : "Ej: Manual de fertilización", text: $sourceTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 600)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Input Area
            VStack(alignment: .leading, spacing: 8) {
                Text(inputType == .youtube ? "YouTube URL" : "Contenido del texto")
                    .font(.headline)

                if inputType == .youtube {
                    TextField("https://www.youtube.com/watch?v=...", text: $inputText)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 600)
                } else {
                    TextEditor(text: $inputText)
                        .font(.body)
                        .frame(maxWidth: 600, minHeight: 200)
                        .border(Color.gray.opacity(0.3), width: 1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // LLM Cleaning Option
            Toggle("Limpiar texto con LLM (recomendado para texto, opcional para YouTube)", isOn: $cleanWithLLM)
                .toggleStyle(.switch)
                .frame(maxWidth: 600, alignment: .leading)
                .disabled(isProcessing)

            if inputType == .youtube {
                Text("💡 Tip: Desactiva la limpieza LLM si tienes problemas con videos de YouTube")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .frame(maxWidth: 600, alignment: .leading)
            }

            Spacer()

            // Error Message
            if let error = errorMessage {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: 600)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
            }

            // Processing Status
            if isProcessing {
                HStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(0.8)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Procesando lección...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(processingStep)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: 600)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }

            // Success Message
            if showSuccess, let lesson = createdLesson {
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Lección creada exitosamente!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Text("\(lesson.sources.first?.chunks.count ?? 0) fragmentos creados")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: 600)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }

            // Action Buttons
            HStack(spacing: 16) {
                Button("Limpiar") {
                    clearForm()
                }
                .buttonStyle(.bordered)
                .disabled(isProcessing)

                Button("Crear Lección") {
                    createLesson()
                }
                .buttonStyle(.borderedProminent)
                .disabled(inputText.isEmpty || lessonTitle.isEmpty || isProcessing)
            }
            .frame(maxWidth: 600, alignment: .trailing)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func createLesson() {
        isProcessing = true
        errorMessage = nil
        showSuccess = false
        createdLesson = nil

        Task {
            do {
                // Step 1: Create lesson
                processingStep = "Creando lección..."
                let lesson = lessonManager.createLesson(
                    title: lessonTitle,
                    description: lessonDescription.isEmpty ? "Sin descripción" : lessonDescription
                )

                // Step 2: Determine source type
                let sourceType: SourceType
                if inputType == .youtube {
                    sourceType = .youtube(url: inputText)
                    processingStep = "Extrayendo transcripción de YouTube..."
                } else {
                    sourceType = .text
                }

                // Step 3: Add source with content
                let finalSourceTitle = sourceTitle.isEmpty ? sourceType.displayName : sourceTitle
                processingStep = cleanWithLLM ? "Limpiando texto con LLM..." : "Procesando contenido..."

                let _ = try await lessonManager.addSource(
                    to: lesson,
                    type: sourceType,
                    title: finalSourceTitle,
                    content: inputText,
                    cleanWithLLM: cleanWithLLM
                )

                // Success!
                await MainActor.run {
                    if let updatedLesson = lessonManager.getLesson(id: lesson.id) {
                        createdLesson = updatedLesson
                        showSuccess = true
                        print("✅ [CreateLessonView] Lesson created successfully!")
                    }

                    isProcessing = false
                    processingStep = ""

                    // Clear form after 2 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        clearForm()
                    }
                }

            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isProcessing = false
                    processingStep = ""
                    print("❌ [CreateLessonView] Error creating lesson: \(error.localizedDescription)")
                }
            }
        }
    }

    private func clearForm() {
        inputText = ""
        lessonTitle = ""
        lessonDescription = ""
        sourceTitle = ""
        errorMessage = nil
        showSuccess = false
        createdLesson = nil
    }
}

#Preview {
    CreateLessonView()
}
