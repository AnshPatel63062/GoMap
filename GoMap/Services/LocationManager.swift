//
//  LocationManager.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import CoreLocation
import Combine

/// Manages hardware location streaming using modern CLLocationUpdate async sequences and background sessions.
@MainActor
final class LocationManager: NSObject, ObservableObject, LocationServiceProtocol {
    @Published var currentLocation: CLLocationCoordinate2D?
    @Published var currentAltitude: Double?
    @Published var currentSpeed: Double?
    @Published var isAuthorized: Bool = false
    @Published var isTracking: Bool = false
    @Published var authorizationError: String?
    
    private let manager = CLLocationManager()
    private var locationTask: Task<Void, Never>?
    private var backgroundActivitySession: CLBackgroundActivitySession?
    
    override init() {
        super.init()
        setupLocationManager()
        checkAuthorization()
    }
    
    private func setupLocationManager() {
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 3 // Update every 3 meters for precise hiking polylines
        manager.activityType = .fitness
        
        // Guard against crashes if background mode capability is not active in the build target
        if let bgModes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String],
           bgModes.contains("location") {
            manager.allowsBackgroundLocationUpdates = true
            manager.showsBackgroundLocationIndicator = true
        }
        manager.pausesLocationUpdatesAutomatically = false
    }
    
    private func checkAuthorization() {
        let status = manager.authorizationStatus
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            isAuthorized = true
            authorizationError = nil
        case .denied, .restricted:
            authorizationError = "Location access is denied. Please enable it in Settings."
            isAuthorized = false
        case .notDetermined:
            isAuthorized = false
        @unknown default:
            break
        }
    }
    
    /// Requests location permission from the user.
    nonisolated func requestPermission() {
        Task { @MainActor in
            manager.requestWhenInUseAuthorization()
        }
    }
    
    /// Starts streaming live location updates including altitude and speed.
    /// Emits CLLocation objects via modern CLLocationUpdate async sequence.
    func startTracking(onLocationUpdate: @escaping (CLLocation) -> Void) {
        guard isAuthorized else {
            authorizationError = "Location access not authorized."
            return
        }
        
        isTracking = true
        
        // Initiate iOS 17 background activity session to keep GPS active when screen is off
        if #available(iOS 17.0, *) {
            backgroundActivitySession = CLBackgroundActivitySession()
        }
        
        locationTask = Task {
            do {
                for try await locationUpdate in CLLocationUpdate.liveUpdates() {
                    if Task.isCancelled { break }
                    
                    if let location = locationUpdate.location {
                        await MainActor.run {
                            self.currentLocation = location.coordinate
                            self.currentAltitude = location.altitude
                            self.currentSpeed = location.speed
                            onLocationUpdate(location)
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.authorizationError = "Failed to receive location updates: \(error.localizedDescription)"
                    self.isTracking = false
                    self.backgroundActivitySession?.invalidate()
                    self.backgroundActivitySession = nil
                }
            }
        }
    }
    
    /// Stops tracking location updates and invalidates background sessions.
    func stopTracking() {
        locationTask?.cancel()
        locationTask = nil
        backgroundActivitySession?.invalidate()
        backgroundActivitySession = nil
        isTracking = false
    }
    
    /// Requests a single location fix (useful for pinning current spot).
    nonisolated func requestSingleLocation() async -> CLLocation? {
        do {
            for try await locationUpdate in CLLocationUpdate.liveUpdates() {
                if let location = locationUpdate.location {
                    return location
                }
            }
        } catch {
            print("Error fetching single location: \(error)")
        }
        return nil
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.checkAuthorization()
        }
    }
    
    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        Task { @MainActor in
            self.authorizationError = "Location Error: \(error.localizedDescription)"
        }
    }
}
