import CoreLocation
import MuslimSalatKit

/// Where the device is. Location is never required: search always works.
@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var fixWaiters: [CheckedContinuation<CLLocation?, Never>] = []
    private var permissionWaiters: [CheckedContinuation<Void, Never>] = []
    /// Called when iOS reports a move while "Update while travelling" is on.
    var onTravel: ((DeviceFix) -> Void)?
    private var travelling = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var status: CLAuthorizationStatus { manager.authorizationStatus }
    var isAllowed: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }
    var isRefused: Bool { status == .denied || status == .restricted }

    /// Asks for While Using, and waits for the answer.
    func requestPermission() async -> Bool {
        if status == .notDetermined {
            await withCheckedContinuation { continuation in
                permissionWaiters.append(continuation)
                manager.requestWhenInUseAuthorization()
            }
        }
        return isAllowed
    }

    func currentFix() async -> DeviceFix? {
        guard isAllowed else { return nil }
        let location: CLLocation? = await withCheckedContinuation { continuation in
            fixWaiters.append(continuation)
            if fixWaiters.count == 1 {
                manager.requestLocation()
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(12))
                    self?.deliver(self?.manager.location)
                }
            }
        }
        guard let location else { return nil }
        return await fix(from: location)
    }

    private func fix(from location: CLLocation) async -> DeviceFix {
        let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first
        return DeviceFix(coordinate: Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude),
                         locality: placemark?.locality)
    }

    /// "Update while travelling": iOS wakes the app after a large move. Needs "Always".
    func setTravelUpdates(_ on: Bool) {
        guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
        if on {
            if status == .authorizedWhenInUse || status == .notDetermined { manager.requestAlwaysAuthorization() }
            travelling = true
            manager.startMonitoringSignificantLocationChanges()
        } else if travelling {
            travelling = false
            manager.stopMonitoringSignificantLocationChanges()
        }
    }

    private func deliver(_ location: CLLocation?) {
        let waiters = fixWaiters
        fixWaiters = []
        waiters.forEach { $0.resume(returning: location) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.status != .notDetermined else { return }
            let waiters = self.permissionWaiters
            self.permissionWaiters = []
            waiters.forEach { $0.resume() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            if !self.fixWaiters.isEmpty {
                self.deliver(location)
            } else if self.travelling {
                self.onTravel?(await self.fix(from: location))
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.deliver(nil) }
    }
}
