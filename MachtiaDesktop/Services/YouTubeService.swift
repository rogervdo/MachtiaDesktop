//
//  YouTubeService.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation

/// Service for extracting transcripts from YouTube videos
class YouTubeService {

    // MARK: - Configuration

    struct YouTubeConfig {
        let ytDlpPath: String
        let preferredLanguages: [String]

        static let `default` = YouTubeConfig(
            ytDlpPath: "/opt/homebrew/bin/yt-dlp",
            preferredLanguages: ["es", "es-ES", "es-MX", "es-419"]
        )
    }

    // MARK: - Models

    enum YouTubeError: LocalizedError {
        case ytDlpNotFound
        case invalidURL
        case noTranscriptAvailable
        case extractionFailed(String)
        case networkError

        var errorDescription: String? {
            switch self {
            case .ytDlpNotFound:
                return "yt-dlp no está instalado. Instálalo con: brew install yt-dlp"
            case .invalidURL:
                return "URL de YouTube inválida"
            case .noTranscriptAvailable:
                return "No hay transcripción disponible para este video. Intenta con otro video o usa texto directo."
            case .extractionFailed(let message):
                return "Error al extraer transcripción: \(message)"
            case .networkError:
                return "Error de red al conectar con YouTube"
            }
        }
    }

    struct TranscriptResult {
        let transcript: String
        let videoTitle: String
        let duration: TimeInterval?
        let language: String
    }

    // MARK: - Properties

    private let config: YouTubeConfig

    // MARK: - Initialization

    init(config: YouTubeConfig = .default) {
        self.config = config
    }

    // MARK: - Helper Methods

    /// Resolves symlinks to get the actual executable path
    private func resolveSymlink(_ path: String) -> String {
        let url = URL(fileURLWithPath: path)
        if let resolvedURL = try? url.resolvingSymlinksInPath() {
            return resolvedURL.path
        }
        return path
    }

    /// Validates YouTube URL format
    private func isValidYouTubeURL(_ urlString: String) -> Bool {
        // Matches youtube.com/watch?v=, youtu.be/, youtube.com/shorts/, etc.
        let patterns = [
            "^(https?://)?(www\\.)?(youtube\\.com/watch\\?v=|youtu\\.be/|youtube\\.com/shorts/)[a-zA-Z0-9_-]{11}",
            "^(https?://)?(www\\.)?youtube\\.com/watch\\?.*v=[a-zA-Z0-9_-]{11}"
        ]

        return patterns.contains { pattern in
            urlString.range(of: pattern, options: .regularExpression) != nil
        }
    }

    // MARK: - Public Methods

    /// Extracts transcript from a YouTube video
    func extractTranscript(from urlString: String) async throws -> TranscriptResult {
        print("🎥 [YouTubeService] Starting transcript extraction...")
        print("🎥 [YouTubeService] URL: \(urlString)")

        // Validate URL
        guard isValidYouTubeURL(urlString) else {
            print("❌ [YouTubeService] Invalid YouTube URL")
            throw YouTubeError.invalidURL
        }

        // Resolve yt-dlp path
        let resolvedPath = resolveSymlink(config.ytDlpPath)
        print("🎥 [YouTubeService] yt-dlp path: \(resolvedPath)")

        // Check if yt-dlp exists
        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            print("❌ [YouTubeService] yt-dlp not found at: \(resolvedPath)")
            throw YouTubeError.ytDlpNotFound
        }

        // First, get video info
        let videoInfo = try await getVideoInfo(url: urlString, ytDlpPath: resolvedPath)

        // Then, extract transcript
        let transcript = try await getTranscript(url: urlString, ytDlpPath: resolvedPath)

        print("✅ [YouTubeService] Transcript extracted successfully")
        print("✅ [YouTubeService] Video: \(videoInfo.title)")
        print("✅ [YouTubeService] Transcript length: \(transcript.count) characters")

