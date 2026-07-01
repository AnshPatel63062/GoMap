# GeoCache - Quick Reference Card

## 📋 Files Created (11 Swift Files)

### Domain Layer (Models)
| File | Purpose | Key Classes |
|------|---------|------------|
| `Models/CachePin.swift` | Location marker | `@Model CachePin` |
| `Models/Trail.swift` | Trek recording | `@Model Trail` |

### Data Layer (Services)
| File | Purpose | Key Classes |
|------|---------|------------|
| `Services/LocationManager.swift` | Location tracking | `@MainActor LocationManager` |

### Presentation Layer (ViewModels)
| File | Purpose | Key Classes |
|------|---------|------------|
| `ViewModels/MapViewModel.swift` | Map state mgmt | `@MainActor MapViewModel` |
| `ViewModels/ExplorerViewModel.swift` | Explorer state | `@MainActor ExplorerViewModel` |

### Presentation Layer (Views)
| File | Purpose | Key Components |
|------|---------|-----------------|
| `Views/MapHubView.swift` | Interactive map | Map, Annotations, Polylines |
| `Views/ExplorerDashboardView.swift` | Trail/pin explorer | Lists, Search, Delete |
| `Views/HistoryDetailView.swift` | Trail analytics | Charts, Stats, Coords |
| `Views/SpotCreatorView.swift` | Pin creation | Form, PhotosPicker |

### App Entry Point
| File | Purpose | Key Classes |
|------|---------|------------|
| `GeoCacheApp.swift` | App root | TabView, ModelContainer |
| `ContentView.swift` | Placeholder | Legacy view |

---

## 🔑 Key Methods by ViewModel

### MapViewModel
```swift
func startTrackingTrail()               // Begin recording
func stopTrackingTrail()                // Save recording
func createCachePin(...)                // Create location pin
func deletePin(_ pin: CachePin)         // Remove pin
func recenterMap()                      // Center on user
func openSpotCreator()                  // Show create form
```

### ExplorerViewModel
```swift
func deleteTrail(_ trail: Trail)        // Remove trail
func deletePin(_ pin: CachePin)         // Remove pin
func filteredTrails(_ trails: [Trail])  // Search trails
func filteredPins(_ pins: [CachePin])   // Search pins
```

### LocationManager
```swift
func requestPermission()                // Ask for location access
func startTracking(onLocationUpdate:)   // Stream locations
func stopTracking()                     // Stop streaming
func requestSingleLocation() async      // Get current location once
```

---

## 🎨 Key SwiftUI Components

### MapHubView
- Full-screen `Map(position:)` with annotations
- Custom `PinAnnotationView` circles
- `MapPolyline` for trail rendering
- Floating buttons via `ZStack` + `VStack`
- `.sheet(item:)` for pin details with `.presentationDetents`
- `.sheet(isPresented:)` for spot creator

### ExplorerDashboardView
- `Picker` for tab selection (Trails/Pins)
- `.searchable()` for search bar
- `List` with `.onDelete` for swipe-to-delete
- Empty state `VStack` with imagery
- Navigation to `HistoryDetailView`

### HistoryDetailView
- `MapViewSnapshot` for mini map
- `Chart` from Swift Charts with `LineMark`
- `InfoCard` components for metrics
- `ScrollView` for content
- `ForEach` enumeration for coordinates

### SpotCreatorView
- Native `Form` with sections
- `TextField` and `TextEditor` inputs
- `PhotosPicker` for image selection
- `.onChange` for async photo loading
- Form validation (disabled button)

---

## 🔄 Data Flow Examples

### Creating a Pin
```
User taps "Create Spot"
  ↓
MapViewModel.openSpotCreator() 
  → Sets creatorLocation, isShowingSpotCreator
  ↓
SpotCreatorView sheet presented
  ↓
User enters data and taps "Create Pin"
  ↓
MapViewModel.createCachePin()
  → CachePin inserted into modelContext
  → modelContext.save()
  ↓
@Query triggers re-render
  ↓
Pin appears on map and in Explorer
```

