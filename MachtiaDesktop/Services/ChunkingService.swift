//
//  ChunkingService.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation

/// Service responsible for intelligently chunking text into segments for RAG processing
class ChunkingService {

    // MARK: - Configuration

    struct ChunkingConfig {
        let minWords: Int
        let maxWords: Int
        let targetWords: Int
        let overlapSentences: Int

        static let `default` = ChunkingConfig(
            minWords: 300,
            maxWords: 500,
            targetWords: 400,
            overlapSentences: 1
        )
    }

    // MARK: - Models

    struct TextChunk: Identifiable {
        let id = UUID()
        let index: Int
        let text: String
        let wordCount: Int
        let hasOverlap: Bool

        var displayTitle: String {
            "Fragmento \(index + 1) (\(wordCount) palabras)"
        }
    }

    // MARK: - Properties

    private let config: ChunkingConfig

    // MARK: - Initialization

    init(config: ChunkingConfig = .default) {
        self.config = config
    }

    // MARK: - Public Methods

    /// Chunks text into segments with intelligent boundary detection
    func chunkText(_ text: String) -> [TextChunk] {
        // Clean and normalize the text
        let normalizedText = normalizeText(text)

        // Split into paragraphs
        let paragraphs = splitIntoParagraphs(normalizedText)

        // Split into sentences for finer control
        let sentences = paragraphs.flatMap { splitIntoSentences($0) }

        // Build chunks from sentences
        let chunks = buildChunks(from: sentences)

        return chunks
    }

    // MARK: - Private Methods

    /// Normalizes text by cleaning up whitespace and formatting
    private func normalizeText(_ text: String) -> String {
        var normalized = text

        // Replace multiple newlines with double newline (paragraph break) FIRST
        // This preserves intentional paragraph breaks
        normalized = normalized.replacingOccurrences(of: "\\n\\s*\\n+", with: "\n\n", options: .regularExpression)

        // Replace single newlines with spaces (for transcripts that are single-line)
        // This turns continuous text blocks into processable paragraphs
        normalized = normalized.replacingOccurrences(of: "(?<!\\n)\\n(?!\\n)", with: " ", options: .regularExpression)

        // Replace multiple spaces with single space
        normalized = normalized.replacingOccurrences(of: " +", with: " ", options: .regularExpression)

        // Trim whitespace
        normalized = normalized.trimmingCharacters(in: .whitespacesAndNewlines)

        return normalized
    }

    /// Splits text into paragraphs
    private func splitIntoParagraphs(_ text: String) -> [String] {
        let paragraphs = text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return paragraphs
    }

    /// Splits a paragraph into sentences
    private func splitIntoSentences(_ paragraph: String) -> [String] {
        // More comprehensive sentence splitting pattern
        // Matches:
        // - Period, exclamation, question mark followed by space and capital letter
        // - Period, exclamation, question mark at end of string
        // - Handles both English (A-Z) and Spanish (ÁÉÍÓÚÑ¿¡) capital letters
        // - Handles lowercase after sentence end (for transcripts)
        let pattern = "(?<=[.!?])\\s+(?=[A-ZÁÉÍÓÚÑa-záéíóúñ¿¡])|(?<=[.!?])$"

        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return [paragraph]
        }

        let range = NSRange(paragraph.startIndex..., in: paragraph)
        let matches = regex.matches(in: paragraph, options: [], range: range)

        var sentences: [String] = []
        var lastIndex = paragraph.startIndex

        for match in matches {
            if let matchRange = Range(match.range, in: paragraph) {
                let sentence = String(paragraph[lastIndex..<matchRange.lowerBound])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !sentence.isEmpty {
                    sentences.append(sentence)
                }
                lastIndex = matchRange.upperBound
            }
        }

        // Add remaining text
        if lastIndex < paragraph.endIndex {
            let sentence = String(paragraph[lastIndex...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty {
                sentences.append(sentence)
            }
        }

        // If no sentences were found, return the whole paragraph as one sentence
        if sentences.isEmpty && !paragraph.isEmpty {
            sentences.append(paragraph)
        }

        return sentences
    }

    /// Builds chunks from sentences with overlap
    private func buildChunks(from sentences: [String]) -> [TextChunk] {
        var chunks: [TextChunk] = []
        var currentChunkSentences: [String] = []
        var currentWordCount = 0
        var previousChunkLastSentences: [String] = []

        for sentence in sentences {
            let sentenceWords = countWords(sentence)

            // Check if adding this sentence would exceed max words
            if currentWordCount + sentenceWords > config.maxWords && !currentChunkSentences.isEmpty {
                // Create chunk from current sentences
                let chunkText = currentChunkSentences.joined(separator: " ")
                let chunk = TextChunk(
                    index: chunks.count,
                    text: chunkText,
                    wordCount: currentWordCount,
                    hasOverlap: !previousChunkLastSentences.isEmpty
                )
                chunks.append(chunk)

                // Save last N sentences for overlap
                let overlapCount = min(config.overlapSentences, currentChunkSentences.count)
                previousChunkLastSentences = Array(currentChunkSentences.suffix(overlapCount))

                // Start new chunk with overlap
                currentChunkSentences = previousChunkLastSentences + [sentence]
                currentWordCount = currentChunkSentences.reduce(0) { $0 + countWords($1) }
            } else {
                // Add sentence to current chunk
                currentChunkSentences.append(sentence)
                currentWordCount += sentenceWords
            }

            // If we've reached target words and have a good stopping point, consider creating chunk
            if currentWordCount >= config.targetWords {
                // Create chunk
                let chunkText = currentChunkSentences.joined(separator: " ")
                let chunk = TextChunk(
                    index: chunks.count,
                    text: chunkText,
                    wordCount: currentWordCount,
                    hasOverlap: !previousChunkLastSentences.isEmpty
                )
                chunks.append(chunk)

                // Save last N sentences for overlap
                let overlapCount = min(config.overlapSentences, currentChunkSentences.count)
                previousChunkLastSentences = Array(currentChunkSentences.suffix(overlapCount))

                // Reset for next chunk
                currentChunkSentences = previousChunkLastSentences
                currentWordCount = currentChunkSentences.reduce(0) { $0 + countWords($1) }
            }
        }

        // Add remaining sentences as final chunk if they meet minimum requirements
        if !currentChunkSentences.isEmpty {
            // Remove overlap sentences if this would be too small
            let withoutOverlap = Array(currentChunkSentences.dropFirst(previousChunkLastSentences.count))
            let withoutOverlapWordCount = withoutOverlap.reduce(0) { $0 + countWords($1) }

            // Only create final chunk if it has meaningful content beyond overlap
            if withoutOverlapWordCount >= config.minWords / 2 || chunks.isEmpty {
                let chunkText = currentChunkSentences.joined(separator: " ")
                let chunk = TextChunk(
                    index: chunks.count,
                    text: chunkText,
                    wordCount: currentWordCount,
                    hasOverlap: !previousChunkLastSentences.isEmpty
                )
                chunks.append(chunk)
            } else {
                // Merge with previous chunk if too small
                if var lastChunk = chunks.popLast() {
                    let mergedText = lastChunk.text + " " + withoutOverlap.joined(separator: " ")
                    let mergedChunk = TextChunk(
                        index: lastChunk.index,
                        text: mergedText,
                        wordCount: countWords(mergedText),
                        hasOverlap: lastChunk.hasOverlap
                    )
                    chunks.append(mergedChunk)
                }
            }
        }

        return chunks
    }

    /// Counts words in a string
    private func countWords(_ text: String) -> Int {
        let words = text.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        return words.count
    }
}
