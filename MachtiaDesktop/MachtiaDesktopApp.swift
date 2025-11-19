//
//  MachtiaDesktopApp.swift
//  MachtiaDesktop
//
//  Created by Rogelio Villarreal on 11/19/25.
//

import SwiftUI

@main
struct MachtiaDesktopApp: App {
    @StateObject private var lessonManager = LessonManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(lessonManager)
        }
    }
}
