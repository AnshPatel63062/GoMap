//
//  LocationServiceProtocol.swift
//  GoMap
//
//  Created by Ansh Patel on 23/11/26.
//

import Foundation
import CoreLocation
import Combine

/// Protocol abstracting CoreLocation operations.
/// Enables dependency injection, SwiftUI Previews, and mock-driven Unit Tests.
@MainActor
public protocol LocationServiceProtocol: ObservableObject {
    var currentLocation: CLLocationCoordinate2D? { get }
    var currentAltitude: Double? { get }
    var currentSpeed: Double? { get }
    var isAuthorized: Bool { get }
    var isTracking: Bool { get }
    var authorizationError: String? { get }
    
    func requestPermission()
    func startTracking(onLocationUpdate: @escaping (CLLocation) -> Void)
    func stopTracking()
    func requestSingleLocation() async -> CLLocation?
}
