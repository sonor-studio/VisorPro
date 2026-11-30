import Foundation
import Combine

class DisplaySettingsManager: NSObject, ObservableObject {
    static let shared = DisplaySettingsManager()

    @Published var isDarkMode: Bool = false
    @Published var isNightShiftEnabled: Bool = false
    @Published var isTrueToneEnabled: Bool = false
    @Published var isTrueToneSupported: Bool = true

    private var blClientObj: NSObject?
    private var ttClientObj: NSObject?

    override init() {
        super.init()
        let bundle = Bundle(path: "/System/Library/PrivateFrameworks/CoreBrightness.framework")
        bundle?.load()

        if let blClientClass = NSClassFromString("CBBlueLightClient") as? NSObject.Type {
            blClientObj = blClientClass.init()
        }

        if let ttClientClass = NSClassFromString("CBTrueToneClient") as? NSObject.Type {
            ttClientObj = ttClientClass.init()
        }

        DistributedNotificationCenter.default().addObserver(self, selector: #selector(themeChanged), name: NSNotification.Name("AppleInterfaceThemeChangedNotification"), object: nil)

        fetchStatuses()
    }

    @objc private func themeChanged() {
        DispatchQueue.main.async {
            self.fetchStatuses()
        }
    }

    func fetchStatuses() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let interfaceStyle = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") ?? "Light"
            let dark = (interfaceStyle == "Dark")

            // 1. Fetch Night Shift Status using Apple's built-in diag tool on background queue
            var nsEnabled = false
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/libexec/corebrightnessdiag")
            process.arguments = ["nightshift"]
            let pipe = Pipe()
            process.standardOutput = pipe
            do {
                try process.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    let lines = output.components(separatedBy: .newlines)
                    for line in lines {
                        let trimmed = line.trimmingCharacters(in: .whitespaces)
                        if trimmed == "BlueReductionEnabled = 1;" {
                            nsEnabled = true
                            break
                        } else if trimmed == "BlueReductionEnabled = 0;" {
                            nsEnabled = false
                            break
                        }
                    }
                }
            } catch {
            }

            // 2. Fetch True Tone Status via safe KVC (avoids perform(Selector) returning primitive BOOL as Unmanaged object)
            var ttEnabled = false
            var ttSupported = false
            if let client = self.ttClientObj {
                if let suppNum = client.value(forKey: "supported") as? NSNumber {
                    ttSupported = suppNum.boolValue
                } else {
                    ttSupported = true
                }
                if let enNum = client.value(forKey: "enabled") as? NSNumber {
                    ttEnabled = enNum.boolValue
                }
            }

            DispatchQueue.main.async {
                self.isDarkMode = dark
                OverlayStateRelay.shared.isDarkMode = dark
                self.isNightShiftEnabled = nsEnabled
                self.isTrueToneEnabled = ttEnabled
                self.isTrueToneSupported = ttSupported
            }
        }
    }

    func toggleDarkMode() {
        ThemeObserver.ignoreNextChange = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let source = "tell application \"System Events\" to tell appearance preferences to set dark mode to not dark mode"
            var error: NSDictionary?
            if let script = NSAppleScript(source: source) {
                _ = script.executeAndReturnError(&error)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self?.fetchStatuses()
                PermissionManager.shared.refresh()
            }
        }
    }

    func toggleNightShift() {
        let newState = !isNightShiftEnabled
        // Enforcing KVC unboxes Bool properly instead of passing NSNumber pointer via perform(Selector).
        blClientObj?.setValue(newState, forKey: "enabled")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.fetchStatuses()
        }
    }

    func toggleTrueTone() {
        let newState = !isTrueToneEnabled
        ttClientObj?.setValue(newState, forKey: "enabled")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.fetchStatuses()
        }
    }
}
