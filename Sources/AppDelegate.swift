import UIKit

// Entry point follows the official MSDK sample: @UIApplicationMain, programmatic
// window, no storyboard. Owns the three modules and wires them together so the
// whole data flow stays readable in one place.
@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    private let connectionManager = SDKConnectionManager()
    private let sampler = TelemetrySampler()
    private let sender = UdpTelemetrySender()

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions:
                         [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let statusVC = StatusViewController()
        statusVC.configure(connectionManager: connectionManager,
                           sampler: sampler,
                           sender: sender)
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = statusVC
        window.makeKeyAndVisible()
        self.window = window

        // Load the laptop IP typed by the user before the first packet goes out.
        sender.hostIP = UserDefaults.standard.string(forKey: "laptopIP") ?? ""

        connectionManager.start(sampler: sampler)
        sampler.start()
        return true
    }

    // iOS suspends the app in background -> stop sampling and sending. The
    // laptop feed marks the node stale after 5 s without packets and the HUD
    // falls back on its own; nothing crashes here.
    func applicationDidEnterBackground(_ application: UIApplication) {
        sampler.stop()
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        sampler.start()
    }
}