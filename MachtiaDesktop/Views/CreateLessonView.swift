//
//  CreateLessonView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct CreateLessonView: View {
    @State private var inputText: String = ""
    @State private var inputType: InputType = .youtube
    @State private var lessonTitle: String = ""
    @State private var isProcessing: Bool = false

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

            Spacer()

            // Processing Status
            if isProcessing {
                HStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Procesando lección... (10-30 segundos)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: 600)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }

            // Action Buttons
            HStack(spacing: 16) {
                Button("Limpiar") {
                    inputText = ""
                    lessonTitle = ""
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
        // TODO: Implement lesson creation logic
        // - Extract transcript (if YouTube)
        // - Translate to Spanish (if needed)
        // - Chunk content
        // - Generate embeddings
        // - Store in SQLite

        // Simulate processing delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isProcessing = false
        }
    }
}

#Preview {
    CreateLessonView()
}
