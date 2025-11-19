//
//  ContentView.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Tab = .create

    enum Tab: String, CaseIterable {
        case create = "Crear"
        case library = "Biblioteca"
        case export = "Exportar"
        case chunkingTest = "Test Fragmentación"

        var icon: String {
            switch self {
            case .create: return "plus.circle.fill"
            case .library: return "books.vertical.fill"
            case .export: return "square.and.arrow.up.fill"
            case .chunkingTest: return "scissors"
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(Tab.allCases, id: \.self, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 250)
            .listStyle(.sidebar)
        } detail: {
            // Main Content
            Group {
                switch selectedTab {
                case .create:
                    CreateLessonView()
                case .library:
                    LessonLibraryView()
                case .export:
                    ExportView()
                case .chunkingTest:
                    ChunkingTestView()
                }
            }
            .navigationTitle(selectedTab.rawValue)
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

#Preview {
    ContentView()
}
