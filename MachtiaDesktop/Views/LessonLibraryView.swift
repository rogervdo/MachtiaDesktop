//
//  LessonLibraryView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct LessonLibraryView: View {
    @State private var searchText: String = ""
    @State private var lessons: [LessonItem] = LessonItem.sampleData

    var filteredLessons: [LessonItem] {
        if searchText.isEmpty {
            return lessons
        } else {
            return lessons.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Biblioteca de Lecciones")
                            .font(.largeTitle)
                            .bold()
                        Text("\(lessons.count) lecciones creadas")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 30)
                .padding(.top, 30)
                .padding(.bottom, 20)

                Divider()
            }

            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Buscar lecciones...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal, 30)
            .padding(.vertical, 16)

            // Lesson List
            if filteredLessons.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "books.vertical")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    Text(searchText.isEmpty ? "No hay lecciones" : "No se encontraron lecciones")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    if searchText.isEmpty {
                        Text("Crea tu primera lección en la pestaña 'Crear'")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredLessons) { lesson in
                            LessonRow(lesson: lesson)
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.vertical, 16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct LessonRow: View {
    let lesson: LessonItem
    
    private var iconName: String {
        lesson.sourceType == .youtube ? "play.rectangle.fill" : "doc.text.fill"
    }
    
    private var iconColor: Color {
        lesson.sourceType == .youtube ? .red : .blue
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            Image(systemName: iconName)
                .font(.system(size: 32))
                .foregroundColor(iconColor)
                .frame(width: 50)

            // Lesson Info
            VStack(alignment: .leading, spacing: 6) {
                Text(lesson.title)
                    .font(.headline)
                HStack(spacing: 16) {
                    Label("\(lesson.chunkCount) fragmentos", systemImage: "square.split.2x2")
                    Label {
                        Text(lesson.createdDate, style: .date)
                    } icon: {
                        Image(systemName: "calendar")
                    }
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            // Actions
            HStack(spacing: 8) {
                Button(action: { editLesson(lesson) }) {
                    Image(systemName: "pencil")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.bordered)
                .help("Editar lección")

                Button(action: { deleteLesson(lesson) }) {
                    Image(systemName: "trash")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .help("Eliminar lección")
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

    private func editLesson(_ lesson: LessonItem) {
        // TODO: Implement edit functionality
    }

    private func deleteLesson(_ lesson: LessonItem) {
        // TODO: Implement delete functionality
    }
}

// Sample Data Model
struct LessonItem: Identifiable {
    let id = UUID()
    let title: String
    let sourceType: SourceType
    let chunkCount: Int
    let createdDate: Date

    enum SourceType {
        case youtube
        case text
    }

    static let sampleData: [LessonItem] = [
        LessonItem(
            title: "Introducción al Cultivo de Café",
            sourceType: .youtube,
            chunkCount: 12,
            createdDate: Date().addingTimeInterval(-86400 * 7)
        ),
        LessonItem(
            title: "Técnicas de Poda para Cafetales",
            sourceType: .text,
            chunkCount: 8,
            createdDate: Date().addingTimeInterval(-86400 * 3)
        ),
        LessonItem(
            title: "Control de Plagas Orgánico",
            sourceType: .youtube,
            chunkCount: 15,
            createdDate: Date().addingTimeInterval(-86400 * 1)
        ),
    ]
}

#Preview {
    LessonLibraryView()
}
