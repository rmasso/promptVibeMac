//
//  promptVibeApp.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

@main
struct promptVibeApp: App {
    @State private var mainVM = MainViewModel()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView(viewModel: mainVM)
                .frame(minWidth: 700, minHeight: 500)
        }
        .defaultSize(width: 900, height: 600)
    }
}
