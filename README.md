# GeoCache (GoMap)

GeoCache is a local-first iOS app for saving map pins and recording GPS trails. It is built with SwiftUI, SwiftData, MapKit, Charts, and modern CoreLocation APIs.

## Highlights

- Offline-first: all app data is stored locally with SwiftData.
- Trail recording with live location updates.
- Pin creation with notes and optional photo attachment.
- Dashboard for browsing and searching trails and pins.
- Trail detail screen with map snapshot and distance chart.

## Tech Stack

- iOS 17+
- SwiftUI
- SwiftData
- MapKit
- CoreLocation (`CLLocationUpdate.liveUpdates()`)
- Swift Charts

## Architecture

This project follows a Clean Architecture style mixed with MVVM:

- Domain layer: SwiftData models (`CachePin`, `Trail`)
- Data layer: services and hardware integration (`LocationManager`)
- Presentation layer: `ViewModel`s + SwiftUI `View`s

## Project Structure

```text
GoMap/
├── Models/
│   ├── CachePin.swift
│   └── Trail.swift
├── Services/
│   └── LocationManager.swift
├── ViewModels/
│   ├── ExplorerViewModel.swift
│   └── MapViewModel.swift
├── Views/
│   ├── ExplorerDashboardView.swift
│   ├── HistoryDetailView.swift
│   ├── MapHubView.swift
│   └── SpotCreatorView.swift
├── GoMapApp.swift
└── ContentView.swift
```

## Run The App

1. Open `GoMap.xcodeproj` in Xcode.
2. Select an iOS 17+ simulator or physical device.
3. Build and run.

## Required Permissions

Ensure the app target includes these Info.plist keys:

- `NSLocationWhenInUseUsageDescription`
- `NSPhotoLibraryUsageDescription` (for `PhotosPicker` flows)

Recommended location usage message:

`GeoCache needs your location to track trails and create pins on the map.`

## Preview Notes

Xcode Canvas does not provide real GPS streams. If a preview calls location tracking APIs directly, it can fail.

Recommended approach:

- Use mock location behavior in previews.
- Keep in-memory SwiftData preview containers using `ModelConfiguration(isStoredInMemoryOnly: true)`.

## Data Model Summary

- `CachePin`: id, title, notes, latitude, longitude, createdAt, imageData
- `Trail`: id, title, date, duration, coordinatesData (+ decoded coordinates helper)

## Testing Checklist

- Grant location permission and start/stop trail tracking.
- Create a pin with and without an image.
- Verify saved data appears in dashboard lists.
- Validate delete actions from explorer lists.
- Open trail detail and verify map/chart rendering.

## Future Improvements

- GPX export/import
- Background trail tracking
- iCloud sync (optional)
- More detailed analytics (speed/elevation)

## License

Add your preferred license here.
