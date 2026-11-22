//
//  ExplorerViewModelTests.swift
//  GoMapTests
//
//  Created by Ansh Patel on 23/11/26.
//

import XCTest
import SwiftData
@testable import GoMap

@MainActor
final class ExplorerViewModelTests: XCTestCase {
    var container: ModelContainer!
    var viewModel: ExplorerViewModel!
    
    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(for: Trail.self, CachePin.self, configurations: config)
        viewModel = ExplorerViewModel(modelContext: container.mainContext)
    }
    
    override func tearDown() {
        container = nil
        viewModel = nil
        super.tearDown()
    }
    
    func testSearchFiltering() {
        let trail1 = Trail(title: "Redwood Trail")
        let trail2 = Trail(title: "Coastal Bluffs")
        let trail3 = Trail(title: "Redwood Creek")
        
        viewModel.searchText = "redwood"
        let filtered = viewModel.filteredAndSortedTrails([trail1, trail2, trail3])
        
        XCTAssertEqual(filtered.count, 2)
        XCTAssertTrue(filtered.contains(where: { $0.title == "Redwood Trail" }))
        XCTAssertTrue(filtered.contains(where: { $0.title == "Redwood Creek" }))
    }
    
    func testSortingOptions() {
        let t1 = Trail(title: "Short Walk", date: Date(timeIntervalSince1970: 1000), duration: 500, waypoints: [
            TrailWaypoint(latitude: 37.7, longitude: -122.4),
            TrailWaypoint(latitude: 37.701, longitude: -122.4)
        ])
        let t2 = Trail(title: "Epic Trek", date: Date(timeIntervalSince1970: 2000), duration: 7200, waypoints: [
            TrailWaypoint(latitude: 37.7, longitude: -122.4),
            TrailWaypoint(latitude: 37.75, longitude: -122.4)
        ])
        
        // Newest first
        viewModel.sortOption = .newest
        let sortedNewest = viewModel.filteredAndSortedTrails([t1, t2])
        XCTAssertEqual(sortedNewest.first?.title, "Epic Trek")
        
        // Oldest first
        viewModel.sortOption = .oldest
        let sortedOldest = viewModel.filteredAndSortedTrails([t1, t2])
        XCTAssertEqual(sortedOldest.first?.title, "Short Walk")
        
        // Longest duration
        viewModel.sortOption = .longestDuration
        let sortedDuration = viewModel.filteredAndSortedTrails([t1, t2])
        XCTAssertEqual(sortedDuration.first?.title, "Epic Trek")
    }
}
