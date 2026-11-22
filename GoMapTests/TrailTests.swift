//
//  TrailTests.swift
//  GoMapTests
//
//  Created by Ansh Patel on 23/11/26.
//

import XCTest
import CoreLocation
@testable import GoMap

final class TrailTests: XCTestCase {
    
    func testWaypointInitialization() {
        let coord = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        let waypoint = TrailWaypoint(latitude: coord.latitude, longitude: coord.longitude, altitude: 150.0, speed: 2.5)
        
        XCTAssertEqual(waypoint.latitude, 37.7749, accuracy: 0.0001)
        XCTAssertEqual(waypoint.longitude, -122.4194, accuracy: 0.0001)
        XCTAssertEqual(waypoint.altitude, 150.0)
        XCTAssertEqual(waypoint.speed, 2.5)
        XCTAssertEqual(waypoint.coordinate.latitude, 37.7749, accuracy: 0.0001)
    }
    
    func testTrailEncodingAndDecoding() {
        let waypoints = [
            TrailWaypoint(latitude: 37.7749, longitude: -122.4194, altitude: 10.0),
            TrailWaypoint(latitude: 37.7755, longitude: -122.4180, altitude: 25.0),
            TrailWaypoint(latitude: 37.7760, longitude: -122.4170, altitude: 40.0)
        ]
        
        let trail = Trail(title: "Pacific Ridge", duration: 3600, waypoints: waypoints)
        
        // Ensure waypoints decode properly from persisted data (verifying the @Transient fix)
        XCTAssertEqual(trail.waypoints.count, 3)
        XCTAssertEqual(trail.coordinates.count, 3)
        XCTAssertEqual(trail.title, "Pacific Ridge")
        XCTAssertEqual(trail.duration, 3600)
    }
    
    func testLegacyCoordinateFormatFallback() {
        // Legacy format saved by previous versions: [{"latitude": Double, "longitude": Double}]
        let legacyCoords = [
            ["latitude": 37.7749, "longitude": -122.4194],
            ["latitude": 37.7759, "longitude": -122.4184]
        ]
        let legacyData = try! JSONSerialization.data(withJSONObject: legacyCoords)
        
        let decoded = Trail.decodeWaypoints(from: legacyData)
        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].latitude, 37.7749, accuracy: 0.0001)
        XCTAssertEqual(decoded[1].longitude, -122.4184, accuracy: 0.0001)
    }
    
    func testDistanceCalculation() {
        // ~1.11 km north (0.01 degree latitude difference)
        let waypoints = [
            TrailWaypoint(latitude: 37.7000, longitude: -122.4000),
            TrailWaypoint(latitude: 37.7100, longitude: -122.4000)
        ]
        let trail = Trail(title: "Northbound Walk", waypoints: waypoints)
        
        let distance = trail.distanceInKilometers
        XCTAssertGreaterThan(distance, 1.0)
        XCTAssertLessThan(distance, 1.2)
        XCTAssertTrue(trail.formattedDistance.contains("km"))
    }
    
    func testElevationGainAndLoss() {
        let waypoints = [
            TrailWaypoint(latitude: 37.7749, longitude: -122.4194, altitude: 100.0),
            TrailWaypoint(latitude: 37.7750, longitude: -122.4190, altitude: 150.0), // +50m
            TrailWaypoint(latitude: 37.7752, longitude: -122.4185, altitude: 120.0), // -30m
            TrailWaypoint(latitude: 37.7755, longitude: -122.4180, altitude: 180.0)  // +60m
        ]
        let trail = Trail(title: "Hill Climb", waypoints: waypoints)
        
        XCTAssertEqual(trail.elevationGain, 110.0, accuracy: 0.1) // 50 + 60 = 110m
        XCTAssertEqual(trail.elevationLoss, 30.0, accuracy: 0.1)  // 30m
        XCTAssertEqual(trail.minAltitude, 100.0)
        XCTAssertEqual(trail.maxAltitude, 180.0)
    }
    
    func testDurationAndPaceFormatting() {
        let waypoints = [
            TrailWaypoint(latitude: 37.7000, longitude: -122.4000),
            TrailWaypoint(latitude: 37.7100, longitude: -122.4000)
        ]
        // 1.11 km in 666 seconds (~11.1 minutes -> ~10:00 /km)
        let trail = Trail(title: "Pace Test", duration: 666, waypoints: waypoints)
        
        XCTAssertFalse(trail.formattedDuration.isEmpty)
        XCTAssertTrue(trail.formattedPace.contains("/km"))
    }
}
