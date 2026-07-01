# GeoCache - Local-First Offline Mapping Application

A production-ready iOS mapping application built with SwiftUI, SwiftData, and modern CoreLocation/MapKit APIs. GeoCache enables users to record trails, save location pins, and view offline analytics.

## Architecture Overview

GeoCache follows a **Clean Architecture + MVVM pattern** with strict separation of concerns:

```
┌─────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                       │
│  Views (SwiftUI) ← ViewModels (State Management + Logic)    │
└─────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────┐
│                      DATA LAYER                             │
│  Services (LocationManager) ← Data Sources                  │
└─────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────┐
│                    DOMAIN LAYER                             │
│  Models (CachePin, Trail) - SwiftData Entities             │
└─────────────────────────────────────────────────────────────┘
```

## File Structure

### Domain Layer (Models)
- **`Models/CachePin.swift`**: SwiftData model for location markers with optional photo attachment
  - Fields: `id`, `title`, `notes`, `latitude`, `longitude`, `createdAt`, `imageData`
  - Computed property: `coordinate` (CLLocationCoordinate2D)

- **`Models/Trail.swift`**: SwiftData model for recorded treks
  - Fields: `id`, `title`, `date`, `duration`, `coordinatesData`
  - Methods: `encodeCoordinates()`, `decodeCoordinates()`, `updateCoordinates()`
  - Computed property: `distanceInKilometers`

### Data Layer (Services)
- **`Services/LocationManager.swift`**: Modern location tracking service
  - Uses `CLLocationUpdate.liveUpdates()` async stream for real-time location updates
  - Implements permission handling and error management
  - `@MainActor` isolated for thread-safe UI updates
  - Methods:
    - `startTracking(onLocationUpdate:)`: Begins streaming location updates
    - `stopTracking()`: Halts location tracking
    - `requestSingleLocation()`: Gets a single coordinate asynchronously

### Presentation Layer (ViewModels)
- **`ViewModels/MapViewModel.swift`**: Manages map state and trail recording
  - Tracks active trail coordinates
  - Handles camera positioning
  - Manages spot creation workflow
  - Methods:
    - `startTrackingTrail()`, `stopTrackingTrail()`
    - `createCachePin()`, `deletePin()`
    - `recenterMap()`, `openSpotCreator()`

- **`ViewModels/ExplorerViewModel.swift`**: Manages explorer dashboard state
  - Handles trail and pin filtering
  - Manages deletion operations
  - Methods: `deleteTrail()`, `deletePin()`, `filteredTrails()`, `filteredPins()`

### Presentation Layer (Views)
- **`Views/MapHubView.swift`**: Main interactive map screen
  - Full-screen MapKit `Map` with custom annotations
  - Floating action buttons (Recenter, Start/Stop Tracking, Create Spot)
  - Pin detail sheet using `.presentationDetents`
  - Renders active trail polylines

- **`Views/ExplorerDashboardView.swift`**: Trail and pin explorer
  - Segmented picker for switching between "Trails" and "Pins" tabs
  - Searchable list with `.searchable()` modifier
  - Swipe-to-delete functionality
  - Empty state handling

- **`Views/HistoryDetailView.swift`**: Trail deep-dive analytics
  - Mini map visualization of recorded path
  - Swift Charts integration for distance profile visualization
  - Info cards displaying distance, duration, date
  - Detailed coordinate listing

- **`Views/SpotCreatorView.swift`**: Modal form for creating new cache pins
  - Native SwiftUI `Form` with text input fields
  - `PhotosPicker` integration for image selection
  - Converts selected images to `Data` for storage
  - Real-time form validation

- **`GeoCacheApp.swift`**: App entry point
  - Initializes `ModelContainer` for SwiftData persistence
  - Sets up `LocationManager` as state object
  - Configures TabView with Map and Explorer tabs

## Key Features

### 1. **Real-Time Location Tracking**
- Modern async/await API using `CLLocationUpdate.liveUpdates()`
- Automatic camera position updates as user moves
- Trail recording with coordinate streaming

### 2. **Offline-First Data Persistence**
- SwiftData models stored locally with no external backend
- Automatic synchronization between views using `@Query` macro
- External storage for coordinate arrays to optimize performance

### 3. **Modern Concurrency**
- All location operations use async/await
- `@MainActor` annotation for thread-safe UI updates
- Actor isolation for service layer components

### 4. **Rich Map Interactions**
- Custom pin annotations with tap-to-detail
- Trail visualization using `MapPolyline`
- Map style toggling (Standard/Hybrid)
- Dynamic camera positioning

### 5. **Data Visualization**
- Swift Charts integration for trail analytics
- Distance profile charts showing cumulative distance over waypoints
- Visual statistics cards for key metrics

## Concurrency & Threading

All components follow Swift 6 strict concurrency guidelines:
- Location updates streamed via `for try await` loops
- `@MainActor` ensures UI updates on main thread
- Model container access through `modelContext` property

## Permission Handling

The app gracefully handles location permissions:
1. Checks authorization status on init
2. Displays error message if access is denied
3. Provides UI button to request permission when needed
4. Implements delegate callback for authorization changes

## Getting Started

### Prerequisites
- iOS 17+
- Xcode 15+
- Swift 6

### Setup
1. Open `GoMap.xcodeproj` in Xcode
2. Add location permissions to `Info.plist`:
   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>GeoCache needs access to your location to record trails and create map pins.</string>
   <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
   <string>GeoCache needs access to your location for background tracking.</string>
   ```
3. Build and run on simulator or device

### Usage
1. **Map Tab**: View current location, track trails, create cache pins
2. **Explorer Tab**: View saved trails and pins with search/filter
3. **Trail Details**: Analyze trail metrics and view recorded coordinates

## Best Practices Implemented

✅ **Clean Architecture**: Clear separation of Domain, Data, and Presentation layers
✅ **MVVM Pattern**: ViewModels handle business logic, Views are purely presentational
✅ **Dependency Injection**: Dependencies passed through constructors
✅ **Modern APIs**: SwiftUI, SwiftData, async/await, MapKit
✅ **Error Handling**: Graceful error messages and fallback UI states
✅ **Memory Management**: Proper task cancellation and resource cleanup
✅ **Type Safety**: Full Swift typing, no optionals where not needed
✅ **Testability**: Services and ViewModels designed for easy unit testing

## Future Enhancements

- Export trails to GPX format
- Offline map tiles caching
- Trail sharing via URL
- Advanced filtering (date range, distance bounds)
- Statistics dashboard with historical data
- Waypoint markers and notes on trails
- Background location tracking with local notifications

## License

Created for iOS development demonstration.
