# GoMap (GeoCache) 🛰️

[![iOS 17+](https://img.shields.io/badge/iOS-17.0%2B-blue.svg?style=flat&logo=apple)](https://developer.apple.com/ios/)
[![Swift 6.0](https://img.shields.io/badge/Swift-6.0-orange.svg?style=flat&logo=swift)](https://swift.org)
[![SwiftData](https://img.shields.io/badge/Storage-SwiftData-purple.svg?style=flat)](https://developer.apple.com/documentation/swiftdata)
[![MapKit](https://img.shields.io/badge/Maps-MapKit-green.svg?style=flat)](https://developer.apple.com/documentation/mapkit)
[![Tests Passing](https://img.shields.io/badge/Tests-14%20Passing-brightgreen.svg?style=flat)](GoMapTests/)

**GoMap** is a high-performance, offline-first iOS application for outdoor explorers, hikers, and geocachers. Built natively with **SwiftUI**, **SwiftData**, **MapKit**, **Swift Charts**, and modern **Swift Concurrency**, GoMap provides continuous GPS route tracking, altitude and pace telemetry, and spot bookmarking without requiring any internet connection or backend server.

---

## 📱 App Screenshots

| Map Canvas | Live Tracking HUD | Telemetry Charts & GPX |
|:---:|:---:|:---:|
| <img src="screenshots/01_map_hub.jpg" width="220" alt="Map Canvas" /> | <img src="screenshots/02_live_tracking_hud.jpg" width="220" alt="Live Tracking HUD" /> | <img src="screenshots/03_trail_detail_chart.jpg" width="220" alt="Telemetry Charts & GPX" /> |

| Recorded Trails Explorer | Saved Spots Bookmarks |
|:---:|:---:|
| <img src="screenshots/04_explorer_trails.jpg" width="220" alt="Recorded Trails Explorer" /> | <img src="screenshots/05_explorer_spots.jpg" width="220" alt="Saved Spots Bookmarks" /> |

---

## ✨ Key Features

### 📍 Live GPS Tracking & Dynamic HUD
* **Continuous Async Location Streaming:** Leverages Apple's modern `CLLocationUpdate.liveUpdates()` async sequence with Swift 6 `@MainActor` safety.
* **Interactive Live HUD:** Real-time feedback overlay showing elapsed duration, cumulative distance, pace (`min/km`), and elevation gain with one-tap pause, resume, and finish actions.
* **Background Recording:** Keeps track recording active even when the screen is locked or the app is backgrounded using `CLBackgroundActivitySession` and `UIBackgroundModes: location`.

### 📊 Elevation & Speed Telemetry Profiles
* **Interactive Swift Charts:** Visualizes hike performance using customized `AreaMark` and `LineMark` gradient curves.
* **Dual Telemetry Modes:** Toggle effortlessly between **Elevation Profile** (Altitude in meters vs. Distance) and **Speed Profile** (km/h vs. Distance).
* **Automatic Metric Computation:** Accurately calculates total distance, elevation gain/loss with jitter threshold filtering, max/min altitude, and average speed.

### 💾 Robust Offline-First Persistence (SwiftData)
* **Zero Network Dependency:** Operates 100% offline in national parks and remote areas with zero cell reception.
* **Dynamic Telemetry Serialization:** Solves the SwiftData `@Transient` hydration trap by storing rich waypoint telemetry (`[TrailWaypoint]`) in durable binary form with dynamic computed accessors.
* **Backward Compatible:** Built-in decoding fallback guarantees compatibility across data schema iterations.

### 🔄 Standard GPX 1.1 Data Interchange
* **Export Anywhere:** Generates standard GPX 1.1 XML files and shares them directly via native iOS `ShareLink` (AirDrop, Files, Mail, Garmin, AllTrails).
* **Import GPX Tracks:** Parses external `.gpx` files using a streaming `XMLParser` engine via SwiftUI `.fileImporter`.

### 🏷️ Geocache Spot Bookmarking
* Drop custom points of interest with titles, notes, and photos directly from your photo library using `PhotosPicker`.
* View pins on an interactive MapKit canvas with hybrid satellite toggles.

---

## 🏛️ Architecture & System Design

GoMap follows a **Protocol-Oriented MVVM + Clean Architecture** pattern with clear separation between Domain, Data, and Presentation layers:

```text
GoMap/
├── Models/                     # Domain Entities & Value Objects
│   ├── TrailWaypoint.swift     # Coordinate, altitude, speed, timestamp struct
│   ├── Trail.swift             # SwiftData persistent hike model with computed telemetry
│   └── CachePin.swift          # SwiftData persistent spot/pin model with photos
│
├── Services/                   # Hardware & Data Layer (Protocol-Oriented)
│   ├── LocationServiceProtocol.swift # Abstract interface for location streaming
│   ├── LocationManager.swift   # CoreLocation implementation (liveUpdates + background session)
│   ├── MockLocationService.swift # Mock streaming service for Previews & Unit Tests
│   └── GPXService.swift        # GPX 1.1 XML parsing, serialization, and file export
│
├── ViewModels/                 # Presentation State Management
│   ├── MapViewModel.swift      # Live GPS session, timer loop, polyline state
│   └── ExplorerViewModel.swift # Search, filter, sort algorithms, GPX imports
│
└── Views/                      # Declarative SwiftUI Presentation
    ├── MapHubView.swift        # Map canvas with live HUD & floating controls
    ├── HistoryDetailView.swift # Telemetry charts, route snapshot, GPX export
    ├── ExplorerDashboardView.swift # Filterable trail/spot list & GPX file picker
    ├── SpotCreatorView.swift   # Modal form for pinning locations with photos
    └── GoMapApp.swift          # Root SwiftUI App scene & SwiftData ModelContainer
```

### Dependency Inversion & Testability
By abstracting CoreLocation behind `LocationServiceProtocol`, ViewModels are completely decoupled from physical GPS hardware. This enables:
* Instant Xcode Canvas Previews without GPS failure errors.
* Deterministic, fast-executing Unit Tests using `MockLocationService`.

---

## 🧪 Unit Testing & Quality Assurance

The project includes an automated test suite under `GoMapTests` running on Xcode's test runner:

```bash
xcodebuild test \
  -scheme GoMap \
  -destination 'platform=iOS Simulator,name=iPhone 16e' \
  CODE_SIGNING_ALLOWED=NO
```

### Test Coverage Highlights
* **`TrailTests`**: Verifies distance accumulation math, elevation gain/loss thresholds, pace calculation, and backward-compatible JSON decoding.
* **`GPXServiceTests`**: Verifies GPX 1.1 XML formatting, XML entity escaping, and streaming parsing of tracks, waypoints, and timestamps.
* **`ExplorerViewModelTests`**: Tests case-insensitive search filtering and multi-criteria sorting (Newest, Oldest, Longest Distance, Longest Duration).
* **`MapViewModelTests`**: Tests tracking lifecycle (start, pause, resume, discard, save) and pin persistence operations via in-memory `ModelContainer`.

Automated CI is configured via **GitHub Actions** (`.github/workflows/ci.yml`).

---

## 🚀 Getting Started

### Prerequisites
* macOS 14.0+ (Sonoma or Sequoia)
* Xcode 16.0+
* iOS 17.0+ Simulator or Physical Device

### Build & Run
1. Clone the repository:
   ```bash
   git clone https://github.com/your-username/GoMap.git
   cd GoMap
   ```
2. Open `GoMap.xcodeproj` in Xcode.
3. Select an iOS 17+ Simulator or your connected device.
4. Press `Cmd + R` to build and run.

---

## 📄 License
This project is available under the MIT License.
