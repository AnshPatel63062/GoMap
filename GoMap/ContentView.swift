//
//  ContentView.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI

/// Legacy placeholder - functionality moved to MapHubView and ExplorerDashboardView
struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "map.fill")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("GoMap")
                .font(.title)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