        return TranscriptResult(
            transcript: transcript,
            videoTitle: videoInfo.title,
            duration: videoInfo.duration,
            language: "es"
        )
    }

    // MARK: - Private Methods

    private struct VideoInfo {
        let title: String
        let duration: TimeInterval?
    }

    /// Gets video metadata
    private func getVideoInfo(url: String, ytDlpPath: String) async throws -> VideoInfo {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = [
                "-c",
                "\(ytDlpPath) --skip-download --print title --print duration '\(url)'"
            ]

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            var outputData = Data()
            var errorData = Data()

            outputPipe.fileHandleForReading.readabilityHandler = { handle in
                outputData.append(handle.availableData)
            }

            errorPipe.fileHandleForReading.readabilityHandler = { handle in
                errorData.append(handle.availableData)
            }

            process.terminationHandler = { process in
                outputPipe.fileHandleForReading.readabilityHandler = nil
                errorPipe.fileHandleForReading.readabilityHandler = nil

                guard process.terminationStatus == 0 else {
                    let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    print("❌ [YouTubeService] Failed to get video info: \(errorMessage)")
                    continuation.resume(throwing: YouTubeError.extractionFailed(errorMessage))
                    return
                }

                guard let output = String(data: outputData, encoding: .utf8) else {
                    continuation.resume(throwing: YouTubeError.extractionFailed("Invalid output"))
                    return
                }

                let lines = output.trimmingCharacters(in: .whitespacesAndNewlines)
                    .components(separatedBy: .newlines)

                let title = lines.first ?? "Unknown"
                let duration = lines.count > 1 ? TimeInterval(lines[1]) : nil

                continuation.resume(returning: VideoInfo(title: title, duration: duration))
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: YouTubeError.extractionFailed(error.localizedDescription))
            }
        }
    }

    /// Extracts transcript text
    private func getTranscript(url: String, ytDlpPath: String) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")

            // Use first language preference (typically "es")
            let lang = config.preferredLanguages.first ?? "es"

            // Generate unique temp file path to avoid conflicts
            let tempFile = "/tmp/yt_transcript_\(UUID().uuidString)"

            // Command using android player client (works better with auto-generated captions)
            // Redirect yt-dlp output to stderr so only transcript goes to stdout
            let command = """
            \(ytDlpPath) --extractor-args "youtube:player_client=android" \
            --write-auto-sub --sub-lang \(lang) --sub-format srt \
            --skip-download --output "\(tempFile)" '\(url)' >&2 && \
            grep -v '^[0-9]*$' "\(tempFile).\(lang).srt" | \
            grep -v '^[0-9][0-9]:[0-9][0-9]:[0-9][0-9]' | \
            grep -v '^$' | \
            sed 's/<[^>]*>//g' && \
            rm -f "\(tempFile).\(lang).srt"
            """

            process.arguments = ["-c", command]

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            var outputData = Data()
            var errorData = Data()

            outputPipe.fileHandleForReading.readabilityHandler = { handle in
                outputData.append(handle.availableData)
            }

            errorPipe.fileHandleForReading.readabilityHandler = { handle in
                errorData.append(handle.availableData)
            }

            process.terminationHandler = { process in
                outputPipe.fileHandleForReading.readabilityHandler = nil
                errorPipe.fileHandleForReading.readabilityHandler = nil

                guard process.terminationStatus == 0 else {
                    let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    print("❌ [YouTubeService] Failed to extract transcript: \(errorMessage)")

                    // Check if it's a "no subtitles" error
                    if errorMessage.contains("no subtitles") || errorMessage.contains("No subtitles found") {
                        continuation.resume(throwing: YouTubeError.noTranscriptAvailable)
                    } else {
                        continuation.resume(throwing: YouTubeError.extractionFailed(errorMessage))
                    }
                    return
                }

                guard let output = String(data: outputData, encoding: .utf8) else {
                    continuation.resume(throwing: YouTubeError.extractionFailed("Invalid output"))
                    return
                }

                let transcript = output.trimmingCharacters(in: .whitespacesAndNewlines)

                // Check if we got actual transcript content
                guard !transcript.isEmpty, transcript.count > 50 else {
                    print("❌ [YouTubeService] Transcript too short or empty")
                    continuation.resume(throwing: YouTubeError.noTranscriptAvailable)
                    return
                }

                // Log first 500 characters of raw transcript
                print("📄 [YouTubeService] RAW TRANSCRIPT (first 500 chars):")
                print(String(transcript.prefix(500)))
                print("📄 [YouTubeService] ...")
                print("📄 [YouTubeService] RAW TRANSCRIPT (last 500 chars):")
                print(String(transcript.suffix(500)))

                continuation.resume(returning: transcript)
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: YouTubeError.extractionFailed(error.localizedDescription))
            }
        }
    }

    /// Checks if yt-dlp is installed
    func checkAvailability() -> Bool {
        let resolvedPath = resolveSymlink(config.ytDlpPath)
        return FileManager.default.fileExists(atPath: resolvedPath)
    }
}
