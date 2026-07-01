//
//  GoMapApp.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import SwiftUI
import SwiftData

@main
struct GeoCacheApp: App {
    @StateObject private var locationManager = LocationManager()
    
    let modelContainer: ModelContainer
    
    init() {
        do {
            let container = try ModelContainer(
                for: CachePin.self, Trail.self,
                migrationPlan: nil
            )
            self.modelContainer = container
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            TabView {
                MapHubView(
                    locationManager: locationManager,
                    modelContext: modelContainer.mainContext
                )
                .tabItem {
                    Label("Map", systemImage: "map.fill")
                }
                
                ExplorerDashboardView(
                    modelContext: modelContainer.mainContext
                )
                .tabItem {
                    Label("Explorer", systemImage: "list.bullet")
                }
            }
            .modelContainer(modelContainer)
        }
    }
}
