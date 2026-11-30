import Foundation
import AppKit
import SwiftUI

extension MediaKeyManager {
    
    func triggerClipboardIndicator(text: String, action: String = "copy", app: String = "", folder: String? = nil, size: String = "", isMasked: Bool = false, rtfData: Data? = nil, htmlData: Data? = nil, imageData: Data? = nil, pasteboardData: [String: Data]? = nil, pasteboardTypes: [String]? = nil) {
        if !enableClipboard { return }
        
        let premiumKey = UserDefaults.standard.string(forKey: "PremiumLicenseKey") ?? ""
        if premiumKey.isEmpty { return }
        
        if action == "copy" && !notifyOnCopy { return }
        if action == "cut" && !notifyOnCut { return }
        if action == "paste" && !notifyOnPaste && !isProgrammaticPasteboardChange { return }
        
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedText.isEmpty && folder == nil { return }
        
        let now = Date()
        
        // Debounce duplicate triggers within 1.8 seconds for the same action and content
        if let lastTrigger = overlayTriggerTimes["copy"], now.timeIntervalSince(lastTrigger) < 1.8 {
            if self.copiedText == trimmedText && self.clipboardAction == action {
                return
            }
        }
        
        self.overlayTriggerTimes["copy"] = now
        self.copiedText = trimmedText
        self.clipboardAction = action
        
        if action == "copy" { playNotificationSound(named: soundOnCopy) }
        else if action == "cut" { playNotificationSound(named: soundOnCut) }
        else if action == "paste" { playNotificationSound(named: soundOnPaste) }
        
        copyTimer?.invalidate()
        pendingClipboardShowTask?.cancel()
        cancelOverlayHide(for: "copy")
        
        let copyPos = self.getOverlayPosition(for: "copyOverlayPosition")
        dismissCollidingIndicators(newPosition: copyPos, source: "copy")
        
        let executeShow = { [weak self] in
            guard let self = self else { return }
            
            // Apply published states right before showing, preventing layout jumps on closing view
            self.copiedText = trimmedText
            self.clipboardAction = action
            self.clipboardSourceApp = app
            self.clipboardSourceFolder = folder
            self.clipboardMetadataSize = size
            self.isClipboardMasked = isMasked
            self.clipboardEventId = UUID()
            
            if self.clipboardEnableHistory {
                // Add element to history (if it differs from the previous one)
                if !trimmedText.isEmpty {
                    let existingIdx = self.clipboardHistory.firstIndex(where: {
                        $0.text == trimmedText && $0.imageData == imageData && $0.folder == folder
                    })
                    if existingIdx == 0 {
                        self.clipboardHistory[0].isMasked = isMasked
                        if rtfData != nil { self.clipboardHistory[0].rtfData = rtfData }
                        if htmlData != nil { self.clipboardHistory[0].htmlData = htmlData }
                        if imageData != nil { self.clipboardHistory[0].imageData = imageData }
                        if pasteboardData != nil { self.clipboardHistory[0].pasteboardData = pasteboardData }
                        if pasteboardTypes != nil { self.clipboardHistory[0].pasteboardTypes = pasteboardTypes }
                    } else if let idx = existingIdx {
                        var moved = self.clipboardHistory.remove(at: idx)
                        moved.timestamp = Date()
                        moved.isMasked = isMasked
                        if rtfData != nil { moved.rtfData = rtfData }
                        if htmlData != nil { moved.htmlData = htmlData }
                        if imageData != nil { moved.imageData = imageData }
                        if pasteboardData != nil { moved.pasteboardData = pasteboardData }
                        if pasteboardTypes != nil { moved.pasteboardTypes = pasteboardTypes }
                        self.clipboardHistory.insert(moved, at: 0)
                    } else {
                        let newItem = ClipboardItem(text: trimmedText, app: app, folder: folder, size: size, timestamp: Date(), isMasked: isMasked, rtfData: rtfData, htmlData: htmlData, imageData: imageData, pasteboardData: pasteboardData, pasteboardTypes: pasteboardTypes)
                        self.clipboardHistory.insert(newItem, at: 0)
                        self.cleanupClipboardHistory()
                    }
                }
            }
            
            withAnimation(.easeInOut(duration: 0.15)) {
                self.showCopyIndicator = true
                self.notifyOverlayStateChanged()
            }
            
            self.scheduleOverlayHide(for: "copy")
        }
        
        executeShow()
    }
    
