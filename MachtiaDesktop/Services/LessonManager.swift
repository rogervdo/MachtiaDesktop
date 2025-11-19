//
//  LessonManager.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation
import Combine

/// Manages lessons and their content sources in memory
/// Later this will be replaced with SQLite persistence
@MainActor
class LessonManager: ObservableObject {

    // MARK: - Published Properties

    @Published var lessons: [Lesson] = []

    // MARK: - Services

    private let chunkingService = ChunkingService()
    private let cleaningService = TextCleaningService()
    private let youtubeService = YouTubeService()

    // MARK: - Initialization

    init() {
        // For now, we'll keep lessons in memory
        // When SQLite is ready, we'll load from database here
    }

    // MARK: - Lesson Operations

    /// Creates a new lesson
    func createLesson(title: String, description: String) -> Lesson {
        let lesson = Lesson(title: title, description: description)
        lessons.append(lesson)
        print("📚 [LessonManager] Created lesson: \(title)")
        return lesson
    }

    /// Updates an existing lesson
    func updateLesson(_ lesson: Lesson) {
        if let index = lessons.firstIndex(where: { $0.id == lesson.id }) {
            lessons[index] = lesson
            print("📚 [LessonManager] Updated lesson: \(lesson.title)")
        }
    }

    /// Deletes a lesson
    func deleteLesson(_ lesson: Lesson) {
        lessons.removeAll { $0.id == lesson.id }
        print("📚 [LessonManager] Deleted lesson: \(lesson.title)")
    }

    /// Gets a lesson by ID
    func getLesson(id: UUID) -> Lesson? {
        lessons.first { $0.id == id }
    }

    // MARK: - Source Operations

    /// Adds a content source to a lesson with processing
    func addSource(
        to lesson: Lesson,
        type: SourceType,
        title: String,
        content: String,
        cleanWithLLM: Bool = true
    ) async throws -> ContentSource {
        print("📝 [LessonManager] Adding source to lesson: \(lesson.title)")
        print("📝 [LessonManager] Source type: \(type.displayName)")

        // Step 1: Extract content based on type
        var rawContent = content
        var finalTitle = title
        var metadata: SourceMetadata

        switch type {
        case .youtube(let url):
            print("🎥 [LessonManager] Extracting YouTube transcript...")
            let result = try await youtubeService.extractTranscript(from: url)
            rawContent = result.transcript
            finalTitle = title.isEmpty ? result.videoTitle : title
            metadata = SourceMetadata(
                url: url,
                duration: result.duration,
                wordCount: rawContent.split(separator: " ").count
            )
            print("✅ [LessonManager] YouTube transcript extracted: \(rawContent.count) characters")

        case .text:
            metadata = SourceMetadata(
                wordCount: rawContent.split(separator: " ").count
            )
        }

        print("📝 [LessonManager] Content length: \(rawContent.count) characters")

        // Step 2: Clean text if requested
        var cleanedContent = rawContent
        if cleanWithLLM {
            print("🧹 [LessonManager] Cleaning text with LLM...")
            let result = try await cleaningService.cleanText(rawContent)
            cleanedContent = result.cleanedText
            print("✅ [LessonManager] Text cleaned in \(result.processingTime)s")
        }

        // Step 3: Chunk the text
        print("✂️ [LessonManager] Chunking text...")
        let chunkingResults = chunkingService.chunkText(cleanedContent)
        print("✅ [LessonManager] Created \(chunkingResults.count) chunks")

        // Step 4: Create source
        let source = ContentSource(
            lessonId: lesson.id,
            type: type,
            title: finalTitle,
            originalContent: rawContent,
            cleanedContent: cleanedContent,
            metadata: metadata,
            chunks: []
        )

        // Convert ChunkingService.TextChunk to TextChunk model
        let textChunks = chunkingResults.enumerated().map { index, chunk in
            TextChunk(
                sourceId: source.id,
                lessonId: lesson.id,
                text: chunk.text,
                position: index,
                wordCount: chunk.wordCount,
                metadata: ChunkMetadata(
                    hasOverlap: chunk.hasOverlap,
                    overlapText: nil  // ChunkingService doesn't provide overlap text yet
                )
            )
        }

        var updatedSource = source
        updatedSource.chunks = textChunks

        // Step 5: Add source to lesson
        var updatedLesson = lesson
        updatedLesson.sources.append(updatedSource)
        updateLesson(updatedLesson)

        print("✅ [LessonManager] Source added successfully")
        return updatedSource
    }

    /// Deletes a source from a lesson
    func deleteSource(_ source: ContentSource, from lesson: Lesson) {
        var updatedLesson = lesson
        updatedLesson.sources.removeAll { $0.id == source.id }
        updateLesson(updatedLesson)
        print("📝 [LessonManager] Deleted source: \(source.displayTitle)")
    }

    /// Updates a source
    func updateSource(_ source: ContentSource, in lesson: Lesson) {
        var updatedLesson = lesson
        if let index = updatedLesson.sources.firstIndex(where: { $0.id == source.id }) {
            updatedLesson.sources[index] = source
            updateLesson(updatedLesson)
            print("📝 [LessonManager] Updated source: \(source.displayTitle)")
        }
    }

    // MARK: - Search & Filter

    /// Searches lessons by title or description
    func searchLessons(query: String) -> [Lesson] {
        guard !query.isEmpty else { return lessons }

        return lessons.filter { lesson in
            lesson.title.localizedCaseInsensitiveContains(query) ||
            lesson.description.localizedCaseInsensitiveContains(query)
        }
    }

    // MARK: - Statistics

    /// Gets total statistics across all lessons
    func getStatistics() -> (lessons: Int, sources: Int, chunks: Int) {
        let totalSources = lessons.reduce(0) { $0 + $1.sources.count }
        let totalChunks = lessons.reduce(0) { $0 + $1.totalChunks }
        return (lessons.count, totalSources, totalChunks)
    }
}
