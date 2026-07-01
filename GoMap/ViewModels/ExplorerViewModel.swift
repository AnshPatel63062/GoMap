//
//  ExplorerViewModel.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import SwiftUI
import Combine
import SwiftData

/// ViewModel for managing trail and cache pin exploration.
@MainActor
final class ExplorerViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedTab: ExplorerTab = .trails
    
    var modelContext: ModelContext
    
    enum ExplorerTab {
        case trails
        case pins
    }
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// Deletes a trail from storage.
    func deleteTrail(_ trail: Trail) {
        modelContext.delete(trail)
        try? modelContext.save()
    }
    
    /// Deletes a cache pin from storage.
    func deletePin(_ pin: CachePin) {
        modelContext.delete(pin)
        try? modelContext.save()
    }
    
    /// Filters trails based on search text.
    func filteredTrails(_ trails: [Trail]) -> [Trail] {
        guard !searchText.isEmpty else { return trails }
        return trails.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
    }
    
    /// Filters cache pins based on search text.
    func filteredPins(_ pins: [CachePin]) -> [CachePin] {
        guard !searchText.isEmpty else { return pins }
        return pins.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
    }
}
