//
//  MapViewModel.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import SwiftUI
import Combine
import MapKit
import CoreLocation
import SwiftData

/// ViewModel managing the map's state, tracking, and trail recording.
@MainActor
final class MapViewModel: ObservableObject {
    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var isTracking: Bool = false
    @Published var currentTrail: [CLLocationCoordinate2D] = []
    @Published var selectedPin: CachePin?
    @Published var isShowingSpotCreator: Bool = false
    @Published var creatorLocation: CLLocationCoordinate2D?
    
    var locationManager: LocationManager
    var modelContext: ModelContext
    
    init(locationManager: LocationManager, modelContext: ModelContext) {
        self.locationManager = locationManager
        self.modelContext = modelContext
    }
    
    /// Starts recording a trail and tracking location updates.
    func startTrackingTrail() {
        isTracking = true
        currentTrail.removeAll()
        
        locationManager.startTracking { [weak self] coordinate in
            self?.currentTrail.append(coordinate)
            self?.cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                )
            )
        }
    }
    
    /// Stops tracking and saves the trail to SwiftData.
    func stopTrackingTrail(withTitle title: String = "Unnamed Trail") {
        locationManager.stopTracking()
        isTracking = false
        
        guard !currentTrail.isEmpty else { return }
        
        let trail = Trail(
            title: title,
            date: Date(),
            duration: 0, // Calculate from timestamps if needed
            coordinatesData: Trail.encodeCoordinates(currentTrail)
        )
        
        modelContext.insert(trail)
        try? modelContext.save()
        currentTrail.removeAll()
    }
    
    /// Creates a new cache pin at the specified location.
    func createCachePin(
        title: String,
        notes: String,
        latitude: Double,
        longitude: Double,
        imageData: Data? = nil
    ) {
        let pin = CachePin(
            title: title,
            notes: notes,
            latitude: latitude,
            longitude: longitude,
            imageData: imageData
        )
        modelContext.insert(pin)
        try? modelContext.save()
        isShowingSpotCreator = false
    }
    
    /// Recenter the map on the current user location.
    func recenterMap() {
        guard let currentLocation = locationManager.currentLocation else {
            print("Current location not available")
            return
        }
        cameraPosition = .region(
            MKCoordinateRegion(
                center: currentLocation,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
        )
    }
    
    /// Opens the spot creator form at the current location.
    func openSpotCreator() {
        if let currentLocation = locationManager.currentLocation {
            creatorLocation = currentLocation
            isShowingSpotCreator = true
        } else {
            // Request current location if not available
            Task {
                if let location = await locationManager.requestSingleLocation() {
                    await MainActor.run {
                        self.creatorLocation = location
                        self.isShowingSpotCreator = true
                    }
                }
            }
        }
    }
    
    /// Deletes a cache pin from storage.
    func deletePin(_ pin: CachePin) {
        modelContext.delete(pin)
        try? modelContext.save()
        selectedPin = nil
    }
}
