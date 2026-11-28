import Foundation
import Combine
import Darwin
import AppKit

class RamObserver: ObservableObject {
    static let shared = RamObserver()
    
    @Published var totalRamGB: Double = 0.0
    @Published var usedRamGB: Double = 0.0
    @Published var ramUsagePercent: Double = 0.0
    @Published var topProcesses: [(name: String, ramGB: Double, icon: NSImage?)] = []
    
    private var timer: Timer?
    private var hasTriggeredAlert = false
    private var tickCount = 0
    private let pollQueue = DispatchQueue(label: "com.visorpro.ram-poll", qos: .userInitiated)
    
    private init() {
        self.totalRamGB = Double(ProcessInfo.processInfo.physicalMemory) / (1024 * 1024 * 1024)
        startMonitoring()
    }
    
    func startMonitoring() {
        timer?.invalidate()
        timer = Timer.scheduledTimerInCommonModes(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.pollQueue.async {
                self?.tick()
            }
        }
        pollQueue.async { [weak self] in
            self?.tick()
        }
    }
    
    private func tick() {
        guard UserDefaults.standard.object(forKey: "showSystemModule") as? Bool ?? true else { return }
        guard MediaKeyManager.shared.showSystemModule else { return }
        updateRamUsage()
        tickCount += 1
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateRamUsage() {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        
        if result == KERN_SUCCESS {
            let total = Double(ProcessInfo.processInfo.physicalMemory)
            let pageSize = Double(vm_page_size)
            
            // Evaluates total memory minus free pages and cached files,
            // accurately matching macOS Activity Monitor (including kernel & GPU unified allocations):
            let free = Double(stats.free_count) * pageSize
            let cached = Double(stats.external_page_count + stats.purgeable_count) * pageSize
            let used = total - free - cached
            let percent = min(100.0, max(0.0, (used / total) * 100.0))
            
            DispatchQueue.main.async {
                self.usedRamGB = used / (1024 * 1024 * 1024)
                self.ramUsagePercent = percent
                
                print(String(format: "[VisorPro RAM] Used: %.2f GB / %.2f GB (%.1f%%)", self.usedRamGB, self.totalRamGB, percent))
                
                // Sync with MediaKeyManager
                MediaKeyManager.shared.ramUsagePercent = percent
                MediaKeyManager.shared.usedRamGB = self.usedRamGB
                MediaKeyManager.shared.totalRamGB = self.totalRamGB
                
                if MediaKeyManager.shared.ramUsageHistory.isEmpty {
                    MediaKeyManager.shared.ramUsageHistory = Array(repeating: percent, count: 40)
                } else {
                    MediaKeyManager.shared.ramUsageHistory.append(percent)
                    if MediaKeyManager.shared.ramUsageHistory.count > 40 {
                        MediaKeyManager.shared.ramUsageHistory.removeFirst()
                    }
                }
                
                let threshold = MediaKeyManager.shared.highRamThreshold
                
                // Trigger only if percent is actually at or above threshold
                if percent >= threshold {
                    if !self.hasTriggeredAlert {
                        self.hasTriggeredAlert = true
                        MediaKeyManager.shared.triggerRamOverlay()
                    }
                } else if percent <= (threshold - 5.0) {
                    if self.hasTriggeredAlert {
                        self.hasTriggeredAlert = false
                    }
                }
            }
            
            if OverlayStateRelay.shared.showRamIndicator {
                self.fetchTopProcesses()
            }
        }
    }
    
    func resetAlertFlag() {
        DispatchQueue.main.async {
            self.hasTriggeredAlert = false
        }
    }
    
    private func fetchTopProcesses() {
        DispatchQueue.global(qos: .background).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/ps")
            task.arguments = ["-c", "-ax", "-o", "pid,rss,comm"]
            
            let pipe = Pipe()
            task.standardOutput = pipe
            
            do {
                try task.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    let lines = output.components(separatedBy: .newlines).dropFirst()
                    var processes: [(name: String, ramGB: Double, icon: NSImage?)] = []
                    
                    for line in lines {
                        let trimmed = line.trimmingCharacters(in: .whitespaces)
                        if trimmed.isEmpty { continue }
                        
                        let parts = trimmed.components(separatedBy: CharacterSet.whitespaces).filter { !$0.isEmpty }
                        guard parts.count >= 3 else { continue }
                        
                        if let pid = Int32(parts[0]), let rssKb = Double(parts[1]) {
                            var footprintBytes: Double = rssKb * 1024.0
                            
                            // Try to get true physical footprint natively!
                            var info = rusage_info_v2()
                            let result = withUnsafeMutablePointer(to: &info) { ptr in
                                ptr.withMemoryRebound(to: Optional<UnsafeMutableRawPointer>.self, capacity: 1) { rawPtr in
                                    proc_pid_rusage(pid, RUSAGE_INFO_V2, rawPtr)
                                }
                            }
                            
                            if result == 0 {
                                footprintBytes = Double(info.ri_phys_footprint)
                            }
                            
                            let gb = footprintBytes / (1024.0 * 1024.0 * 1024.0)
                            if gb > 0.05 { // Skip tiny processes
                                var name = parts[2...].joined(separator: " ")
                                
                                let icon: NSImage? = ProcessIconCache.icon(for: name) {
                                    var resolvedIcon: NSImage? = nil
                                    if let app = NSRunningApplication(processIdentifier: pid), let localized = app.localizedName, !localized.isEmpty {
                                        name = localized
                                        resolvedIcon = app.icon
                                        if name.contains("Safari") && (resolvedIcon == nil || name == "Safari Web Content") {
                                            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") {
                                                resolvedIcon = NSWorkspace.shared.icon(forFile: url.path)
                                            }
                                        }
                                    } else {
                                        // Fallback text replacements for common technical names
                                        if name.hasPrefix("com.apple.WebKit.") {
                                            name = name.replacingOccurrences(of: "com.apple.WebKit.", with: "Safari ")
                                            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") {
                                                resolvedIcon = NSWorkspace.shared.icon(forFile: url.path)
                                            }
                                        } else if name.hasPrefix("com.apple.") {
                                            name = name.replacingOccurrences(of: "com.apple.", with: "Apple ")
                                            resolvedIcon = NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil)
                                        } else if name == "kernel_task" || name == "WindowServer" || name == "launchd" {
                                            resolvedIcon = NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil)
                                        } else {
                                            resolvedIcon = NSImage(systemSymbolName: "terminal.fill", accessibilityDescription: nil)
                                        }
                                    }
                                    return resolvedIcon
                                }
                                
                                processes.append((name: name, ramGB: gb, icon: icon))
                            }
                        }
                    }
                    
                    processes.sort { $0.ramGB > $1.ramGB }
                    let top = Array(processes.prefix(5))
                    
                    DispatchQueue.main.async {
                        self.topProcesses = top
                        MediaKeyManager.shared.ramTopProcesses = top
                    }
                }
            } catch {
            }
        }
    }
}
