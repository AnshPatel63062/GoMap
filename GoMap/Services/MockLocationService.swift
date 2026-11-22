//
//  MockLocationService.swift
//  GoMap
//
//  Created by Ansh Patel on 23/11/26.
//

import Foundation
import CoreLocation
import Combine

/// A mock implementation of LocationServiceProtocol for SwiftUI Previews and Unit Tests.
@MainActor
public final class MockLocationService: LocationServiceProtocol {
    @Published public var currentLocation: CLLocationCoordinate2D?
    @Published public var currentAltitude: Double? = 145.0
    @Published public var currentSpeed: Double? = 1.35 // ~4.8 km/h
    @Published public var isAuthorized: Bool = true
    @Published public var isTracking: Bool = false
    @Published public var authorizationError: String? = nil
    
    public var mockLocations: [CLLocation] = []
    private var trackingTask: Task<Void, Never>?
    
    public init(
        initialCoordinate: CLLocationCoordinate2D? = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        isAuthorized: Bool = true
    ) {
        self.currentLocation = initialCoordinate
        self.isAuthorized = isAuthorized
    }
    
    public func requestPermission() {
        self.isAuthorized = true
    }
    
    public func startTracking(onLocationUpdate: @escaping (CLLocation) -> Void) {
        isTracking = true
        
        // If mock locations are supplied, replay them
        if !mockLocations.isEmpty {
            trackingTask = Task {
                for loc in self.mockLocations {
                    if Task.isCancelled { break }
                    self.currentLocation = loc.coordinate
                    self.currentAltitude = loc.altitude
                    self.currentSpeed = loc.speed
                    onLocationUpdate(loc)
                    try? await Task.sleep(nanoseconds: 100_000_000) // 100ms interval for testing
                }
            }
        } else {
            // Emit current coordinate as a mock location
            let coord = currentLocation ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
            let loc = CLLocation(
                coordinate: coord,
                altitude: currentAltitude ?? 100.0,
                horizontalAccuracy: 5.0,
                verticalAccuracy: 5.0,
                timestamp: Date()
            )
            onLocationUpdate(loc)
        }
    }
    
    public func stopTracking() {
        trackingTask?.cancel()
        trackingTask = nil
        isTracking = false
    }
    
    public func requestSingleLocation() async -> CLLocation? {
        let coord = currentLocation ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        return CLLocation(
            coordinate: coord,
            altitude: currentAltitude ?? 100.0,
            horizontalAccuracy: 5.0,
            verticalAccuracy: 5.0,
            timestamp: Date()
        )
    }
    
    /// Simulates a single location step for testing
    public func simulateLocationUpdate(_ location: CLLocation, callback: ((CLLocation) -> Void)? = nil) {
        self.currentLocation = location.coordinate
        self.currentAltitude = location.altitude
        self.currentSpeed = location.speed
        callback?(location)
    }
}
