//
//  GPXServiceTests.swift
//  GoMapTests
//
//  Created by Ansh Patel on 23/11/26.
//

import XCTest
import CoreLocation
@testable import GoMap

final class GPXServiceTests: XCTestCase {
    
    func testGPXExportProducesValidXML() {
        let waypoints = [
            TrailWaypoint(latitude: 37.7749, longitude: -122.4194, altitude: 100.5),
            TrailWaypoint(latitude: 37.7759, longitude: -122.4184, altitude: 120.0)
        ]
        let trail = Trail(title: "Twin Peaks Loop", waypoints: waypoints)
        
        let gpx = GPXService.exportToGPX(trail: trail)
        
        XCTAssertTrue(gpx.contains("<?xml version=\"1.0\" encoding=\"UTF-8\"?>"))
        XCTAssertTrue(gpx.contains("<name>Twin Peaks Loop</name>"))
        XCTAssertTrue(gpx.contains("lat=\"37.7749\""))
        XCTAssertTrue(gpx.contains("lon=\"-122.4194\""))
        XCTAssertTrue(gpx.contains("<ele>100.5</ele>"))
        XCTAssertTrue(gpx.contains("</gpx>"))
    }
    
    func testGPXImportParsesTracksAndWaypoints() throws {
        let sampleGPX = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="Test" xmlns="http://www.topografix.com/GPX/1/1">
          <metadata><name>Mount Tamalpais</name></metadata>
          <trk>
            <name>Mount Tamalpais</name>
            <trkseg>
              <trkpt lat="37.9235" lon="-122.5965">
                <ele>784.0</ele>
                <time>2026-11-23T10:00:00Z</time>
              </trkpt>
              <trkpt lat="37.9250" lon="-122.5980">
                <ele>812.5</ele>
                <time>2026-11-23T10:15:00Z</time>
              </trkpt>
            </trkseg>
          </trk>
        </gpx>
        """
        
        let data = sampleGPX.data(using: .utf8)!
        let trail = try GPXService.importFromGPX(data: data)
        
        XCTAssertEqual(trail.title, "Mount Tamalpais")
        XCTAssertEqual(trail.waypoints.count, 2)
        XCTAssertEqual(trail.waypoints[0].latitude, 37.9235, accuracy: 0.0001)
        XCTAssertEqual(trail.waypoints[0].longitude, -122.5965, accuracy: 0.0001)
        XCTAssertEqual(trail.waypoints[0].altitude, 784.0)
        XCTAssertEqual(trail.waypoints[1].altitude, 812.5)
        XCTAssertEqual(trail.duration, 900) // 15 minutes = 900s
    }
    
    func testGPXImportThrowsOnEmptyData() {
        let emptyData = Data()
        XCTAssertThrowsError(try GPXService.importFromGPX(data: emptyData))
    }
}
