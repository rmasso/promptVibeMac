//
//  ContentView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: MainViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        MainWindowView(viewModel: viewModel)
            .preferredColorScheme(.dark)
            .onAppear {
                Task { @MainActor in
                    MenuBarCoordinator.shared.configure(viewModel: viewModel) {
                        openWindow(id: "main")
                    }
                }
            }
    }
}

#Preview {
    ContentView(viewModel: MainViewModel())
}
