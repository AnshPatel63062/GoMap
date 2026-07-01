# GeoCache Configuration & Setup Guide

## Step 1: Update Info.plist with Location Permissions

Add the following keys to your `Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>GeoCache needs access to your location to record trails and create map pins.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>GeoCache needs access to your location for background tracking.</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>GeoCache needs access to your photo library to attach images to location pins.</string>
```

Or in Xcode:
1. Select the project in Xcode
2. Go to Info tab
3. Add these keys under "Custom iOS Target Properties"

## Step 2: Enable Required Capabilities

In Xcode:
1. Select the project target
2. Go to Signing & Capabilities
3. Ensure "Maps" is available (usually enabled by default)

## Step 3: Deployment Target

Ensure minimum deployment target is **iOS 17.0** or later:
1. Select Project → Target
2. General tab → Minimum Deployments set to 17.0

## Step 4: Testing on Simulator

To test location features on the simulator:
1. Run the app on any iOS 17+ simulator
2. Go to Features menu → Location → Custom Location
3. Enter sample coordinates
4. The LocationManager will receive the location updates

### Sample Test Coordinates:
- San Francisco: 37.7749, -122.4194
- New York: 40.7128, -74.0060
- London: 51.5074, -0.1278

## Step 5: Verify SwiftData Integration

The SwiftData models are automatically integrated via `ModelContainer`:
- `CachePin` model handles location markers
- `Trail` model handles recorded paths
- Data persists in app's document directory automatically

No additional setup needed - the `GeoCacheApp.swift` handles initialization.

## Architecture Quick Reference

### Data Flow: Map Creation
```
User taps "Create Spot" button
    ↓
MapViewModel.openSpotCreator()
    ↓
SpotCreatorView presented
    ↓
User fills form + selects photo
    ↓
viewModel.createCachePin() called
    ↓
CachePin inserted into modelContext
    ↓
Changes automatically sync via @Query
```

### Data Flow: Trail Recording
```
User taps "Start Tracking"
    ↓
MapViewModel.startTrackingTrail()
    ↓
LocationManager.startTracking() begins streaming
    ↓
CLLocationUpdate.liveUpdates() fires continuously
    ↓
MapViewModel.currentTrail appends coordinates
    ↓
Map recenters on each location update
    ↓
User taps "Stop Tracking"
    ↓
Trail object created and saved to SwiftData
```

### Data Flow: Viewing Saved Items
```
User navigates to Explorer tab
    ↓
ExplorerDashboardView initializes with @Query
    ↓
@Query automatically fetches all Trail/CachePin objects
    ↓
List rendered with filtering based on searchText
    ↓
User swipes to delete
    ↓
ExplorerViewModel.deleteTrail/deletePin() calls modelContext.delete()
    ↓
Changes propagate to all views immediately
```

## Common Issues & Solutions

### Issue: Location permission dialog not appearing
**Solution**: 
- Ensure Location Services enabled on simulator
- Check Info.plist has proper keys
- Call `locationManager.requestPermission()` in MapHubView.onAppear

### Issue: Photos not loading from PhotosPicker
**Solution**:
- Check NSPhotoLibraryUsageDescription in Info.plist
- Verify PhotosUI import is present
- Test on physical device or with Photo Library simulator support

### Issue: Trail coordinates not persisting
**Solution**:
- Verify `Trail.updateCoordinates()` is called
- Check `modelContext.save()` completes without errors
- Ensure `@Query` is watching correct model type

### Issue: Map not showing pins
**Solution**:
- Verify `@Query private var cachedPins: [CachePin]` is in MapHubView
- Check MapAnnotation coordinates are valid
- Ensure map permissions are granted

## Performance Optimization Tips

1. **Coordinate Streaming**: Uses distance filter (5 meters) to reduce updates
2. **Image Storage**: Photos stored as Data (external storage) to keep model lean
3. **Query Filtering**: Search filtering done in-memory (acceptable for typical usage)
4. **Chart Rendering**: Charts only render if coordinates.count > 1

## Debugging Tips

### Print Location Updates:
```swift
// Add to LocationManager.startTracking()
print("📍 Location: \(coordinate.latitude), \(coordinate.longitude)")
```

### Print SwiftData Operations:
```swift
// Add to MapViewModel methods
print("💾 Creating pin: \(title)")
print("🗑️ Deleting pin: \(pin.title)")
```

### View Published Changes:
```swift
// Add to any ViewModel
.onReceive(viewModel.objectWillChange) {
    print("🔄 ViewModel updated")
}
```

## Testing Checklist

- [ ] App launches without crashes
- [ ] Location permission request appears
- [ ] Current location shows on map
- [ ] Can create a cache pin
- [ ] Photo picker works and image displays
- [ ] Can start/stop trail tracking
- [ ] Trail appears as polyline on map
- [ ] Can navigate to Explorer tab
- [ ] Can search trails and pins
- [ ] Can delete items via swipe
- [ ] Can view trail details with charts
- [ ] All views load in preview

## Production Readiness

✅ **Crash-safe**: Error handling for all external APIs
✅ **Memory-efficient**: Proper task cancellation and cleanup
✅ **Data-safe**: All writes to SwiftData atomic
✅ **UI-responsive**: Main thread safety with @MainActor
✅ **Battery-efficient**: Reasonable location update frequency (5m filter)
✅ **Privacy-compliant**: Explicit permission requests
✅ **Testable**: All logic in ViewModels, easily mockable

## References

- [Apple SwiftUI Documentation](https://developer.apple.com/tutorials/swiftui)
- [SwiftData Documentation](https://developer.apple.com/xcode/swiftdata/)
- [MapKit Documentation](https://developer.apple.com/documentation/mapkit)
- [Core Location Documentation](https://developer.apple.com/documentation/corelocation)
- [Swift Concurrency](https://developer.apple.com/documentation/swift/concurrency)

---

**Ready to build?** Follow the steps above and test on your simulator or device!
