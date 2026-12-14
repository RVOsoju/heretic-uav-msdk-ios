import UIKit

// Single status screen: SDK state, newest telemetry values, send counter and
// the laptop IP field. Built programmatically (no storyboard), one vertical
// stack. SDK callbacks arrive on an unspecified thread, so every refresh is
// hopped to the main queue.
final class StatusViewController: UIViewController {

    private let sdkLabel = StatusViewController.makeInfoLabel()
    private let modelLabel = StatusViewController.makeInfoLabel()
    private let gpsLabel = StatusViewController.makeInfoLabel()
    private let dataLabel = StatusViewController.makeInfoLabel()
    private let sendLabel = StatusViewController.makeInfoLabel()
    private let ipField = UITextField()
    private let noteLabel = StatusViewController.makeInfoLabel()

    private weak var connectionManager: SDKConnectionManager?
    private weak var sender: UdpTelemetrySender?
    private var last: UavTelemetry?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        ipField.placeholder = "IP laptop (vd 192.168.1.10)"
        ipField.keyboardType = .numbersAndPunctuation
        ipField.autocorrectionType = .no
        ipField.borderStyle = .roundedRect
        ipField.text = UserDefaults.standard.string(forKey: "laptopIP")
        ipField.addTarget(self, action: #selector(ipChanged), for: .editingChanged)
        ipField.delegate = self

        noteLabel.text = "Ghi chu: app tam dung gui telemetry khi chuyen sang background."
        noteLabel.textColor = .secondaryLabel
        noteLabel.font = .preferredFont(forTextStyle: .caption1)
        noteLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [sdkLabel, modelLabel, gpsLabel,
                                                   dataLabel, sendLabel, ipField, noteLabel])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    // Called once from AppDelegate before the SDK connection starts.
    func configure(connectionManager: SDKConnectionManager,
                   sampler: TelemetrySampler,
                   sender: UdpTelemetrySender) {
        self.connectionManager = connectionManager
        self.sender = sender

        connectionManager.onStatusUpdate = { [weak self] in
            DispatchQueue.main.async { self?.refresh() }
        }
        sampler.onSample = { [weak self] t in
            guard let self = self else { return }
            self.last = t
            self.sender?.send(t)
            self.refresh()
        }
        refresh()
    }

    @objc private func ipChanged() {
        let value = ipField.text ?? ""
        UserDefaults.standard.set(value, forKey: "laptopIP")
        sender?.hostIP = value.trimmingCharacters(in: .whitespaces)
    }

    private func refresh() {
        sdkLabel.text = "SDK: \(connectionManager?.statusLine ?? "-")"
        modelLabel.text = "Model: \(connectionManager?.modelLine ?? "-")"
        guard let t = last else {
            gpsLabel.text = "GPS: chua co du lieu"
            dataLabel.text = "lat/lon/alt/hdg/pitch: -"
            sendLabel.text = "Gui: 0 packet"
            return
        }
        gpsLabel.text = t.hasFix
            ? "GPS: CO fix | sat: \(t.satellites)"
            : "GPS: CHUA CO fix (khong gui)"
        var sendText = "Gui: \(sender?.packetsSent ?? 0) packet"
        if let err = sender?.lastError, !err.isEmpty {
            sendText += " | loi: \(err)"
        }
        sendLabel.text = sendText
        dataLabel.text = format(telemetry: t)
    }

    private func format(telemetry t: UavTelemetry) -> String {
        func num(_ v: Double?, _ fmt: String) -> String {
            v.map { String(format: fmt, $0) } ?? "-"
        }
        return "lat \(num(t.lat, "%.5f"))  lon \(num(t.lon, "%.5f"))\n"
            + "alt \(num(t.alt, "%.1f")) m   hdg \(num(t.hdg, "%.1f"))\n"
            + "pitch \(num(t.pitch, "%.1f"))"
    }

    private static func makeInfoLabel() -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0
        return label
    }
}

extension StatusViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}