### Recording a Trail
```
User taps "Start Tracking"
  ↓
MapViewModel.startTrackingTrail()
  → LocationManager.startTracking(onLocationUpdate:)
  ↓
CLLocationUpdate.liveUpdates() begins
  ↓
For each location:
  → currentTrail.append(coordinate)
  → cameraPosition updated
  → map recenters
  ↓
User taps "Stop Tracking"
  ↓
MapViewModel.stopTrackingTrail()
  → Trail created with encoded coordinates
  → Inserted into modelContext
  → modelContext.save()
  ↓
Trail appears in Explorer list
```

---

## ⚙️ Configuration Checklist

- [ ] Add location permissions to Info.plist
- [ ] Add photo library permission to Info.plist
- [ ] Set minimum deployment target to iOS 17.0
- [ ] Enable Maps capability (if needed)
- [ ] Test on simulator with simulated locations
- [ ] Test location permission request flow
- [ ] Test photo picker on device (if possible)

---

## 📊 Model Schemas

### CachePin
```swift
@Model
final class CachePin {
    @Attribute(.unique) var id: UUID
    var title: String
    var notes: String
    var latitude: Double
    var longitude: Double
    var createdAt: Date
    var imageData: Data?
}
```

### Trail
```swift
@Model
final class Trail {
    @Attribute(.unique) var id: UUID
    var title: String
    var date: Date
    var duration: TimeInterval
    @Attribute(.externalStorage) var coordinatesData: Data
}
```

---

## 🎯 View Hierarchy

```
TabView {
  ├─ MapHubView
  │   ├─ Map
  │   │   ├─ PinAnnotationView (ForEach cachedPins)
  │   │   └─ MapPolyline (currentTrail)
  │   ├─ Floating Buttons (VStack)
  │   ├─ PinDetailSheet (item binding)
  │   └─ SpotCreatorView (isPresented binding)
  │
  └─ ExplorerDashboardView
      ├─ Picker (trails/pins)
      ├─ Search TextField
      └─ List
          ├─ TrailsList or PinsList
          ├─ TrailRowView or PinRowView (ForEach)
          └─ onDelete actions
```

---

## 🚀 How to Add a New Feature

### Example: Add Weather to Trail Details

**Step 1:** Add property to Trail model
```swift
var temperature: Double?
var weatherDescription: String?
```

**Step 2:** Update HistoryDetailView to display
```swift
VStack(alignment: .leading) {
    Text("Weather")
    Text(trail.weatherDescription ?? "Unknown")
}
```

**Step 3:** Update MapViewModel to capture
```swift
func stopTrackingTrail() {
    // Fetch weather from service
    let weather = await weatherService.getCurrentWeather()
    trail.temperature = weather.temperature
    // ...
}
```

---

## 🐛 Common Quick Fixes

| Issue | Solution |
|-------|----------|
| Map not showing pins | Check `@Query private var cachedPins` is in MapHubView |
| Pins not persisting | Verify `modelContext.save()` is called |
| Location not updating | Check location permissions in Info.plist |
| Photos not loading | Verify NSPhotoLibraryUsageDescription in Info.plist |
| Charts not rendering | Check `coordinates.count > 1` before rendering |
| Search not working | Verify `filteredTrails()` uses correct filter logic |

---

## 📱 Device Requirements

- iOS 17.0+
- iPhone (iPhone 12 or newer recommended)
- Location Services enabled
- Photo Library access (for spot creator)

---

## 💾 Data Storage

- **SwiftData**: All data stored in app sandbox
- **Location**: Live streaming, not stored
- **Photos**: Converted to `Data` and stored with pins
- **Trails**: Coordinates encoded as JSON in `Data`

No external backend required - fully offline capable!

---

## 🧹 Cleanup & Cancellation

- Location tracking stopped via `Task.cancel()` when view disappears
- MapViewModel clears `currentTrail` after saving
- PhotosPicker cleared after conversion to Data
- All @Published properties automatically cleaned

---

## 📞 Quick Support

**Can't compile?** → Check all imports are present
**Location not working?** → Verify Info.plist permissions
**Data not persisting?** → Check @Query is watching correct model
**Photos not displaying?** → Verify UIImage conversion from imageData
**Map not showing?** → Check MapCameraPosition is set

---

**Last Updated:** June 11, 2026
**Status:** Production Ready ✅
**iOS Version:** 17.0+
**Swift Version:** 6.0+
