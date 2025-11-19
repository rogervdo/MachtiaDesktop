//
//  LessonModels.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation

// MARK: - Lesson

/// Top-level container for educational content
struct Lesson: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var description: String
    let language: String
    let createdAt: Date
    var sources: [ContentSource]

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        language: String = "es",
        createdAt: Date = Date(),
        sources: [ContentSource] = []
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.language = language
        self.createdAt = createdAt
        self.sources = sources
    }

    /// Total number of chunks across all sources
    var totalChunks: Int {
        sources.reduce(0) { $0 + $1.chunks.count }
    }

    /// Total word count across all sources
    var totalWords: Int {
        sources.reduce(0) { $0 + $1.wordCount }
    }
}

// MARK: - ContentSource

/// A single source of content (YouTube video or text input)
struct ContentSource: Identifiable, Codable, Hashable {
    let id: UUID
    let lessonId: UUID
    let type: SourceType
    var title: String
    let originalContent: String
    var cleanedContent: String?
    let metadata: SourceMetadata
    var chunks: [TextChunk]

    init(
        id: UUID = UUID(),
        lessonId: UUID,
        type: SourceType,
        title: String,
        originalContent: String,
        cleanedContent: String? = nil,
        metadata: SourceMetadata,
        chunks: [TextChunk] = []
    ) {
        self.id = id
        self.lessonId = lessonId
        self.type = type
        self.title = title
        self.originalContent = originalContent
        self.cleanedContent = cleanedContent
        self.metadata = metadata
        self.chunks = chunks
    }

    var wordCount: Int {
        metadata.wordCount
    }

    var displayTitle: String {
        if title.isEmpty {
            switch type {
            case .youtube:
                return "Video de YouTube"
            case .text:
                return "Texto Manual"
            }
        }
        return title
    }
}

// MARK: - SourceType

enum SourceType: Codable, Equatable, Hashable {
    case youtube(url: String)
    case text

    var displayName: String {
        switch self {
        case .youtube:
            return "YouTube"
        case .text:
            return "Texto"
        }
    }
}

// MARK: - SourceMetadata

struct SourceMetadata: Codable, Hashable {
    let url: String?
    let duration: TimeInterval?
    let wordCount: Int
    let processedAt: Date

    init(
        url: String? = nil,
        duration: TimeInterval? = nil,
        wordCount: Int,
        processedAt: Date = Date()
    ) {
        self.url = url
        self.duration = duration
        self.wordCount = wordCount
        self.processedAt = processedAt
    }
}

// MARK: - TextChunk

/// Individual text chunk with optional translation and embedding
struct TextChunk: Identifiable, Codable, Hashable {
    let id: UUID
    let sourceId: UUID
    let lessonId: UUID
    let text: String
    var translation: String?
    var embedding: [Float]?
    let position: Int
    let wordCount: Int
    let metadata: ChunkMetadata

    init(
        id: UUID = UUID(),
        sourceId: UUID,
        lessonId: UUID,
        text: String,
        translation: String? = nil,
        embedding: [Float]? = nil,
        position: Int,
        wordCount: Int,
        metadata: ChunkMetadata
    ) {
        self.id = id
        self.sourceId = sourceId
        self.lessonId = lessonId
        self.text = text
        self.translation = translation
        self.embedding = embedding
        self.position = position
        self.wordCount = wordCount
        self.metadata = metadata
    }

    var displayTitle: String {
        "Fragmento \(position + 1)"
    }

    var hasOverlap: Bool {
        metadata.hasOverlap
    }
}

// MARK: - ChunkMetadata

struct ChunkMetadata: Codable, Hashable {
    let hasOverlap: Bool
    let overlapText: String?
    let startTime: TimeInterval?
    let endTime: TimeInterval?

    init(
        hasOverlap: Bool = false,
        overlapText: String? = nil,
        startTime: TimeInterval? = nil,
        endTime: TimeInterval? = nil
    ) {
        self.hasOverlap = hasOverlap
        self.overlapText = overlapText
        self.startTime = startTime
        self.endTime = endTime
    }
}
