//
//  LocationManager.swift
//  GoMap
//
//  Created by Ansh Patel on 11/06/26.
//

import Foundation
import CoreLocation
import Combine

/// Manages location tracking using modern CLLocationUpdate async streams.
/// Conforms to strict Swift 6 concurrency guidelines.
@MainActor
final class LocationManager: NSObject, ObservableObject {
    @Published var currentLocation: CLLocationCoordinate2D?
    @Published var isAuthorized: Bool = false
    @Published var isTracking: Bool = false
    @Published var authorizationError: String?
    
    private let manager = CLLocationManager()
    private var locationTask: Task<Void, Never>?
    
    override init() {
        super.init()
        setupLocationManager()
        checkAuthorization()
    }
    
    private func setupLocationManager() {
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5 // Update every 5 meters
    }
    
    private func checkAuthorization() {
        let status = manager.authorizationStatus
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            isAuthorized = true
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
    
    /// Starts streaming live location updates to the provided closure.
    /// This uses the modern CLLocationUpdate async sequence.
    func startTracking(onLocationUpdate: @escaping (CLLocationCoordinate2D) -> Void) {
        guard isAuthorized else {
            authorizationError = "Location access not authorized."
            return
        }
        
        isTracking = true
        locationTask = Task {
            do {
                for try await locationUpdate in CLLocationUpdate.liveUpdates() {
                    if let location = locationUpdate.location {
                        let coordinate = location.coordinate
                        await MainActor.run {
                            self.currentLocation = coordinate
                            onLocationUpdate(coordinate)
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.authorizationError = "Failed to receive location updates: \(error.localizedDescription)"
                    self.isTracking = false
                }
            }
        }
    }
    
    /// Stops tracking location updates.
    func stopTracking() {
        locationTask?.cancel()
        locationTask = nil
        isTracking = false
    }
    
    /// Requests a single location update (useful for pinning the current location).
    nonisolated func requestSingleLocation() async -> CLLocationCoordinate2D? {
        do {
            for try await locationUpdate in CLLocationUpdate.liveUpdates() {
                if let location = locationUpdate.location {
                    return location.coordinate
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
