import Foundation
import CoreLocation
import DJISDK

// One normalized telemetry snapshot. Units match the UDP contract consumed by
// the laptop side: lat/lon degrees, alt meters (barometric, relative to the
// takeoff point), hdg degrees [-180, 180] with 0 = north, pitch degrees with
// 0 = gimbal level.
struct UavTelemetry {
    var lat: Double?
    var lon: Double?
    var alt: Double?
    var hdg: Double?
    var pitch: Double?
    var satellites: Int = 0

    // Packets are only sent with a valid GPS fix; losing the fix stops
    // sending and the laptop feed goes stale after 5 s (its HUD then falls
    // back to nominal values). That is the designed behavior.
    var hasFix: Bool { lat != nil && lon != nil }
}

// Caches the newest values from the two SDK delegates (flight controller
// ~10 Hz, gimbal on movement), samples them at a fixed rate and hands plain
// values to observers. Only values read inside callbacks are kept - SDK
// state objects are never retained. All cache fields are guarded by a lock
// because delegate callbacks arrive on an unspecified thread.
final class TelemetrySampler {

    // MSDK gimbal pitch sign is NOT documented (0 = level, "relative to the
    // aircraft"). The laptop-side convention is 0 = level, negative = tilted
    // down. If a field test shows MSDK reporting positive values when the
    // gimbal tilts down, set this to -1.0 - nothing else changes.
    static let pitchSign: Double = 1.0

    private let lock = NSLock()
    private var lat: Double?
    private var lon: Double?
    private var alt: Double?
    private var satellites = 0
    private var pitch: Double?
    private weak var compass: DJICompass?
    private var timer: Timer?

    /// Fired on the main run loop with every sampled snapshot.
    var onSample: ((UavTelemetry) -> Void)?

    func bindCompass(_ c: DJICompass?) {
        lock.lock(); compass = c; lock.unlock()
    }

    // Called from an SDK delegate thread.
    func updateFlightController(state: DJIFlightControllerState) {
        lock.lock()
        if let loc = state.aircraftLocation {
            let coord = loc.coordinate
            if CLLocationCoordinate2DIsValid(coord) {
                lat = coord.latitude
                lon = coord.longitude
            } else {
                lat = nil
                lon = nil
            }
        } else {
            lat = nil
            lon = nil
        }
        // Barometric altitude relative to the takeoff point, in meters.
        alt = state.altitude.isFinite ? state.altitude : nil
        satellites = Int(state.satelliteCount)
        lock.unlock()
    }

    func updateGimbal(state: DJIGimbalState) {
        let p = Double(state.attitudeInDegrees.pitch)
        lock.lock()
        pitch = p.isFinite ? p * Self.pitchSign : nil
        lock.unlock()
    }

    // 3 Hz - inside the 2-5 Hz range of the laptop-side UDP contract.
    func start(interval: Double = 1.0 / 3.0) {
        stop()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) {
            [weak self] _ in self?.tick()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        lock.lock()
        var snapshot = UavTelemetry(lat: lat, lon: lon, alt: alt,
                                    pitch: pitch, satellites: satellites)
        let cmp = compass
        lock.unlock()
        if let cmp = cmp, !cmp.hasError, !cmp.isCalibrating {
            // Raw [-180, 180]; the laptop normalizes with hdg % 360 itself.
            snapshot.hdg = cmp.heading
        }
        onSample?(snapshot)
    }
}