import Foundation

// Fire-and-forget UDP JSON to <laptop-ip>:8888. Lost packets are acceptable:
// the laptop feed marks the node stale after 5 s and the HUD falls back to
// nominal values on its own - no retry, no reconnect logic. Only dotted-quad
// IPv4 is accepted; anything else is reported as a local error (never a
// crash).
final class UdpTelemetrySender {

    static let port: UInt16 = 8888

    /// Set by the UI from UserDefaults; validated on every send.
    var hostIP = ""
    private(set) var packetsSent = 0
    private(set) var lastError: String?

    private var socketFD: Int32 = -1

    func send(_ telemetry: UavTelemetry) {
        // No fix -> no packet. The laptop feed goes stale after 5 s and its
        // HUD switches to the fallback path; that is the designed behavior.
        guard telemetry.hasFix else { return }
        guard let data = try? JSONSerialization.data(withJSONObject: buildJSON(telemetry)) else {
            lastError = "json encode loi"
            return
        }
        guard ensureSocket() else { return }

        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = Self.port.bigEndian
        guard inet_pton(AF_INET, hostIP, &addr.sin_addr) == 1 else {
            lastError = hostIP.isEmpty ? "chua nhap IP laptop" : "IP khong hop le: \(hostIP)"
            return
        }

        let sent = withUnsafePointer(to: &addr) { addrPtr in
            addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                data.withUnsafeBytes { raw in
                    sendto(socketFD, raw.baseAddress, data.count, 0, sockPtr,
                           socklen_t(MemoryLayout<sockaddr_in>.stride))
                }
            }
        }
        if sent == data.count {
            packetsSent += 1
            lastError = nil
        } else {
            lastError = "sendto: \(String(cString: strerror(errno)))"
        }
    }

    private func buildJSON(_ t: UavTelemetry) -> [String: Any] {
        // Every field that has a value goes into EVERY packet: the laptop
        // feed keeps the last non-empty extras dict, so omitting a field
        // would silently reuse a value older than the 5 s staleness window.
        var json: [String: Any] = ["id": "uav"]
        if let v = t.lat { json["lat"] = v }
        if let v = t.lon { json["lon"] = v }
        if let v = t.alt { json["alt"] = v }
        if let v = t.hdg { json["hdg"] = v }
        if let v = t.pitch { json["pitch"] = v }
        return json
    }

    private func ensureSocket() -> Bool {
        if socketFD >= 0 { return true }
        socketFD = socket(AF_INET, SOCK_DGRAM, 0)
        if socketFD < 0 {
            lastError = "socket(): \(String(cString: strerror(errno)))"
        }
        return socketFD >= 0
    }
}