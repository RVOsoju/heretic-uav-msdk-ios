import Foundation
import DJISDK

// Owns the SDK lifecycle: register -> connect product -> assign delegates on
// the flight controller and the gimbal. Pushed state objects are unpacked
// into plain values by TelemetrySampler immediately; SDK state objects are
// never retained here (the SDK may recycle them between callbacks).
//
// Registration requires the "DJISDKAppKey" entry in Info.plist. After a
// successful registration, startConnectionToProduct() is MANDATORY - without
// it productConnected never fires (verified in DJISDKManager.h).
final class SDKConnectionManager: NSObject {

    private weak var sampler: TelemetrySampler?
    private(set) var statusLine = "chua dang ky SDK"
    private(set) var modelLine = "?"
    private var isReconnecting = false

    /// Called on an SDK delegate thread (unspecified by the docs); the UI
    /// layer hops to the main queue itself.
    var onStatusUpdate: (() -> Void)?

    func start(sampler: TelemetrySampler) {
        self.sampler = sampler
        // CI replaces the placeholder with the real App Key secret; for local
        // builds paste the key into the generated Info.plist.
        let rawKey = Bundle.main.object(forInfoDictionaryKey: "DJISDKAppKey") as? String
        guard let key = rawKey, !key.isEmpty, key != "__DJI_APP_KEY__" else {
            emit("Thieu DJISDKAppKey trong Info.plist")
            return
        }
        emit("dang ky SDK...")
        DJISDKManager.registerApp(with: self)
    }

    private func emit(_ line: String) {
        statusLine = line
        onStatusUpdate?()
    }

    private func scheduleReconnect() {
        guard !isReconnecting else { return }
        isReconnecting = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            guard let self = self else { return }
            self.isReconnecting = false
            if DJISDKManager.product() == nil {
                _ = DJISDKManager.startConnectionToProduct()
            }
        }
    }
}

// MARK: - DJISDKManagerDelegate (registration + product lifecycle)
extension SDKConnectionManager: DJISDKManagerDelegate {

    func appRegisteredWithError(_ error: Error?) {
        if let error = error {
            emit("SDK register error: \(error.localizedDescription)")
            return
        }
        emit("SDK OK -> bat dau ket noi product")
        _ = DJISDKManager.startConnectionToProduct()
    }

    func productConnected(_ product: DJIBaseProduct?) {
        isReconnecting = false
        guard let aircraft = product as? DJIAircraft else {
            modelLine = "?"
            emit("product ket noi khong phai aircraft")
            return
        }
        modelLine = aircraft.model ?? "unknown"
        emit("da ket noi: \(modelLine)")
        if modelLine != DJIAircraftModelNameDJIMini2 {
            emit("canh bao: model khong phai DJI Mini 2")
        }
        guard let fc = aircraft.flightController else {
            emit("chua co flight controller")
            return
        }
        fc.delegate = self
        sampler?.bindCompass(fc.compass)
        aircraft.gimbals?.first?.delegate = self
    }

    func productDisconnected() {
        modelLine = "?"
        emit("mat ket noi product -> dang thu ket noi lai")
        scheduleReconnect()
    }

    func didUpdateDatabaseDownloadProgress(_ progress: Progress) {
        // Safety DB download never blocks telemetry; surfaced for diagnosis.
        emit("tai safety DB: \(Int(progress.fractionCompleted * 100))%")
    }

    func componentConnected(withKey key: String?, andIndex index: Int) {
        // Not needed for the telemetry MVP; implemented to match the sample.
    }

    func componentDisconnected(withKey key: String?, andIndex index: Int) {
        // Not needed for the telemetry MVP; implemented to match the sample.
    }
}

// MARK: - DJIFlightControllerDelegate (state push, ~10 Hz per SDK docs)
extension SDKConnectionManager: DJIFlightControllerDelegate {

    func flightController(_ fc: DJIFlightController, didUpdate state: DJIFlightControllerState) {
        sampler?.updateFlightController(state: state)
    }
}

// MARK: - DJIGimbalDelegate (state push on gimbal movement)
extension SDKConnectionManager: DJIGimbalDelegate {

    func gimbal(_ gimbal: DJIGimbal, didUpdate state: DJIGimbalState) {
        sampler?.updateGimbal(state: state)
    }
}
