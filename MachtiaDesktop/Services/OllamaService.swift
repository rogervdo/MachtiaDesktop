//
//  OllamaService.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import Foundation

/// Service for running Ollama models directly via subprocess
class OllamaService {

    // MARK: - Configuration

    struct OllamaConfig {
        let modelName: String
        let ollamaPath: String
        let temperature: Double

        static let `default` = OllamaConfig(
            modelName: "qwen2.5:3b",
            ollamaPath: "/opt/homebrew/bin/ollama",
            temperature: 0.3
        )
    }

    // MARK: - Models

    enum OllamaError: LocalizedError {
        case ollamaNotFound
        case ollamaServiceNotRunning
        case executionFailed(String)
        case timeout
        case invalidResponse

        var errorDescription: String? {
            switch self {
            case .ollamaNotFound:
                return "Ollama no está instalado. Instálalo con: brew install ollama"
            case .ollamaServiceNotRunning:
                return "El servicio de Ollama no está ejecutándose. Ejecuta en terminal: brew services start ollama"
            case .executionFailed(let message):
                return "Error ejecutando Ollama: \(message)"
            case .timeout:
                return "Tiempo de espera agotado. El texto puede ser muy largo."
            case .invalidResponse:
                return "Respuesta inválida de Ollama"
            }
        }
    }

    // MARK: - Properties

    private let config: OllamaConfig

    // MARK: - Initialization

    init(config: OllamaConfig = .default) {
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

    // MARK: - Public Methods

    /// Generates text using Ollama via subprocess
    func generate(prompt: String, timeout: TimeInterval = 120) async throws -> String {
        print("🔍 [OllamaService] Starting generation...")
        print("🔍 [OllamaService] Model: \(config.modelName)")
        print("🔍 [OllamaService] Ollama path: \(config.ollamaPath)")
        print("🔍 [OllamaService] Prompt length: \(prompt.count) characters")

        // Resolve symlink
        let resolvedPath = resolveSymlink(config.ollamaPath)
        print("🔍 [OllamaService] Resolved path: \(resolvedPath)")

        // Check if ollama exists
        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            print("❌ [OllamaService] Ollama not found at resolved path: \(resolvedPath)")
            throw OllamaError.ollamaNotFound
        }
        print("✅ [OllamaService] Ollama binary found")

        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            // Use /bin/sh to execute the command to avoid sandbox issues
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", "\(resolvedPath) run \(config.modelName)"]

            print("🔍 [OllamaService] Command: /bin/sh -c '\(resolvedPath) run \(config.modelName)'")

            let inputPipe = Pipe()
            let outputPipe = Pipe()
            let errorPipe = Pipe()

            process.standardInput = inputPipe
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            var outputData = Data()
            var errorData = Data()

            // Read output asynchronously
            outputPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty {
                    print("📝 [OllamaService] Received \(data.count) bytes of output")
                    outputData.append(data)
                }
            }

