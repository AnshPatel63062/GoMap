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

/// ViewModel for managing trail and cache pin exploration, search, sort, and GPX file imports.
@MainActor
final class ExplorerViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedTab: ExplorerTab = .trails
    @Published var sortOption: SortOption = .newest
    @Published var errorMessage: String?
    @Published var isShowingError: Bool = false
    
    var modelContext: ModelContext
    
    enum ExplorerTab {
        case trails
        case pins
    }
    
    enum SortOption: String, CaseIterable, Identifiable {
        case newest = "Newest"
        case oldest = "Oldest"
        case longestDistance = "Longest Distance"
        case longestDuration = "Longest Duration"
        
        var id: String { rawValue }
    }
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// Deletes a trail from persistent storage.
    func deleteTrail(_ trail: Trail) {
        modelContext.delete(trail)
        try? modelContext.save()
    }
    
    /// Deletes a cache pin from persistent storage.
    func deletePin(_ pin: CachePin) {
        modelContext.delete(pin)
        try? modelContext.save()
    }
    
    /// Filters and sorts trails based on search text and selected sort option.
    func filteredAndSortedTrails(_ trails: [Trail]) -> [Trail] {
        var result = trails
        
        // Search Filter
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            result = result.filter { $0.title.localizedCaseInsensitiveContains(query) }
        }
        
        // Sort Order
        switch sortOption {
        case .newest:
            result.sort { $0.date > $1.date }
        case .oldest:
            result.sort { $0.date < $1.date }
        case .longestDistance:
            result.sort { $0.distanceInKilometers > $1.distanceInKilometers }
        case .longestDuration:
            result.sort { $0.duration > $1.duration }
        }
        
        return result
    }
    
    /// Filters cache pins based on search query.
    func filteredPins(_ pins: [CachePin]) -> [CachePin] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return pins }
        return pins.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.notes.localizedCaseInsensitiveContains(query)
        }
    }
    
    /// Imports a GPX file into SwiftData storage.
    func importGPX(from url: URL) {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        do {
            let data = try Data(contentsOf: url)
            let fallbackName = url.deletingPathExtension().lastPathComponent
            let trail = try GPXService.importFromGPX(data: data, fallbackTitle: fallbackName)
            
            modelContext.insert(trail)
            try modelContext.save()
        } catch {
            errorMessage = "Failed to import GPX: \(error.localizedDescription)"
            isShowingError = true
        }
    }
}
