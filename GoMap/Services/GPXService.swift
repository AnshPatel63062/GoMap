//
//  GPXService.swift
//  GoMap
//
//  Created by Ansh Patel on 23/11/26.
//

import Foundation
import CoreLocation

/// Service for importing and exporting trails using the standard GPX 1.1 format.
public final class GPXService: NSObject {
    
    // MARK: - Export
    
    /// Exports a Trail to standard GPX 1.1 XML format.
    public static func exportToGPX(trail: Trail) -> String {
        let isoFormatter = ISO8601DateFormatter()
        let createdTime = isoFormatter.string(from: trail.date)
        let escapedTitle = escapeXML(trail.title)
        
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="GoMap iOS" xmlns="http://www.topografix.com/GPX/1/1">
          <metadata>
            <name>\(escapedTitle)</name>
            <time>\(createdTime)</time>
          </metadata>
          <trk>
            <name>\(escapedTitle)</name>
            <trkseg>
        
        """
        
        for pt in trail.waypoints {
            let timeStr = isoFormatter.string(from: pt.timestamp)
            xml += "      <trkpt lat=\"\(pt.latitude)\" lon=\"\(pt.longitude)\">\n"
            xml += "        <ele>\(String(format: "%.1f", pt.altitude))</ele>\n"
            xml += "        <time>\(timeStr)</time>\n"
            xml += "      </trkpt>\n"
        }
        
        xml += """
            </trkseg>
          </trk>
        </gpx>
        """
        
        return xml
    }
    
    /// Writes the GPX content to a temporary file and returns its URL for ShareLink.
    public static func createExportURL(for trail: Trail) -> URL? {
        let gpxString = exportToGPX(trail: trail)
        let safeName = trail.title
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let filename = (safeName.isEmpty ? "trail" : safeName) + ".gpx"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            try gpxString.write(to: tempURL, atomically: true, encoding: .utf8)
            return tempURL
        } catch {
            print("Failed to write GPX export: \(error)")
            return nil
        }
    }
    
    // MARK: - Import
    
    public enum GPXError: LocalizedError {
        case invalidData
        case noCoordinatesFound
        
        public var errorDescription: String? {
            switch self {
            case .invalidData:
                return "The provided file is not a valid GPX document."
            case .noCoordinatesFound:
                return "No GPS track points were found in the GPX file."
            }
        }
    }
    
    /// Imports a GPX file into a Trail object.
    public static func importFromGPX(data: Data, fallbackTitle: String = "Imported Trail") throws -> Trail {
        let parser = GPXParser(data: data)
        let result = try parser.parse()
        
        guard !result.waypoints.isEmpty else {
            throw GPXError.noCoordinatesFound
        }
        
        let title = result.title.isEmpty ? fallbackTitle : result.title
        let date = result.waypoints.first?.timestamp ?? Date()
        
        // Calculate duration from time deltas if available
        var duration: TimeInterval = 0
        if let first = result.waypoints.first, let last = result.waypoints.last {
            duration = max(0, last.timestamp.timeIntervalSince(first.timestamp))
        }
        
        return Trail(
            title: title,
            date: date,
            duration: duration,
            waypoints: result.waypoints
        )
    }
    
    private static func escapeXML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

// MARK: - XML Parser Helper

private final class GPXParser: NSObject, XMLParserDelegate {
    private let parser: XMLParser
    private var waypoints: [TrailWaypoint] = []
    private var trackTitle: String = ""
    
    private var currentElement: String = ""
    private var currentText: String = ""
    
    private var currentLat: Double?
    private var currentLon: Double?
    private var currentEle: Double?
    private var currentTime: Date?
    
    private let isoFormatter = ISO8601DateFormatter()
    
    init(data: Data) {
        self.parser = XMLParser(data: data)
        super.init()
        self.parser.delegate = self
    }
    
    struct ParseResult {
        let title: String
        let waypoints: [TrailWaypoint]
    }
    
    func parse() throws -> ParseResult {
        guard parser.parse() else {
            throw parser.parserError ?? GPXService.GPXError.invalidData
        }
        return ParseResult(title: trackTitle, waypoints: waypoints)
    }
    
    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        currentElement = elementName
        currentText = ""
        
        if elementName == "trkpt" {
            if let latStr = attributeDict["lat"], let lat = Double(latStr) {
                currentLat = lat
            }
            if let lonStr = attributeDict["lon"], let lon = Double(lonStr) {
                currentLon = lon
            }
            currentEle = nil
            currentTime = nil
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }
    
    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        switch elementName {
        case "name":
            if trackTitle.isEmpty && !trimmed.isEmpty {
                trackTitle = trimmed
            }
        case "ele":
            if let ele = Double(trimmed) {
                currentEle = ele
            }
        case "time":
            if let date = isoFormatter.date(from: trimmed) {
                currentTime = date
            }
        case "trkpt":
            if let lat = currentLat, let lon = currentLon {
                let wp = TrailWaypoint(
                    latitude: lat,
                    longitude: lon,
                    altitude: currentEle ?? 0.0,
                    timestamp: currentTime ?? Date()
                )
                waypoints.append(wp)
            }
            currentLat = nil
            currentLon = nil
            currentEle = nil
            currentTime = nil
        default:
            break
        }
    }
}
