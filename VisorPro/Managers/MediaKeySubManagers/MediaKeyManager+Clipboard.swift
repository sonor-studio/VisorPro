import Foundation
import AppKit
import SwiftUI

extension MediaKeyManager {
    func triggerFileDeletedOverlay() {
        if !showTrashModule { return }
        if !notifyOnFileDeleted { return }
        
        let now = Date()
        if let lastTrigger = overlayTriggerTimes["fileDeleted"], now.timeIntervalSince(lastTrigger) < 3.0 {
            return
        }
        
        let pos = self.getOverlayPosition(for: "fileDeletedOverlayPosition")
        dismissCollidingIndicators(newPosition: pos, source: "fileDeleted")
        playNotificationSound(named: self.soundOnFileDeleted)
        cancelOverlayHide(for: "fileDeleted")
        
        OverlayStateRelay.shared.fileDeletedEventId = UUID()
        
        withAnimation(.easeInOut(duration: 0.15)) {
            self.showFileDeletedIndicator = true
            self.notifyOverlayStateChanged()
            self.overlayTriggerTimes["fileDeleted"] = now
        }
        
        scheduleOverlayHide(for: "fileDeleted")
    }

    func cleanupClipboardHistory() {
        let retention = UserDefaults.standard.string(forKey: "clipboardHistoryRetention") ?? "24h"
        
        var modified = false
        if retention == "24h" {
            let threshold = Date().addingTimeInterval(-24 * 60 * 60)
            let startCount = self.clipboardHistory.count
            self.clipboardHistory.removeAll(where: { $0.timestamp < threshold })
            if self.clipboardHistory.count != startCount { modified = true }
        } else if retention == "7d" {
            let threshold = Date().addingTimeInterval(-7 * 24 * 60 * 60)
            let startCount = self.clipboardHistory.count
            self.clipboardHistory.removeAll(where: { $0.timestamp < threshold })
            if self.clipboardHistory.count != startCount { modified = true }
        }
        
        let limit = self.clipboardHistoryLimit > 0 ? self.clipboardHistoryLimit : 30
        if self.clipboardHistory.count > limit {
            self.clipboardHistory.removeLast(self.clipboardHistory.count - limit)
            modified = true
        }
        
        if modified {
            let current = self.clipboardHistory
            self.clipboardHistory = current
        }
    }

    private func writeClipboardItemToPasteboard(_ item: ClipboardItem, pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        if let folder = item.folder {
            let fileURL = URL(fileURLWithPath: folder).appendingPathComponent(item.text)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                pasteboard.writeObjects([fileURL as NSURL])
            } else {
                pasteboard.setString(item.text, forType: .string)
            }
            return
        }

        if let img = item.imageData {
            if let nsImage = NSImage(data: img) {
                pasteboard.writeObjects([nsImage])
                if let png = item.pasteboardData?[NSPasteboard.PasteboardType.png.rawValue] {
                    pasteboard.setData(png, forType: .png)
                }
            } else {
                pasteboard.setData(img, forType: .tiff)
            }
            return
        }

        if let pbData = item.pasteboardData, !pbData.isEmpty {
            let plainTextTypes: Set<String> = [
                NSPasteboard.PasteboardType.string.rawValue,
                "public.utf8-plain-text",
                "public.utf16-plain-text",
                "public.text",
                "NSStringPboardType"
            ]
            let orderedKeys: [String]
            if let savedOrder = item.pasteboardTypes, !savedOrder.isEmpty {
                let remaining = pbData.keys.filter { !savedOrder.contains($0) }
                orderedKeys = savedOrder.filter { pbData[$0] != nil } + remaining
            } else {
                orderedKeys = pbData.keys.sorted { a, b in
                    let aPlain = plainTextTypes.contains(a)
                    let bPlain = plainTextTypes.contains(b)
                    if aPlain != bPlain { return !aPlain }
                    return a < b
                }
            }
            
            let pbItem = NSPasteboardItem()
            for rawType in orderedKeys {
                if rawType.hasPrefix("dyn.") { continue }
                if let data = pbData[rawType] {
                    pbItem.setData(data, forType: NSPasteboard.PasteboardType(rawValue: rawType))
                }
            }
            if !pbItem.types.isEmpty && pasteboard.writeObjects([pbItem]) {
                return
            }
        }