    internal func getFinderActiveFolder() -> String? {
        guard PermissionManager.shared.isFinderAutomationAuthorized else { return nil }
        let script = """
        tell application "Finder"
            try
                if (count of Finder windows) > 0 then
                    set theTarget to target of front Finder window
                    return POSIX path of (theTarget as alias)
                else
                    return POSIX path of (path to desktop folder as alias)
                end if
            on error
                try
                    return POSIX path of (insertion location as alias)
                on error
                    return ""
                end try
            end try
        end tell
        """
        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            let output = appleScript.executeAndReturnError(&error)
            if let stringValue = output.stringValue, !stringValue.isEmpty {
                var path = stringValue
                if path.hasSuffix("/") && path.count > 1 {
                    path.removeLast()
                }
                return path
            }
        }
        return nil
    }

    internal func isURLOrDomain(_ string: String) -> Bool {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        
        let lower = trimmed.lowercased()
        if lower.hasPrefix("http://") || 
           lower.hasPrefix("https://") || 
           lower.hasPrefix("ftp://") || 
           lower.hasPrefix("file://") || 
           lower.hasPrefix("www.") {
            return true
        }
        
        // Cannot be a URL/domain if it contains whitespace, newlines, or '@' (emails handled separately)
        if lower.contains(" ") || lower.contains("\n") || lower.contains("\r") || lower.contains("\t") || lower.contains("@") {
            return false
        }
        
        // Extract host portion (before '/', '?', '#', ':')
        let hostPort = lower.components(separatedBy: CharacterSet(charactersIn: "/?#")).first ?? lower
        let host = hostPort.components(separatedBy: ":").first ?? hostPort
        
        if host == "localhost" {
            return true
        }
        
        let parts = host.split(separator: ".")
        // Check IPv4 address format (e.g. 192.168.1.1)
        if parts.count == 4 && parts.allSatisfy({ if let n = Int($0), n >= 0 && n <= 255 { return true }; return false }) {
            return true
        }
        
        // Check Domain / Hostname format (e.g. auth.services.adobe.com or apple.com)
        if parts.count >= 2 {
            guard let tld = parts.last else { return false }
            // Valid TLDs consist solely of letters and are 2 to 24 characters long
            if tld.count >= 2 && tld.count <= 24 && tld.allSatisfy({ $0.isLetter }) {
                let validLabels = parts.allSatisfy { label in
                    guard !label.isEmpty, !label.hasPrefix("-"), !label.hasSuffix("-") else { return false }
                    return label.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
                }
                if validLabels {
                    return true
                }
            }
        }
        
        return false
    }

    func processClipboardData(for action: String) -> (text: String, app: String, folder: String?, size: String, isMasked: Bool, rtfData: Data?, htmlData: Data?, imageData: Data?, pasteboardData: [String: Data]?, pasteboardTypes: [String]?) {
        let board = NSPasteboard.general
        var text = ""
        var sizeStr = ""
        var folder: String? = nil
        var isMasked = false
        var rtfData: Data? = nil
        var htmlData: Data? = nil
        var imageData: Data? = nil
        var pasteboardData: [String: Data]? = nil
        var pasteboardTypes: [String]? = nil
        
        let types = board.types ?? []
        let hasFileURL = types.contains(.fileURL) || types.contains(NSPasteboard.PasteboardType("public.file-url")) || types.contains(NSPasteboard.PasteboardType("NSFilenamesPboardType"))
        let hasImage = types.contains(.tiff) || types.contains(NSPasteboard.PasteboardType("public.png")) || types.contains(NSPasteboard.PasteboardType("public.jpeg")) || types.contains(NSPasteboard.PasteboardType("public.heic"))
        
        let frontApp = NSWorkspace.shared.frontmostApplication?.localizedName ?? "Unknown"
        
        if hasFileURL, let urls = board.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !urls.isEmpty {
            if urls.count > 1 {
                text = "\(urls.count) files"
                folder = urls.first?.deletingLastPathComponent().path
                sizeStr = "\(urls.count) items"
            } else {
                let firstUrl = urls.first!
                text = firstUrl.lastPathComponent
                folder = firstUrl.deletingLastPathComponent().path
                
                var isDirectory: ObjCBool = false
                if FileManager.default.fileExists(atPath: firstUrl.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        if let contents = try? FileManager.default.contentsOfDirectory(atPath: firstUrl.path) {
                            sizeStr = "\(contents.count) items"
                        } else {
                            sizeStr = "Folder"
                        }
                    } else {
                        if let attr = try? FileManager.default.attributesOfItem(atPath: firstUrl.path),
                           let size = attr[.size] as? UInt64 {
                            let formatter = ByteCountFormatter()
                            formatter.allowedUnits = [.useAll]
                            formatter.countStyle = .file
                            sizeStr = formatter.string(fromByteCount: Int64(size))
                        } else {
                            sizeStr = "Unknown"
                        }
                    }
                } else {
                    sizeStr = "Unknown"
                }
            }
            
            if action == "paste" {
                let detectFolder = UserDefaults.standard.object(forKey: "clipboardDetectDestinationFolder") as? Bool ?? true
                let isFinder = frontApp == "Finder" || (NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder")
                if detectFolder && isFinder, let destFolder = self.getFinderActiveFolder() {
                    folder = destFolder
                } else {
                    folder = nil
                }
            }
        } else if let copiedText = board.string(forType: .string) {
            text = copiedText
            sizeStr = "\(copiedText.count)"
            
            // Extract rich formatting (RTF / HTML) if available (limit to 4MB to prevent excessive memory/storage)
            if let rtf = board.data(forType: .rtf), rtf.count <= 4 * 1024 * 1024 {
                rtfData = rtf
            }
            if let html = board.data(forType: .html), html.count <= 4 * 1024 * 1024 {
                htmlData = html
            }
            
            let showPasswordToggle = UserDefaults.standard.object(forKey: "clipboardShowPasswordToggle") as? Bool ?? true
            if showPasswordToggle && !copiedText.isEmpty {
                let sensitivePasteboardTypes: Set<String> = [
                    "org.nspasteboard.ConcealedType",
                    "com.agilebits.onepassword",
                    "com.apple.is-sensitive",
                    "org.nspasteboard.AutoGeneratedType",
                    "de.petermaurer.TransientPasteboardType",
                    "ConcealedType",
                    "com.apple.security.pboard.concealed"
                ]
                let hasConcealedMarker = types.contains { sensitivePasteboardTypes.contains($0.rawValue) }
                
                if hasConcealedMarker {
                    isMasked = true
                } else {
                    let frontAppBundleId = NSWorkspace.shared.frontmostApplication?.bundleIdentifier?.lowercased() ?? ""
                    let frontAppName = (NSWorkspace.shared.frontmostApplication?.localizedName ?? "").lowercased()
                    
                    let isPasswordManagerApp = frontAppBundleId.contains("passwords") ||
                                               frontAppBundleId.contains("keychain") ||
                                               frontAppBundleId.contains("1password") ||
                                               frontAppBundleId.contains("bitwarden") ||
                                               frontAppBundleId.contains("keepass") ||
                                               frontAppBundleId.contains("dashlane") ||
                                               frontAppBundleId.contains("enpass") ||
                                               frontAppBundleId.contains("proton.pass") ||
                                               frontAppBundleId.contains("protonmail.pass") ||
                                               frontAppBundleId.contains("lastpass") ||
                                               frontAppBundleId.contains("nordpass") ||
                                               frontAppBundleId.contains("keeper") ||
                                               frontAppBundleId.contains("roboform") ||
                                               frontAppBundleId.contains("strongbox") ||
                                               frontAppName == "passwords" ||
                                               frontAppName == "hasła" ||
                                               frontAppName == "passwörter" ||
                                               frontAppName == "mots de passe" ||
                                               frontAppName == "keychain access" ||
                                               frontAppName == "dostęp do pęku kluczy" ||
                                               frontAppName.contains("1password") ||
                                               frontAppName.contains("bitwarden") ||
                                               frontAppName.contains("keepass") ||
                                               frontAppName.contains("dashlane") ||
                                               frontAppName.contains("enpass") ||
                                               frontAppName.contains("proton pass") ||
                                               frontAppName.contains("lastpass") ||
                                               frontAppName.contains("nordpass")
                    
                    // Natural human language text, sentences, notes, and documents contain whitespace.
                    // A password or secret token NEVER contains whitespace.
                    let hasWhitespace = copiedText.contains { $0.isWhitespace }
                    
                    if !hasWhitespace {
                        if isPasswordManagerApp {
                            let isTOTP = copiedText.count >= 6 && copiedText.count <= 8 && copiedText.allSatisfy { $0.isNumber }
                            let hasSpecial = copiedText.contains { "!@#$%^&*()_+-=[]{}|;':\",./<>?~`\\".contains($0) }
                            let hasUpper = copiedText.contains { $0.isUppercase }
                            let hasLower = copiedText.contains { $0.isLowercase }
                            let hasDigit = copiedText.contains { $0.isNumber }
                            let isComplex = copiedText.count >= 6 && (hasSpecial || (hasUpper && hasLower && hasDigit) || ((hasUpper || hasLower) && hasDigit))
                            if isTOTP || isComplex {
                                isMasked = true
                            }
                        } else {
                            // In standard applications: exclude document editors and text editing apps
                            let isDocumentApp = frontAppBundleId.contains("microsoft.word") ||
                                                frontAppBundleId.contains("iwork.pages") ||
                                                frontAppBundleId.contains("textedit") ||
                                                frontAppBundleId.contains("microsoft.excel") ||
                                                frontAppBundleId.contains("iwork.numbers")
                            
                            if !isDocumentApp && !self.isURLOrDomain(copiedText) {
                                let knownTokenPrefixes = ["ghp_", "gho_", "ghu_", "ghs_", "ghr_", "sk_live_", "sk_test_", "glpat-", "xoxb-", "xoxp-", "npub1"]
                                let isKnownToken = knownTokenPrefixes.contains { copiedText.hasPrefix($0) }
                                
                                let hasUpper = copiedText.contains { $0.isUppercase }
                                let hasLower = copiedText.contains { $0.isLowercase }
                                let hasDigit = copiedText.contains { $0.isNumber }
                                let hasSpecialSecret = copiedText.contains { "!@#$%^&*~+=_".contains($0) }
                                
                                let isHighEntropySecret = copiedText.count >= 16 &&
                                                          copiedText.count <= 128 &&
                                                          hasUpper && hasLower && hasDigit && hasSpecialSecret &&
                                                          !copiedText.contains(".") && !copiedText.contains(",") && !copiedText.contains(":")
                                
                                if isKnownToken || isHighEntropySecret {
                                    isMasked = true
                                }
                            }
                        }
                    }
                }
            }
        } else if hasImage {
            text = "Image"
            sizeStr = "Image"
            let rawImg = board.data(forType: .png)
                ?? board.data(forType: NSPasteboard.PasteboardType("public.jpeg"))
                ?? board.data(forType: .tiff)
                ?? NSImage(pasteboard: board)?.tiffRepresentation
            if let rawImg = rawImg {
                let maxBytes = 8 * 1024 * 1024
                var finalImg: Data? = (rawImg.count <= maxBytes) ? rawImg : nil
                if finalImg == nil || board.data(forType: .png) == nil,
                   let bitmap = NSBitmapImageRep(data: rawImg) {
                    if let png = bitmap.representation(using: .png, properties: [:]), png.count <= maxBytes {
                        finalImg = png
                    } else if let jpg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85]), jpg.count <= maxBytes {
                        finalImg = jpg
                    }
                }
                if let img = finalImg {
                    imageData = img
                    let formatter = ByteCountFormatter()
                    formatter.allowedUnits = [.useAll]
                    formatter.countStyle = .file
                    sizeStr = formatter.string(fromByteCount: Int64(img.count))
                }
            }
        } else if let rtf = board.data(forType: .rtf) {
            rtfData = rtf
            if let attrStr = try? NSAttributedString(data: rtf, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil) {
                text = attrStr.string
                sizeStr = "\(text.count)"
            }
        } else if let html = board.data(forType: .html) {
            htmlData = html
            if let attrStr = try? NSAttributedString(data: html, options: [.documentType: NSAttributedString.DocumentType.html], documentAttributes: nil) {
                text = attrStr.string
                sizeStr = "\(text.count)"
            }
        } else {
            text = ""
            sizeStr = ""
        }
        
        if folder == nil && !isMasked && !text.isEmpty {
            let excludedTypes: Set<String> = [
                "org.nspasteboard.ConcealedType",
                "org.nspasteboard.TransientType",
                "org.nspasteboard.AutoGeneratedType",
                "de.petermaurer.TransientPasteboardType",
                "com.agilebits.onepassword",
                "com.apple.is-sensitive",
                "com.apple.security.pboard.concealed"
            ]
            var captured: [String: Data] = [:]
            var orderedTypes: [String] = []
            var totalBytes = 0
            let maxTotalBytes = 12 * 1024 * 1024
            let hasPng = types.contains(NSPasteboard.PasteboardType("public.png"))
            
            for pType in types {
                if excludedTypes.contains(pType.rawValue) { continue }
                if pType == .tiff && hasPng {
                    // Prefer compact PNG over uncompressed Retina TIFF unless TIFF is small
                    if let tiffData = board.data(forType: .tiff), tiffData.count <= 2 * 1024 * 1024, totalBytes + tiffData.count <= maxTotalBytes {
                        captured[pType.rawValue] = tiffData
                        orderedTypes.append(pType.rawValue)
                        totalBytes += tiffData.count
                    }
                    continue
                }
                if let d = board.data(forType: pType), !d.isEmpty, totalBytes + d.count <= maxTotalBytes {
                    captured[pType.rawValue] = d
                    orderedTypes.append(pType.rawValue)
                    totalBytes += d.count
                }
            }
            if !captured.isEmpty {
                pasteboardData = captured
                pasteboardTypes = orderedTypes
            }
        }
        
        return (text: text, app: frontApp, folder: folder, size: sizeStr, isMasked: isMasked, rtfData: rtfData, htmlData: htmlData, imageData: imageData, pasteboardData: pasteboardData, pasteboardTypes: pasteboardTypes)
    }
    
    internal func startHardwareKeyPolling() {
        hardwareKeyPollingTimer?.invalidate()
        hardwareKeyPollingTimer = Timer.scheduledTimerInCommonModes(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self = self, self.enableClipboard, self.isTrusted else { return }
            
            // Cmd (left or right)
            let cmdPressed = CGEventSource.keyState(.hidSystemState, key: 55) || CGEventSource.keyState(.hidSystemState, key: 54)
            if !cmdPressed { return }
            
            if CGEventSource.keyState(.hidSystemState, key: 7) { // X
                self.detectedHardwareAction = "cut"
                self.detectedHardwareActionTimestamp = Date()
            } else if CGEventSource.keyState(.hidSystemState, key: 8) { // C
                self.detectedHardwareAction = "copy"
                self.detectedHardwareActionTimestamp = Date()
            } else if CGEventSource.keyState(.hidSystemState, key: 9) { // V
                if self.clipboardCyclePasteEnabled || self.isClipboardCycling {
                    return
                }
                self.detectedHardwareAction = "paste"
                self.detectedHardwareActionTimestamp = Date()
                
                let types = NSPasteboard.general.types ?? []
                let isFile = types.contains(.fileURL) || 
                             types.contains(NSPasteboard.PasteboardType("public.file-url")) || 
                             types.contains(NSPasteboard.PasteboardType("NSFilenamesPboardType"))
                
                let hasCustomPaste = !(self.pasteShortcut.character == "v" && self.pasteShortcut.modifiers == .command)
                
                if !isFile && hasCustomPaste { return }
                
                if let last = self.lastPasteTrigger, Date().timeIntervalSince(last) < 1.0 { return }
                if !self.canPasteInFrontmostApp() { return }
                
                self.lastPasteTrigger = Date()
                DispatchQueue.main.async {
                    let data = self.processClipboardData(for: "paste")
                    self.triggerClipboardIndicator(text: data.text, action: "paste", app: data.app, folder: data.folder, size: data.size, isMasked: data.isMasked, rtfData: data.rtfData, htmlData: data.htmlData, imageData: data.imageData, pasteboardData: data.pasteboardData, pasteboardTypes: data.pasteboardTypes)
                }
            }
        }
    }
    
    internal func canPasteInFrontmostApp() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return true }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        
        var menuBar: CFTypeRef?
        if AXUIElementCopyAttributeValue(appElement, kAXMenuBarAttribute as CFString, &menuBar) != .success { return true }
        guard let menuBarRef = menuBar, CFGetTypeID(menuBarRef) == AXUIElementGetTypeID() else { return true }
        let menuBarElement = menuBarRef as! AXUIElement
        
        var menus: CFTypeRef?
        if AXUIElementCopyAttributeValue(menuBarElement, kAXChildrenAttribute as CFString, &menus) != .success { return true }
        guard let menuItems = menus as? [AXUIElement] else { return true }
        
        for item in menuItems {
            var title: CFTypeRef?
            if AXUIElementCopyAttributeValue(item, kAXTitleAttribute as CFString, &title) != .success { continue }
            if let titleStr = title as? String {
                let tLower = titleStr.lowercased()
                let isEditMenu = tLower == "edit" || tLower == "edycja" || tLower == "édition" || tLower == "edition" || tLower == "bearbeiten" || tLower == "edición" || tLower == "modifica"
                if !isEditMenu { continue }
                
                var children: CFTypeRef?
                if AXUIElementCopyAttributeValue(item, kAXChildrenAttribute as CFString, &children) != .success { continue }
                guard let editMenuArr = children as? [AXUIElement], let editMenu = editMenuArr.first else { continue }
                
                var editItems: CFTypeRef?
                if AXUIElementCopyAttributeValue(editMenu, kAXChildrenAttribute as CFString, &editItems) != .success { continue }
                guard let items = editItems as? [AXUIElement] else { continue }
                
                for subItem in items {
                    var subTitle: CFTypeRef?
                    if AXUIElementCopyAttributeValue(subItem, kAXTitleAttribute as CFString, &subTitle) != .success { continue }
                    if let subStr = subTitle as? String {
                        let sLower = subStr.lowercased()
                        let isPasteItem = sLower.contains("paste") || sLower.contains("wklej") || sLower.contains("coller") || sLower.contains("einfügen") || sLower.contains("pegar") || sLower.contains("incolla")
                        if isPasteItem {
                            var enabled: CFTypeRef?
                            if AXUIElementCopyAttributeValue(subItem, kAXEnabledAttribute as CFString, &enabled) == .success {
                                if let isEnabled = enabled as? Bool {
                                    return isEnabled
                                }
                            }
                            return true // Fallback
                        }
                    }
                }
            }
        }
        return true // Fallback
    }
}
