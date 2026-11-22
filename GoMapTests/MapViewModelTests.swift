//
//  MapViewModelTests.swift
//  GoMapTests
//
//  Created by Ansh Patel on 23/11/26.
//

import XCTest
import SwiftData
import CoreLocation
@testable import GoMap

@MainActor
final class MapViewModelTests: XCTestCase {
    var container: ModelContainer!
    var mockLocation: MockLocationService!
    var viewModel: MapViewModel!
    
    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(for: Trail.self, CachePin.self, configurations: config)
        mockLocation = MockLocationService(
            initialCoordinate: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        )
        viewModel = MapViewModel(locationManager: mockLocation, modelContext: container.mainContext)
    }
    
    override func tearDown() {
        container = nil
        mockLocation = nil
        viewModel = nil
        super.tearDown()
    }
    
    func testStartAndStopTracking() {
        XCTAssertFalse(viewModel.isTracking)
        
        viewModel.startTrackingTrail()
        XCTAssertTrue(viewModel.isTracking)
        XCTAssertFalse(viewModel.isPaused)
        
        // Pause tracking
        viewModel.togglePause()
        XCTAssertTrue(viewModel.isPaused)
        
        // Resume tracking
        viewModel.togglePause()
        XCTAssertFalse(viewModel.isPaused)
        
        // Discard active trail
        viewModel.discardActiveTrail()
        XCTAssertFalse(viewModel.isTracking)
        XCTAssertEqual(viewModel.currentWaypoints.count, 0)
    }
    
    func testCreateAndDeletePin() {
        viewModel.createCachePin(
            title: "Scenic Overlook",
            notes: "Great view of the bay",
            latitude: 37.7749,
            longitude: -122.4194
        )
        
        let descriptor = FetchDescriptor<CachePin>()
        let pins = try! container.mainContext.fetch(descriptor)
        XCTAssertEqual(pins.count, 1)
        XCTAssertEqual(pins.first?.title, "Scenic Overlook")
        
        // Delete pin
        if let pin = pins.first {
            viewModel.deletePin(pin)
        }
        
        let remainingPins = try! container.mainContext.fetch(descriptor)
        XCTAssertEqual(remainingPins.count, 0)
    }
}