        if let rtf = item.rtfData {
            pasteboard.setData(rtf, forType: .rtf)
        }
        if let html = item.htmlData {
            pasteboard.setData(html, forType: .html)
        }
        pasteboard.setString(item.text, forType: .string)
    }

    func copyHistoryItemToPasteboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        self.isProgrammaticPasteboardChange = true
        self.pendingClipboardAction = "paste"
        self.pendingClipboardActionTimestamp = Date()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.isProgrammaticPasteboardChange = false
        }
        writeClipboardItemToPasteboard(item, pasteboard: pasteboard)
        
        DispatchQueue.main.async {
            if let idx = self.clipboardHistory.firstIndex(where: { $0.id == item.id }) {
                var updatedItem = item
                updatedItem.timestamp = Date()
                self.clipboardHistory.remove(at: idx)
                self.clipboardHistory.insert(updatedItem, at: 0)
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.simulatePaste(isFile: item.folder != nil)
        }
    }

    func simulatePaste(isFile: Bool) {
        self.isSimulatingPaste = true
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyCode: CGKeyCode
        let flags: CGEventFlags
        
        if isFile {
            keyCode = 9 // 'v'
            flags = .maskCommand
        } else {
            keyCode = self.keyCode(for: self.pasteShortcut.character)
            flags = self.cgFlags(from: self.pasteShortcut.modifiers)
        }
        
        if let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true) {
            keyDown.flags = flags
            keyDown.setIntegerValueField(.eventSourceUserData, value: 0x56505354)
            keyDown.post(tap: .cgAnnotatedSessionEventTap)
        }
        
        if let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) {
            keyUp.flags = flags
            keyUp.setIntegerValueField(.eventSourceUserData, value: 0x56505354)
            keyUp.post(tap: .cgAnnotatedSessionEventTap)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.isSimulatingPaste = false
        }
    }

    // MARK: - Cycle Paste History
    
    func startClipboardCycling(shortcutModifiers: NSEvent.ModifierFlags, cycleChar: String) -> Bool {
        guard enableClipboard else { return false }
        guard canPasteInFrontmostApp() else { return false }
        
        var items = self.clipboardHistory
        
        // Ensure the current pasteboard item is present at the front if not empty
        let currentData = self.processClipboardData(for: "paste")
        if !currentData.text.isEmpty {
            let existingIdx = items.firstIndex(where: {
                $0.text == currentData.text && $0.imageData == currentData.imageData && $0.folder == currentData.folder
            })
            if existingIdx == 0 {
                if items[0].rtfData == nil && currentData.rtfData != nil { items[0].rtfData = currentData.rtfData }
                if items[0].htmlData == nil && currentData.htmlData != nil { items[0].htmlData = currentData.htmlData }
                if items[0].imageData == nil && currentData.imageData != nil { items[0].imageData = currentData.imageData }
                if items[0].pasteboardData == nil && currentData.pasteboardData != nil { items[0].pasteboardData = currentData.pasteboardData }
                if items[0].pasteboardTypes == nil && currentData.pasteboardTypes != nil { items[0].pasteboardTypes = currentData.pasteboardTypes }
                if self.clipboardEnableHistory { self.clipboardHistory = items }
            } else if let idx = existingIdx {
                var moved = items.remove(at: idx)
                moved.timestamp = Date()
                if moved.rtfData == nil && currentData.rtfData != nil { moved.rtfData = currentData.rtfData }
                if moved.htmlData == nil && currentData.htmlData != nil { moved.htmlData = currentData.htmlData }
                if moved.imageData == nil && currentData.imageData != nil { moved.imageData = currentData.imageData }
                if moved.pasteboardData == nil && currentData.pasteboardData != nil { moved.pasteboardData = currentData.pasteboardData }
                if moved.pasteboardTypes == nil && currentData.pasteboardTypes != nil { moved.pasteboardTypes = currentData.pasteboardTypes }
                items.insert(moved, at: 0)
                if self.clipboardEnableHistory { self.clipboardHistory = items }
            } else {
                let fresh = ClipboardItem(text: currentData.text, app: currentData.app, folder: currentData.folder, size: currentData.size, timestamp: Date(), isMasked: currentData.isMasked, rtfData: currentData.rtfData, htmlData: currentData.htmlData, imageData: currentData.imageData, pasteboardData: currentData.pasteboardData, pasteboardTypes: currentData.pasteboardTypes)
                items.insert(fresh, at: 0)
                if self.clipboardEnableHistory { self.clipboardHistory = items }
            }
        }
        
        guard !items.isEmpty else { return false }
        
        self.clipboardCycleItems = items
        self.clipboardCycleIndex = 0
        self.clipboardCycleTotal = items.count
        self.clipboardCyclePressCount = 1
        self.isClipboardCycling = true
        self.activeCycleModifier = shortcutModifiers
        self.activeCycleChar = cycleChar
        
        let item = items[0]
        
        copyTimer?.invalidate()
        pendingClipboardShowTask?.cancel()
        cancelOverlayHide(for: "copy")
        
        let copyPos = self.getOverlayPosition(for: "copyOverlayPosition")
        dismissCollidingIndicators(newPosition: copyPos, source: "copy")
        
        self.copiedText = item.text
        self.clipboardAction = "cyclePaste"
        self.clipboardSourceApp = item.app
        self.clipboardSourceFolder = item.folder
        self.clipboardMetadataSize = item.size
        self.isClipboardMasked = item.isMasked ?? false
        self.clipboardEventId = UUID()
        
        withAnimation(.easeInOut(duration: 0.15)) {
            self.showCopyIndicator = true
            self.notifyOverlayStateChanged()
            self.overlayTriggerTimes["copy"] = Date()
        }
        
        return true
    }

    func cycleToNextClipboardItem(backwards: Bool = false) {
        guard isClipboardCycling, !clipboardCycleItems.isEmpty else { return }
        
        self.clipboardCyclePressCount += 1
        
        let newIndex: Int
        if backwards {
            newIndex = (clipboardCycleIndex - 1 + clipboardCycleItems.count) % clipboardCycleItems.count
        } else {
            newIndex = (clipboardCycleIndex + 1) % clipboardCycleItems.count
        }
        
        let item = clipboardCycleItems[newIndex]
        cancelOverlayHide(for: "copy")
        
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            self.clipboardCycleIndex = newIndex
            self.copiedText = item.text
            self.clipboardSourceApp = item.app
            self.clipboardSourceFolder = item.folder
            self.clipboardMetadataSize = item.size
            self.isClipboardMasked = item.isMasked ?? false
            self.clipboardEventId = UUID()
        }
    }

    func finishClipboardCycling() {
        guard isClipboardCycling else { return }
        isClipboardCycling = false
        
        let pressCount = self.clipboardCyclePressCount
        let finalIndex = self.clipboardCycleIndex
        self.clipboardCyclePressCount = 0
        
        guard !clipboardCycleItems.isEmpty, clipboardCycleIndex < clipboardCycleItems.count else {
            cancelClipboardCycling()
            return
        }
        
        // Send telemetry if user cycled at least to the second item (clicked 'v' at least twice or navigated)
        if pressCount >= 2 || finalIndex > 0 {
            TelemetryHelper.signal("ClipboardCyclePasted", parameters: [
                "cycle_press_count": String(pressCount),
                "selected_index": String(finalIndex)
            ])
        }
        
        let selectedItem = clipboardCycleItems[clipboardCycleIndex]
        clipboardCycleItems = []
        
        if notifyOnPaste {
            withAnimation(.easeInOut(duration: 0.15)) {
                self.clipboardAction = "paste"
                self.copiedText = selectedItem.text
                self.clipboardSourceApp = selectedItem.app
                self.clipboardSourceFolder = selectedItem.folder
                self.clipboardMetadataSize = selectedItem.size
                self.isClipboardMasked = selectedItem.isMasked ?? false
                self.clipboardEventId = UUID()
                self.showCopyIndicator = true
            }
            playNotificationSound(named: soundOnPaste)
            scheduleOverlayHide(for: "copy")
        } else {
            cancelOverlayHide(for: "copy")
            withAnimation(.easeInOut(duration: 0.15)) {
                self.showCopyIndicator = false
                self.notifyOverlayStateChanged()
            }
        }
        
        // CRITICAL: If the user did not cycle to a different item (pressCount <= 1 and finalIndex == 0),
        // the pasteboard ALREADY contains the user's copied content in full original fidelity
        // (including Word OpenXML tables, RTF, HTML, cell borders, styles, fonts, etc.).
        // Overwriting the pasteboard with plain text would destroy all formatting!
        if pressCount <= 1 && finalIndex == 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.simulatePaste(isFile: selectedItem.folder != nil)
            }
            return
        }
        
        let pasteboard = NSPasteboard.general
        self.isProgrammaticPasteboardChange = true
        self.pendingClipboardAction = "ignore"
        self.pendingClipboardActionTimestamp = Date()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.isProgrammaticPasteboardChange = false
        }
        
        writeClipboardItemToPasteboard(selectedItem, pasteboard: pasteboard)
        
        if let idx = self.clipboardHistory.firstIndex(where: { $0.id == selectedItem.id }) {
            var updatedItem = selectedItem
            updatedItem.timestamp = Date()
            self.clipboardHistory.remove(at: idx)
            self.clipboardHistory.insert(updatedItem, at: 0)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            self.simulatePaste(isFile: selectedItem.folder != nil)
        }
    }

    func cancelClipboardCycling() {
        guard isClipboardCycling else { return }
        isClipboardCycling = false
        self.clipboardCyclePressCount = 0
        clipboardCycleItems = []
        cancelOverlayHide(for: "copy")
        withAnimation(.easeInOut(duration: 0.15)) {
            self.showCopyIndicator = false
            self.notifyOverlayStateChanged()
        }
    }

}
