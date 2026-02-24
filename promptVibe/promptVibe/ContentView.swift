//
//  ContentView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = MainViewModel()

    var body: some View {
        MainWindowView(viewModel: viewModel)
            .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
