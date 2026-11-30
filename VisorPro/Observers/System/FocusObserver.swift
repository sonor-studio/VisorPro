import Foundation
import AppKit

class FocusObserver {
    private weak var manager: MediaKeyManager?
    private var timer: Timer?
    private let pollQueue = DispatchQueue(label: "com.visorpro.focus-poll", qos: .userInitiated)

    var lastFocusActive: Bool = false
    var lastModeName: String = "Focus"
    var lastFocusColorName: String = "systemIndigoColor"
    var lastFocusSymbol: String = "moon.fill"
    var lastFocusDetails: MediaKeyManager.ActiveFocusDetails?

    var lastSeenSize: UInt64? = nil
    var baselineOffSize: UInt64? = nil
    var baselineOnSize: UInt64? = nil

    private var folderWatcherSource: DispatchSourceFileSystemObject?
    private var folderWatcherFd: Int32 = -1

    private var isInitialLoad: Bool = true
    private var isSleeping: Bool = false
    private var isWakeGracePeriod: Bool = false
    private var lastNativeBannerSyncTime: Date = Date.distantPast
    private var lastDetailedMode: Bool? = nil

    private let dbPath = NSString(string: "~/Library/DoNotDisturb/DB").expandingTildeInPath
    var assertionsPath: String { return dbPath + "/Assertions.json" }
    var configPath: String { return dbPath + "/ModeConfigurations.json" }

    struct ModeConfig {
        let name: String
        let colorName: String
        let symbol: String
    }

    // Cache for mode configs (Identifier -> ModeConfig)
    var modeConfigsCache: [String: ModeConfig] = [:]
    var modeConfigsByName: [String: ModeConfig] = [:]

    init(manager: MediaKeyManager) {
        self.manager = manager

        let wsCenter = NSWorkspace.shared.notificationCenter
        wsCenter.addObserver(self, selector: #selector(systemWillSleep), name: NSWorkspace.willSleepNotification, object: nil)
        wsCenter.addObserver(self, selector: #selector(systemDidWake), name: NSWorkspace.didWakeNotification, object: nil)

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.isInitialLoad = false
        }

        loadModeConfigurations()
        startObserving()
    }

    deinit {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        timer?.invalidate()
        timer = nil
        closeFolderWatcher()
    }

    @objc private func systemWillSleep() {
        pollQueue.async { [weak self] in
            guard let self = self else { return }
            self.isSleeping = true
            DispatchQueue.main.async { [weak self] in
                self?.timer?.invalidate()
                self?.timer = nil
                self?.manager?.cancelFocusReminderTimerForSleep()
            }
            self.closeFolderWatcher()
        }
    }

    @objc private func systemDidWake() {
        pollQueue.async { [weak self] in
            guard let self = self else { return }
            self.isSleeping = false
            self.isWakeGracePeriod = true

            // Re-sync state silently after waking to absorb any iCloud changes made on other devices
            let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
            self.lastDetailedMode = isDetailed

            let isActive: Bool
            let finalName: String
            let finalColor: String
            let finalSymbol: String
            let details: MediaKeyManager.ActiveFocusDetails?

            if isDetailed && self.canReadAssertionsFile() {
                let status = self.getDetailedFocusStatus()
                isActive = status.isActive
                finalName = status.modeName
                finalColor = status.colorName
                finalSymbol = status.symbol
                details = status.details
            } else {
                let status = self.getStandardFocusStatus()
                isActive = status.isActive
                finalName = "Focus"
                finalColor = "systemIndigoColor"
                finalSymbol = "moon.fill"
                details = nil
            }

            self.lastFocusActive = isActive
            self.lastModeName = finalName
            self.lastFocusColorName = finalColor
            self.lastFocusSymbol = finalSymbol
            self.lastFocusDetails = details

            DispatchQueue.main.async { [weak self] in
                self?.manager?.silentlyUpdateFocusState(isActive: isActive, modeName: finalName, colorName: finalColor, symbol: finalSymbol, details: details)
                if !isDetailed {
                    self?.manager?.activeFocusDetails = nil
                    self?.manager?.lastEndedFocusDetails = nil
                }
            }

            if let currentSize = self.getAssertionsSize() {
                // Re-baseline file size after wake so iCloud sync delta isn't mistaken for a manual toggle
                self.lastSeenSize = currentSize
                if !self.lastFocusActive {
                    self.baselineOffSize = currentSize
                }
            }

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.setupFolderWatcher()
                self.timer?.invalidate()
                self.timer = Timer.scheduledTimerInCommonModes(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
                    self?.pollQueue.async {
                        self?.pollFocusStatus()
                    }
                }

                // Allow 6 seconds grace period before accepting live user changes or scheduling reminders
                DispatchQueue.main.asyncAfter(deadline: .now() + 6.0) { [weak self] in
                    self?.isWakeGracePeriod = false
                    self?.manager?.scheduleFocusReminderAfterWake()
                }
            }
        }
    }

