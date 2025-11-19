//
//  TextCleaningService.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation

/// Service for cleaning and improving transcript text quality using local LLM
class TextCleaningService {

    // MARK: - Configuration

    struct CleaningConfig {
        let modelName: String
        let temperature: Double

        static let `default` = CleaningConfig(
            modelName: "qwen2.5:3b",
            temperature: 0.3 // Low temperature for consistent formatting
        )
    }

    // MARK: - Models

    struct CleaningResult {
        let cleanedText: String
        let originalLength: Int
        let cleanedLength: Int
        let processingTime: TimeInterval
    }

    enum CleaningError: LocalizedError {
        case ollamaNotRunning
        case invalidResponse
        case networkError(Error)
        case decodingError(Error)

        var errorDescription: String? {
            switch self {
            case .ollamaNotRunning:
                return "Ollama no está ejecutándose. Ejecuta 'brew services start ollama' en la terminal."
            case .invalidResponse:
                return "Respuesta inválida del modelo"
            case .networkError(let error):
                return "Error de red: \(error.localizedDescription)"
            case .decodingError(let error):
                return "Error al procesar respuesta: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Properties

    private let config: CleaningConfig
    private let ollamaService: OllamaService

    // MARK: - Initialization

    init(config: CleaningConfig = .default) {
        self.config = config

        let ollamaConfig = OllamaService.OllamaConfig(
            modelName: config.modelName,
            ollamaPath: "/opt/homebrew/bin/ollama",
            temperature: config.temperature
        )
        self.ollamaService = OllamaService(config: ollamaConfig)
    }

    // MARK: - Public Methods

    /// Cleans transcript text using local LLM
    func cleanText(_ text: String) async throws -> CleaningResult {
        print("🧹 [TextCleaningService] Starting text cleaning...")
        print("🧹 [TextCleaningService] Input text length: \(text.count) characters")
        let startTime = Date()

        // Check if Ollama is available
        print("🧹 [TextCleaningService] Checking Ollama availability...")
        let isAvailable = await ollamaService.checkAvailability()
        guard isAvailable else {
            print("❌ [TextCleaningService] Ollama not available")
            throw CleaningError.ollamaNotRunning
        }
        print("✅ [TextCleaningService] Ollama is available")

        // Create the cleaning prompt
        let prompt = createCleaningPrompt(for: text)
        print("🧹 [TextCleaningService] Created prompt, length: \(prompt.count) characters")
        print("🧹 [TextCleaningService] Input text (first 300 chars): \(String(text.prefix(300)))")

        // Generate using Ollama subprocess
        do {
            print("🧹 [TextCleaningService] Calling Ollama service...")
            let cleanedText = try await ollamaService.generate(prompt: prompt, timeout: 120)

            let processingTime = Date().timeIntervalSince(startTime)
            print("✅ [TextCleaningService] Cleaning completed in \(processingTime)s")
            print("✅ [TextCleaningService] Input length: \(text.count) characters")
            print("✅ [TextCleaningService] Output length: \(cleanedText.count) characters")
            print("✅ [TextCleaningService] Ratio: \(String(format: "%.1f%%", Double(cleanedText.count) / Double(text.count) * 100))")
            print("✅ [TextCleaningService] Output (first 300 chars): \(String(cleanedText.prefix(300)))")
            print("✅ [TextCleaningService] Output (last 300 chars): \(String(cleanedText.suffix(300)))")

            return CleaningResult(
                cleanedText: cleanedText,
                originalLength: text.count,
                cleanedLength: cleanedText.count,
                processingTime: processingTime
            )
        } catch let error as OllamaService.OllamaError {
            print("❌ [TextCleaningService] Ollama error: \(error.localizedDescription)")
            throw CleaningError.networkError(error)
        } catch {
            print("❌ [TextCleaningService] Unknown error: \(error.localizedDescription)")
            throw CleaningError.networkError(error)
        }
    }

    // MARK: - Private Methods

    /// Creates a prompt optimized for cleaning YouTube transcripts
    private func createCleaningPrompt(for text: String) -> String {
        return """
        Tu tarea es COPIAR TODO el texto agregando solo puntuación. NO RESUMAS NADA.

        EJEMPLO:
        Entrada: "hola mundo esto es un ejemplo muy largo con muchas palabras y contenido"
        Salida: "Hola mundo. Esto es un ejemplo muy largo con muchas palabras y contenido."
        ❌ INCORRECTO: "Hola mundo, es un ejemplo."

        REGLA ABSOLUTA: El texto de salida debe tener aproximadamente el MISMO número de palabras que el texto de entrada. Si el texto de entrada tiene 1000 palabras, tu salida debe tener ~1000 palabras también.

        TU ÚNICA TAREA:
        - Agregar puntos, comas, signos de interrogación
        - Agregar saltos de línea entre párrafos
        - Corregir mayúsculas al inicio de oraciones
        - Corregir errores ortográficos obvios

        ❌ PROHIBIDO ABSOLUTAMENTE:
        - Resumir
        - Omitir frases
        - Acortar el texto
        - Cambiar palabras por sinónimos
        - Reorganizar el contenido

        TEXTO A PROCESAR (copia TODO, palabra por palabra, solo agrega puntuación):
        \(text)

        TEXTO PROCESADO (MISMO contenido, MISMA longitud, solo con puntuación):
        """
    }
}
