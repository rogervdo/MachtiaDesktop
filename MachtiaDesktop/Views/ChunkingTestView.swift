//
//  ChunkingTestView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

/// Test view to visualize and test the chunking functionality
struct ChunkingTestView: View {
    @State private var inputText: String = sampleSpanishText
    @State private var chunks: [ChunkingService.TextChunk] = []
    @State private var selectedChunkId: UUID?
    @State private var showOverlapHighlight: Bool = true
    @State private var isCleaning: Bool = false
    @State private var isProcessing: Bool = false
    @State private var cleaningError: String?
    @State private var cleaningTime: TimeInterval?

    private let chunkingService = ChunkingService()
    private let cleaningService = TextCleaningService()

    var body: some View {
        HSplitView {
            // Input Side
            VStack(alignment: .leading, spacing: 12) {
                Text("Texto de Entrada")
                    .font(.headline)

                TextEditor(text: $inputText)
                    .font(.body)
                    .border(Color.gray.opacity(0.3), width: 1)

                // Cleaning Status
                if let error = cleaningError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(6)
                }

                if let time = cleaningTime {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Texto limpiado en \(String(format: "%.1f", time))s")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(6)
                }

                HStack(spacing: 12) {
                    Button("Limpiar con LLM") {
                        cleanText()
                    }
                    .buttonStyle(.bordered)
                    .disabled(inputText.isEmpty || isCleaning || isProcessing)

                    Button("Procesar Texto") {
                        processText()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(inputText.isEmpty || isCleaning || isProcessing)

                    Button("Limpiar Todo") {
                        inputText = ""
                        chunks = []
                        selectedChunkId = nil
                        cleaningError = nil
                        cleaningTime = nil
                    }
                    .buttonStyle(.bordered)
                    .disabled(isCleaning || isProcessing)

                    Button("Texto de Ejemplo") {
                        inputText = sampleSpanishText
                        cleaningError = nil
                        cleaningTime = nil
                    }
                    .buttonStyle(.bordered)
                    .disabled(isCleaning || isProcessing)

                    Spacer()

                    if isCleaning {
                        ProgressView()
                            .scaleEffect(0.7)
                        Text("Limpiando...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Toggle("Resaltar superposición", isOn: $showOverlapHighlight)
                        .toggleStyle(.switch)
                        .disabled(isCleaning || isProcessing)
                }
            }
            .padding()
            .frame(minWidth: 400)

            // Results Side
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Fragmentos Generados")
                        .font(.headline)

                    Spacer()

                    if !chunks.isEmpty {
                        Text("\(chunks.count) fragmentos")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                if chunks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Presiona 'Procesar Texto' para ver los fragmentos")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(chunks) { chunk in
                                ChunkCard(
                                    chunk: chunk,
                                    isSelected: selectedChunkId == chunk.id,
                                    showOverlapHighlight: showOverlapHighlight
                                ) {
                                    selectedChunkId = chunk.id
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }
            .padding()
            .frame(minWidth: 500)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func cleanText() {
        Task {
            isCleaning = true
            cleaningError = nil
            cleaningTime = nil

            do {
                let result = try await cleaningService.cleanText(inputText)

                // Update UI on main thread
                await MainActor.run {
                    inputText = result.cleanedText
                    cleaningTime = result.processingTime
                    isCleaning = false

                    // Automatically process the cleaned text into chunks
                    processText()
                }
            } catch {
                await MainActor.run {
                    cleaningError = error.localizedDescription
                    isCleaning = false
                }
            }
        }
    }

    private func processText() {
        isProcessing = true

        // Run chunking on background thread
        Task {
            let processedChunks = chunkingService.chunkText(inputText)

            await MainActor.run {
                chunks = processedChunks
                selectedChunkId = chunks.first?.id
                isProcessing = false
            }
        }
    }
}

struct ChunkCard: View {
    let chunk: ChunkingService.TextChunk
    let isSelected: Bool
    let showOverlapHighlight: Bool
    let onSelect: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text(chunk.displayTitle)
                    .font(.headline)

                if chunk.hasOverlap {
                    Image(systemName: "link")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .help("Contiene superposición con el fragmento anterior")
                }

                Spacer()

                Text("\(chunk.wordCount) palabras")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(wordCountColor.opacity(0.2))
                    .foregroundColor(wordCountColor)
                    .cornerRadius(4)
            }

            Divider()

            // Chunk Text
            Text(chunk.text)
                .font(.body)
                .lineSpacing(4)
                .textSelection(.enabled)

            // Stats
            HStack(spacing: 16) {
                Label("\(chunk.text.count) caracteres", systemImage: "textformat.size")
                Label("\(sentenceCount) oraciones", systemImage: "text.quote")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(16)
        .background(isSelected ? Color.blue.opacity(0.1) : Color.gray.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.blue : Color.gray.opacity(0.2), lineWidth: isSelected ? 2 : 1)
        )
        .onTapGesture {
            onSelect()
        }
    }

    private var wordCountColor: Color {
        if chunk.wordCount < 300 {
            return .orange
        } else if chunk.wordCount > 500 {
            return .red
        } else {
            return .green
        }
    }

    private var sentenceCount: Int {
        let sentences = chunk.text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return sentences.count
    }
}

// MARK: - Sample Text

private let sampleSpanishText = """
El cultivo del café es una de las actividades agrícolas más importantes en América Latina. Para los pequeños agricultores, comprender las técnicas adecuadas de cultivo puede marcar la diferencia entre una cosecha exitosa y una pérdida económica significativa.

La preparación del suelo es el primer paso fundamental en el cultivo del café. El suelo debe tener un pH entre 5.5 y 6.5 para un crecimiento óptimo de las plantas. Es importante realizar análisis de suelo regularmente para determinar si se necesitan enmiendas. La materia orgánica es esencial para mantener la estructura del suelo y proporcionar nutrientes a las plantas.

La selección de la variedad correcta de café es crucial. Las variedades arábica y robusta son las más comunes, cada una con sus propias características. El café arábica generalmente produce granos de mayor calidad con sabores más complejos, pero es más susceptible a enfermedades. Por otro lado, el café robusta es más resistente a plagas y enfermedades, pero tiene un sabor más fuerte y amargo.

El espaciamiento entre plantas es otro factor importante a considerar. En general, se recomienda un espaciamiento de 2 a 3 metros entre hileras y de 1.5 a 2 metros entre plantas dentro de las hileras. Este espaciamiento permite un buen desarrollo de las raíces y facilita las labores de mantenimiento y cosecha. Sin embargo, el espaciamiento exacto puede variar dependiendo de la variedad, el clima y las prácticas de manejo específicas.

El riego adecuado es esencial para el desarrollo saludable de los cafetos. Aunque las plantas de café pueden tolerar períodos de sequía, el estrés hídrico puede reducir significativamente el rendimiento. Durante la época de floración y desarrollo de frutos, es especialmente importante mantener niveles adecuados de humedad en el suelo. Un sistema de riego por goteo puede ser muy eficiente en áreas donde el agua es escasa.

La poda regular ayuda a mantener las plantas productivas y saludables. Se deben eliminar las ramas muertas, enfermas o que se cruzan entre sí. La poda también ayuda a controlar la altura de las plantas, facilitando la cosecha. Existen diferentes sistemas de poda, como la poda selectiva y la poda de renovación, cada uno apropiado para diferentes situaciones.

El control de plagas y enfermedades es un desafío constante en el cultivo del café. La broca del café es una de las plagas más destructivas, capaz de reducir significativamente la calidad y cantidad de la cosecha. El manejo integrado de plagas, que combina métodos culturales, biológicos y químicos, es la estrategia más efectiva. Es importante monitorear regularmente las plantaciones para detectar problemas tempranamente.

La fertilización debe basarse en los resultados de los análisis de suelo y las necesidades específicas de las plantas. El café requiere principalmente nitrógeno, fósforo y potasio, pero también necesita micronutrientes como zinc, boro y magnesio. La aplicación de fertilizantes debe hacerse en el momento adecuado y en las cantidades correctas para evitar el desperdicio y la contaminación ambiental.

La sombra es importante en muchos sistemas de cultivo de café. Los árboles de sombra pueden ayudar a regular la temperatura, reducir el estrés hídrico y proporcionar hábitat para polinizadores y otros organismos beneficiosos. Sin embargo, demasiada sombra puede reducir la producción. El balance correcto depende del clima local y de la variedad de café cultivada.

La cosecha es el momento culminante del ciclo de cultivo. El café debe cosecharse en el punto óptimo de madurez para obtener la mejor calidad. Los granos maduros suelen ser de color rojo brillante o amarillo, dependiendo de la variedad. La cosecha selectiva, donde solo se recogen los frutos maduros, produce café de mayor calidad pero requiere más mano de obra.

El procesamiento posterior a la cosecha es igualmente importante. El método de procesamiento, ya sea húmedo o seco, afecta significativamente el sabor final del café. El secado debe hacerse cuidadosamente para evitar el desarrollo de moho y mantener la calidad del grano.
"""

#Preview {
    ChunkingTestView()
        .frame(width: 1200, height: 700)
}
