//
//  LessonLibraryView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct LessonLibraryView: View {
    @EnvironmentObject var lessonManager: LessonManager
    @State private var searchText: String = ""
    @State private var selectedLesson: Lesson?
    @State private var showDeleteConfirmation = false
    @State private var lessonToDelete: Lesson?

    var filteredLessons: [Lesson] {
        if searchText.isEmpty {
            return lessonManager.lessons
        } else {
            return lessonManager.searchLessons(query: searchText)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Biblioteca de Lecciones")
                                .font(.largeTitle)
                                .bold()
                            Text("\(lessonManager.lessons.count) lecciones creadas")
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
                                LessonRow(
                                    lesson: lesson,
                                    onView: {
                                        selectedLesson = lesson
                                    },
                                    onDelete: {
                                        lessonToDelete = lesson
                                        showDeleteConfirmation = true
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 30)
                        .padding(.vertical, 16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationDestination(item: $selectedLesson) { lesson in
                LessonDetailView(lesson: lesson)
            }
        }
        .alert("Eliminar Lección", isPresented: $showDeleteConfirmation) {
            Button("Cancelar", role: .cancel) {}
            Button("Eliminar", role: .destructive) {
                if let lesson = lessonToDelete {
                    lessonManager.deleteLesson(lesson)
                }
            }
        } message: {
            if let lesson = lessonToDelete {
                Text("¿Estás seguro de que quieres eliminar '\(lesson.title)'? Esta acción no se puede deshacer.")
            }
        }
    }
}

struct LessonRow: View {
    let lesson: Lesson
    let onView: () -> Void
    let onDelete: () -> Void

    private var primaryIcon: String {
        if let firstSource = lesson.sources.first {
            switch firstSource.type {
            case .youtube:
                return "play.rectangle.fill"
            case .text:
                return "doc.text.fill"
            }
        }
        return "doc.fill"
    }

    private var iconColor: Color {
        if let firstSource = lesson.sources.first {
            switch firstSource.type {
            case .youtube:
                return .red
            case .text:
                return .blue
            }
        }
        return .gray
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: primaryIcon)
                    .font(.system(size: 32))
                    .foregroundColor(iconColor)
                    .frame(width: 50, height: 50)

                // Source count badge
                if lesson.sources.count > 1 {
                    Text("\(lesson.sources.count)")
                        .font(.caption2)
                        .bold()
                        .foregroundColor(.white)
                        .padding(4)
                        .background(Color.blue)
                        .clipShape(Circle())
                        .offset(x: 8, y: 8)
                }
            }
            .frame(width: 50)

            // Lesson Info
            VStack(alignment: .leading, spacing: 6) {
                Text(lesson.title)
                    .font(.headline)
                Text(lesson.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                HStack(spacing: 16) {
                    Label("\(lesson.sources.count) fuentes", systemImage: "doc.text")
                    Label("\(lesson.totalChunks) fragmentos", systemImage: "square.split.2x2")
                    Label {
                        Text(lesson.createdAt, style: .date)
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
                Button {
                    onView()
                } label: {
                    Label("Ver", systemImage: "eye")
                        .frame(width: 80, height: 32)
                }
                .buttonStyle(.borderedProminent)
                .help("Ver detalles de la lección")

                Button(action: onDelete) {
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
}

#Preview {
    LessonLibraryView()
        .environmentObject(LessonManager())
}
