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

/// ViewModel managing map state, real-time GPS telemetry, and trail recording.
@MainActor
final class MapViewModel: ObservableObject {
    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var isTracking: Bool = false
    @Published var isPaused: Bool = false
    
    // Live tracking telemetry
    @Published var currentWaypoints: [TrailWaypoint] = []
    @Published var elapsedTime: TimeInterval = 0
    @Published var activeDistanceKm: Double = 0.0
    @Published var activeElevationGain: Double = 0.0
    
    // Pin management
    @Published var selectedPin: CachePin?
    @Published var isShowingSpotCreator: Bool = false
    @Published var creatorLocation: CLLocationCoordinate2D?
    @Published var isShowingFinishSheet: Bool = false
    @Published var finishedTrailTitle: String = ""
    
    var locationManager: any LocationServiceProtocol
    var modelContext: ModelContext
    
    private var timerTask: Task<Void, Never>?
    private var trailStartDate: Date?
    
    init(locationManager: any LocationServiceProtocol, modelContext: ModelContext) {
        self.locationManager = locationManager
        self.modelContext = modelContext
    }
    
    // MARK: - Computed Live Telemetry
    
    /// Current trail coordinates for polyline rendering.
    var currentTrailCoordinates: [CLLocationCoordinate2D] {
        currentWaypoints.map(\.coordinate)
    }
    
    /// Formatted elapsed time (e.g. "01:23:45" or "12:34").
    var formattedElapsedTime: String {
        let totalSeconds = Int(elapsedTime)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    /// Formatted current pace (e.g. "5:30 /km").
    var formattedActivePace: String {
        guard activeDistanceKm > 0.05, elapsedTime > 0 else { return "--:-- /km" }
        let paceSeconds = elapsedTime / activeDistanceKm
        let minutes = Int(paceSeconds) / 60
        let seconds = Int(paceSeconds) % 60
        return String(format: "%d:%02d /km", minutes, seconds)
    }
    
    // MARK: - Trail Recording Operations
    
    /// Starts recording a new GPS trail session.
    func startTrackingTrail() {
        isTracking = true
        isPaused = false
        currentWaypoints.removeAll()
        elapsedTime = 0
        activeDistanceKm = 0.0
        activeElevationGain = 0.0
        trailStartDate = Date()
        
        startTimer()
        
        locationManager.startTracking { [weak self] location in
            guard let self = self, self.isTracking, !self.isPaused else { return }
            
            let waypoint = TrailWaypoint(location: location)
            self.appendWaypoint(waypoint)
            
            // Recenter map on active coordinate
            self.cameraPosition = .region(
                MKCoordinateRegion(
                    center: waypoint.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
                )
            )
        }
    }
    
    /// Pauses or resumes the active trail tracking session.
    func togglePause() {
        guard isTracking else { return }
        isPaused.toggle()
    }
    
    /// Opens the finish dialog to prompt for a title.
    func promptFinishTrail() {
        guard isTracking else { return }
        let defaultName = "Trail " + Date().formatted(date: .abbreviated, time: .shortened)
        finishedTrailTitle = defaultName
        isShowingFinishSheet = true
    }
    
    /// Stops tracking and saves the recorded trail with accurate metrics to SwiftData.
    func saveFinishedTrail() {
        stopTimer()
        locationManager.stopTracking()
        isTracking = false
        isPaused = false
        isShowingFinishSheet = false
        
        guard currentWaypoints.count > 1 else {
            currentWaypoints.removeAll()
            return
        }
        
        let titleToUse = finishedTrailTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Trail " + Date().formatted(date: .abbreviated, time: .shortened)
            : finishedTrailTitle
        
        let trail = Trail(
            title: titleToUse,
            date: trailStartDate ?? Date(),
            duration: elapsedTime,
            waypoints: currentWaypoints
        )
        
        modelContext.insert(trail)
        try? modelContext.save()
        currentWaypoints.removeAll()
    }
    
    /// Cancels and discards the active trail tracking session.
    func discardActiveTrail() {
        stopTimer()
        locationManager.stopTracking()
        isTracking = false
        isPaused = false
        isShowingFinishSheet = false
        currentWaypoints.removeAll()
        elapsedTime = 0
    }
    
    private func appendWaypoint(_ waypoint: TrailWaypoint) {
        if let last = currentWaypoints.last {
            // Distance delta
            let loc1 = CLLocation(latitude: last.latitude, longitude: last.longitude)
            let loc2 = CLLocation(latitude: waypoint.latitude, longitude: waypoint.longitude)
            let delta = loc1.distance(from: loc2)
            activeDistanceKm += delta / 1000.0
            
            // Elevation delta
            let eleDiff = waypoint.altitude - last.altitude
            if eleDiff > 0.5 {
                activeElevationGain += eleDiff
            }
        }
        currentWaypoints.append(waypoint)
    }
    
    private func startTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second tick
                guard let self = self, self.isTracking, !self.isPaused else { continue }
                self.elapsedTime += 1
            }
        }
    }
    
    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }
    
    // MARK: - Pin Management
    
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
    
    /// Recenters the map to the current user location.
    func recenterMap() {
        guard let currentLocation = locationManager.currentLocation else {
            return
        }
        cameraPosition = .region(
            MKCoordinateRegion(
                center: currentLocation,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            )
        )
    }
    
    /// Opens the spot creator modal at the user's current coordinate.
    func openSpotCreator() {
        if let currentLocation = locationManager.currentLocation {
            creatorLocation = currentLocation
            isShowingSpotCreator = true
        } else {
            Task {
                if let location = await locationManager.requestSingleLocation() {
                    self.creatorLocation = location.coordinate
                    self.isShowingSpotCreator = true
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
