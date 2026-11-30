import SwiftUI

class PasteboardObserver {
    private weak var manager: MediaKeyManager?
    private var timer: Timer?
    private var lastChangeCount: Int
    
    init(manager: MediaKeyManager) {
        self.manager = manager
        self.lastChangeCount = NSPasteboard.general.changeCount
        startObserving()
    }
    
    func startObserving() {
        // Observe pasteboard every 0.5 seconds
        timer = Timer.scheduledTimerInCommonModes(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkPasteboard()
        }
    }
    
    private func checkPasteboard() {
        guard let manager = manager, manager.enableClipboard else { return }
        let currentChangeCount = NSPasteboard.general.changeCount
        if currentChangeCount != lastChangeCount {
            lastChangeCount = currentChangeCount
            
            if manager.isProgrammaticPasteboardChange {
                manager.pendingClipboardAction = nil
                manager.pendingClipboardActionTimestamp = nil
                return
            }
            
            var action = "copy"
            var hasUserAction = false
            
            if let pendingAction = manager.pendingClipboardAction,
               let timestamp = manager.pendingClipboardActionTimestamp,
               Date().timeIntervalSince(timestamp) < 1.5 {
                action = pendingAction
                hasUserAction = true
                manager.pendingClipboardAction = nil
                manager.pendingClipboardActionTimestamp = nil
            } else if let hwAction = manager.detectedHardwareAction,
               let hwTimestamp = manager.detectedHardwareActionTimestamp,
               Date().timeIntervalSince(hwTimestamp) < 1.5 {
                action = hwAction
                hasUserAction = true
                manager.detectedHardwareAction = nil
                manager.detectedHardwareActionTimestamp = nil
            }
            
            if action == "ignore" { return }
            
            let data = manager.processClipboardData(for: action)
            
            // Ignore empty clipboard updates (e.g. system clear or internal app markers)
            let trimmed = data.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty && data.folder == nil {
                return
            }
            
            // If there was no explicit keyboard copy/cut action detected:
            // Only trigger if frontmost application is active and content actually changed
            if !hasUserAction {
                guard let frontApp = NSWorkspace.shared.frontmostApplication, frontApp.isActive else { return }
                
                // If content is identical to the top history item, it's a background duplicate/touch — ignore it
                if let topItem = manager.clipboardHistory.first,
                   topItem.text == data.text,
                   topItem.folder == data.folder,
                   topItem.imageData == data.imageData {
                    return
                }
            }
            
            DispatchQueue.main.async {
                manager.triggerClipboardIndicator(text: data.text, action: action, app: data.app, folder: data.folder, size: data.size, isMasked: data.isMasked, rtfData: data.rtfData, htmlData: data.htmlData, imageData: data.imageData, pasteboardData: data.pasteboardData, pasteboardTypes: data.pasteboardTypes)
            }
        }
    }
    
    deinit {
        timer?.invalidate()
    }
}