    func syncStateFromNativeBanner(isActive: Bool, modeName: String, colorName: String = "systemIndigoColor", symbol: String = "moon.fill") {
        pollQueue.async { [weak self] in
            guard let self = self else { return }
            let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
            self.lastNativeBannerSyncTime = Date()
            self.lastFocusActive = isActive
            self.lastModeName = isDetailed ? modeName : "Focus"
            self.lastFocusColorName = isDetailed ? colorName : "systemIndigoColor"
            self.lastFocusSymbol = isDetailed ? symbol : "moon.fill"
            if !isDetailed {
                self.lastFocusDetails = nil
            }
            if let currentSize = self.getAssertionsSize() {
                self.lastSeenSize = currentSize
                if !isActive {
                    self.baselineOffSize = currentSize
                } else {
                    self.baselineOnSize = currentSize
                }
            }
        }
    }

    func startObserving() {
        pollQueue.async { [weak self] in
            guard let self = self else { return }

            self.lastSeenSize = self.getAssertionsSize()
            let isDetailed = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
            self.lastDetailedMode = isDetailed

            let isActive: Bool
            let finalName: String
            let finalColor: String
            let finalSymbol: String
            let details: MediaKeyManager.ActiveFocusDetails?

            if isDetailed && self.canReadAssertionsFile() {
                let status = self.getDetailedFocusStatus()
                isActive = status.isActive
                let initialDefaultName = (status.modeName.isEmpty || status.modeName.lowercased() == "focus") ? "Do Not Disturb" : status.modeName
                finalName = initialDefaultName
                finalColor = status.colorName
                finalSymbol = status.symbol
                details = status.details
            } else {
                let status = self.getStandardFocusStatus()
                isActive = status.isActive
                finalName = "Focus"
                finalColor = "systemIndigoColor"
                finalSymbol = "moon.fill"
                details = nil
            }

            self.lastFocusActive = isActive
            self.lastModeName = finalName
            self.lastFocusColorName = finalColor
            self.lastFocusSymbol = finalSymbol
            self.lastFocusDetails = details

            if !isActive, let initialSize = self.lastSeenSize {
                self.baselineOffSize = initialSize
            }

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }

                self.manager?.silentlyUpdateFocusState(isActive: isActive, modeName: finalName, colorName: finalColor, symbol: finalSymbol, details: details)
                if !isDetailed {
                    self.manager?.activeFocusDetails = nil
                    self.manager?.lastEndedFocusDetails = nil
                }

                self.setupFolderWatcher()

                self.timer = Timer.scheduledTimerInCommonModes(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
                    self?.pollQueue.async {
                        self?.pollFocusStatus()
                    }
                }
            }
        }
    }

    private func setupFolderWatcher() {
        closeFolderWatcher()
        let folderUrl = URL(fileURLWithPath: dbPath)
        let fd = open(folderUrl.path, O_EVTONLY)
        guard fd != -1 else { return }

        self.folderWatcherFd = fd
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write], queue: pollQueue)
        source.setEventHandler { [weak self] in
            self?.pollFocusStatus()
        }
        source.setCancelHandler {
            close(fd)
        }
        source.resume()
        self.folderWatcherSource = source
    }

    private func closeFolderWatcher() {
        folderWatcherSource?.cancel()
        folderWatcherSource = nil
        folderWatcherFd = -1
    }

    func forcePollFocusStatus() {
        pollQueue.async { [weak self] in
            self?.pollFocusStatus()
        }
    }

    private func pollFocusStatus() {
        guard !isSleeping else { return }

        let isDetailedMode = UserDefaults.standard.bool(forKey: "focusDetailMode") && PermissionHelper.hasFullDiskAccess()
        let modeToggled = (lastDetailedMode != nil && lastDetailedMode != isDetailedMode)
        let silentUpdate = modeToggled || isWakeGracePeriod || isInitialLoad
        self.lastDetailedMode = isDetailedMode

        let isActive: Bool
        let modeName: String
        let colorName: String
        let symbol: String
        let details: MediaKeyManager.ActiveFocusDetails?

        if isDetailedMode && canReadAssertionsFile() {
            // METHOD 1: Detailed Mode (Full Disk Access database parsing)
            let status = getDetailedFocusStatus()
            isActive = status.isActive
            if isActive {
                modeName = status.modeName
                colorName = status.colorName
                symbol = status.symbol
            } else {
                // When turning OFF, always preserve the last active mode's name, color, and symbol
                modeName = (self.lastModeName.isEmpty || self.lastModeName.lowercased() == "focus") ? status.modeName : self.lastModeName
                colorName = self.lastFocusColorName
                symbol = self.lastFocusSymbol
            }
            details = status.details
        } else {
            // METHOD 2: Standard Mode (Generic Focus / No details)
            let status = getStandardFocusStatus()
            isActive = status.isActive
            modeName = "Focus"
            colorName = "systemIndigoColor"
            symbol = "moon.fill"
            details = nil
        }

        if modeToggled {
            lastFocusActive = isActive
            lastModeName = modeName
            lastFocusColorName = colorName
            lastFocusSymbol = symbol
            lastFocusDetails = details

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.manager?.silentlyUpdateFocusState(isActive: isActive, modeName: modeName, colorName: colorName, symbol: symbol, details: details)
                if !isDetailedMode {
                    self.manager?.activeFocusDetails = nil
                    self.manager?.lastEndedFocusDetails = nil
                }
            }
            return
        }

        if isActive == lastFocusActive && modeName == lastModeName {
            if isDetailedMode && details != lastFocusDetails {
                lastFocusDetails = details
                DispatchQueue.main.async { [weak self] in
                    self?.manager?.activeFocusDetails = details
                }
            }
        } else {
            triggerChangeIfNeeded(active: isActive, name: modeName, colorName: colorName, symbol: symbol, details: details, silentUpdate: silentUpdate)
        }

        if let currentSize = getAssertionsSize() {
            self.lastSeenSize = currentSize
            if !isActive {
                self.baselineOffSize = currentSize
            } else {
                self.baselineOnSize = currentSize
            }
        }
    }

    private func triggerChangeIfNeeded(active: Bool, name: String, colorName: String = "systemIndigoColor", symbol: String = "moon.fill", details: MediaKeyManager.ActiveFocusDetails? = nil, silentUpdate: Bool = false) {
        if active != lastFocusActive || (active && name != lastModeName) {
            let isSwitched = (lastFocusActive == true && active == true && name != lastModeName)

            if !isInitialLoad && !isWakeGracePeriod && !silentUpdate {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.manager?.triggerFocusIndicator(isActive: active, modeName: name, colorName: colorName, symbol: symbol, isSwitched: isSwitched, details: details)
                }
            } else {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.manager?.silentlyUpdateFocusState(isActive: active, modeName: name, colorName: colorName, symbol: symbol, details: details)
                }
            }

            lastFocusActive = active
            lastModeName = name
            lastFocusColorName = colorName
            lastFocusSymbol = symbol
            lastFocusDetails = details
        }
    }
}
