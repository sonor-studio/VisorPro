import Foundation
import AppKit

class LocationObserver {
    private var process: Process?
    private var pipe: Pipe?
    weak var manager: MediaKeyManager?
    
    init(manager: MediaKeyManager) {
        self.manager = manager
    }
    
    private var lastTriggerTime: Date = .distantPast
    
    private func extractAppName(from logLine: String) -> String? {
        if let clientRange = logLine.range(of: "\"Client\":\"") {
            let sub = logLine[clientRange.upperBound...]
            if let endRange = sub.range(of: "\"") {
                let clientStr = String(sub[..<endRange.lowerBound])
                let parts = clientStr.split(separator: ":")
                if parts.count >= 2 {
                    let identifierPart = String(parts[1])
                    var bundleId = ""
                    var isSystem = false
                    
                    if identifierPart.hasPrefix("i") {
                        bundleId = String(identifierPart.dropFirst())
                    } else if identifierPart.hasPrefix("p") {
                        isSystem = true
                        bundleId = "SystemPath"
                    }
                    
                    if !bundleId.isEmpty {
                        if !isSystem, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) {
                            let path = url.path
                            
                            if path.hasPrefix("/System/Library/") || 
                               path.hasPrefix("/usr/") || 
                               path.contains("CoreServices") || 
                               path.contains("/Utilities/") {
                                return "System Services"
                            }
                            
                            return FileManager.default.displayName(atPath: path)
                                .replacingOccurrences(of: ".app", with: "")
                        }
                        
                        return "System Services"
                    }
                }
            }
        }
        return nil
    }
    
    func startObserving() {
        process = Process()
        process?.launchPath = "/usr/bin/log"
        process?.arguments = ["stream", "--predicate", "process == 'locationd'"]
        
        pipe = Pipe()
        process?.standardOutput = pipe
        
        pipe?.fileHandleForReading.readabilityHandler = { [weak self] fileHandle in
            let data = fileHandle.availableData
            guard !data.isEmpty else {
                fileHandle.readabilityHandler = nil
                return
            }
            guard let self = self else {
                fileHandle.readabilityHandler = nil
                return
            }
            guard let output = String(data: data, encoding: .utf8) else { return }
            
            if output.localizedCaseInsensitiveContains("authorized for location") || 
               output.localizedCaseInsensitiveContains("sending location to client") ||
               (output.localizedCaseInsensitiveContains("client") && output.localizedCaseInsensitiveContains("starting now")) {
                
                guard let appName = self.extractAppName(from: output), !appName.isEmpty else { return }
                guard let manager = self.manager else { return }
                
                DispatchQueue.main.async {
                    if !manager.locationHistory.contains(appName) {
                        manager.locationHistory.append(appName)
                    }
                }
                
                let shouldShow = !manager.locationBlocklist.contains(appName)
                guard shouldShow else { return }
                
                let now = Date()
                if now.timeIntervalSince(self.lastTriggerTime) > 3.0 {
                    self.lastTriggerTime = now
                    DispatchQueue.main.async {
                        manager.triggerLocationIndicator(appName: appName)
                    }
                }
            }
        }
        
        do {
            try process?.run()
        } catch {
        }
    }
    
    func stopObserving() {
        pipe?.fileHandleForReading.readabilityHandler = nil
        process?.terminate()
        process = nil
        pipe = nil
    }
    
    deinit {
        stopObserving()
    }
}
