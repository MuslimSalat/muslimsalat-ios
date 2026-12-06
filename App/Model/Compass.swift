import CoreLocation
import CoreMotion
import Observation
import UIKit
import MuslimSalatKit

/// True-north heading while the Qibla is on screen.
@MainActor @Observable
final class Compass: NSObject, CLLocationManagerDelegate {
    /// Degrees from true north, unwrapped so the dial never spins the long way round. nil without a compass.
    private(set) var heading: Double?
    /// The compass is not sure: show how to calibrate.
    private(set) var unsure = false
    private(set) var flat = true
    private(set) var here: Coordinate?
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private var users = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.headingFilter = 1
        #if DEBUG
        if let text = ProcessInfo.processInfo.environment["MS_HEADING"], let value = Double(text) {
            heading = value
            unsure = ProcessInfo.processInfo.environment["MS_UNSURE"] != nil
        }
        #endif
    }

    func start() {
        users += 1
        guard users == 1 else { return }
        let allowed = manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways
        // True north needs to know roughly where we are.
        guard allowed, CLLocationManager.headingAvailable() else { return }
        manager.headingOrientation = orientation
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 0.5
            motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
                guard let gravity = data?.gravity else { return }
                MainActor.assumeIsolated { self?.flat = abs(gravity.z) > 0.75 }
            }
        }
    }

    func stop() {
        users = max(0, users - 1)
        guard users == 0 else { return }
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
        motion.stopDeviceMotionUpdates()
    }

    private var orientation: CLDeviceOrientation {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        switch scene?.interfaceOrientation {
        case .landscapeLeft: return .landscapeRight
        case .landscapeRight: return .landscapeLeft
        case .portraitUpsideDown: return .portraitUpsideDown
        default: return .portrait
        }
    }

    private func take(_ trueHeading: Double, accuracy: Double) {
        guard trueHeading >= 0 else { return }
        manager.headingOrientation = orientation
        if let old = heading {
            heading = old + Qibla.turn(heading: Qibla.normalised(old), qibla: trueHeading)
        } else {
            heading = trueHeading
        }
        unsure = accuracy < 0 || accuracy > 20
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading, accuracy = newHeading.headingAccuracy
        Task { @MainActor in self.take(value, accuracy: accuracy) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in self.here = Coordinate(latitude: c.latitude, longitude: c.longitude) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { false }
}