            // Read errors asynchronously
            errorPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty {
                    print("⚠️ [OllamaService] Received \(data.count) bytes of error output")
                    if let errorText = String(data: data, encoding: .utf8) {
                        print("⚠️ [OllamaService] Error: \(errorText)")
                    }
                    errorData.append(data)
                }
            }

            // Set up timeout
            var timedOut = false
            let timer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { _ in
                if process.isRunning {
                    timedOut = true
                    process.terminate()
                }
            }

            process.terminationHandler = { process in
                timer.invalidate()
                print("🔍 [OllamaService] Process terminated with status: \(process.terminationStatus)")

                // Stop reading
                outputPipe.fileHandleForReading.readabilityHandler = nil
                errorPipe.fileHandleForReading.readabilityHandler = nil

                if timedOut {
                    print("⏱️ [OllamaService] Process timed out")
                    continuation.resume(throwing: OllamaError.timeout)
                    return
                }

                if process.terminationStatus != 0 {
                    let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    print("❌ [OllamaService] Process failed. Error message: \(errorMessage)")

                    // Check if error is due to Ollama service not running
                    if errorMessage.contains("could not connect") ||
                       errorMessage.contains("connection refused") ||
                       errorMessage.contains("server not responding") {
                        print("❌ [OllamaService] Ollama service not running")
                        continuation.resume(throwing: OllamaError.ollamaServiceNotRunning)
                        return
                    }

                    continuation.resume(throwing: OllamaError.executionFailed(errorMessage))
                    return
                }

                print("✅ [OllamaService] Process completed successfully")
                print("📊 [OllamaService] Output size: \(outputData.count) bytes")

                guard let output = String(data: outputData, encoding: .utf8) else {
                    print("❌ [OllamaService] Failed to decode output as UTF-8")
                    continuation.resume(throwing: OllamaError.invalidResponse)
                    return
                }

                print("✅ [OllamaService] Decoded output: \(output.prefix(100))...")
                continuation.resume(returning: output.trimmingCharacters(in: .whitespacesAndNewlines))
            }

            do {
                print("🚀 [OllamaService] Starting process...")
                try process.run()
                print("✅ [OllamaService] Process started with PID: \(process.processIdentifier)")

                // Write prompt to stdin
                if let promptData = prompt.data(using: .utf8) {
                    print("📤 [OllamaService] Writing prompt to stdin (\(promptData.count) bytes)...")
                    inputPipe.fileHandleForWriting.write(promptData)
                    print("✅ [OllamaService] Prompt written")
                }
                try inputPipe.fileHandleForWriting.close()
                print("✅ [OllamaService] Stdin closed, waiting for response...")

            } catch {
                timer.invalidate()
                print("❌ [OllamaService] Failed to start process: \(error.localizedDescription)")
                continuation.resume(throwing: OllamaError.executionFailed(error.localizedDescription))
            }
        }
    }

    /// Checks if Ollama is installed and the model is available
    func checkAvailability() async -> Bool {
        print("🔍 [OllamaService] Checking availability...")
        print("🔍 [OllamaService] Ollama path: \(config.ollamaPath)")

        // Resolve symlink
        let resolvedPath = resolveSymlink(config.ollamaPath)
        print("🔍 [OllamaService] Resolved path: \(resolvedPath)")

        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            print("❌ [OllamaService] Ollama binary not found at resolved path")
            return false
        }
        print("✅ [OllamaService] Ollama binary exists")

        do {
            let process = Process()
            // Use /bin/sh to execute the command to avoid sandbox issues
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", "\(resolvedPath) list"]

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            print("🔍 [OllamaService] Running: /bin/sh -c '\(resolvedPath) list'")
            try process.run()
            process.waitUntilExit()

            print("🔍 [OllamaService] Process exited with status: \(process.terminationStatus)")

            guard process.terminationStatus == 0 else {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                if let errorMessage = String(data: errorData, encoding: .utf8) {
                    print("❌ [OllamaService] Error output: \(errorMessage)")
                }
                return false
            }

            let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else {
                print("❌ [OllamaService] Could not decode output")
                return false
            }

            print("📝 [OllamaService] Available models:\n\(output)")
            print("🔍 [OllamaService] Looking for model: \(config.modelName)")

            // Check if our model is in the list
            let isAvailable = output.contains(config.modelName)
            print(isAvailable ? "✅ [OllamaService] Model found!" : "❌ [OllamaService] Model not found")
            return isAvailable

        } catch {
            print("❌ [OllamaService] Exception: \(error.localizedDescription)")
            return false
        }
    }

    /// Lists all available models
    func listModels() async throws -> [String] {
        guard FileManager.default.fileExists(atPath: config.ollamaPath) else {
            throw OllamaError.ollamaNotFound
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: config.ollamaPath)
        process.arguments = ["list"]

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = Pipe()

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw OllamaError.executionFailed("Failed to list models")
        }

        let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else {
            return []
        }

        // Parse model names from output
        let lines = output.components(separatedBy: .newlines)
        var models: [String] = []

        for line in lines.dropFirst() { // Skip header
            let components = line.components(separatedBy: .whitespaces)
            if let modelName = components.first, !modelName.isEmpty {
                models.append(modelName)
            }
        }

        return models
    }
}
