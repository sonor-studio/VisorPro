import Cocoa
import Carbon
import ApplicationServices

let standardEventTapCallbackSafeObj: @convention(c) (CGEventTapProxy, CGEventType, CGEvent?, UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? = { proxy, type, event, refcon in
    let manager = MediaKeyManager.shared

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap = manager.getStandardKeyTap() {
            if manager.isTrusted {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
        return event != nil ? Unmanaged.passRetained(event!) : nil
    }

    guard let event = event else { return nil }

    guard type == .keyDown || type == .flagsChanged else {
        return Unmanaged.passRetained(event)
    }

    guard let nsEvent = NSEvent(cgEvent: event) else {
        return Unmanaged.passRetained(event)
    }

    let passthrough = manager.handleStandardKeyEvent(nsEvent, cgEvent: event)
    if !passthrough {
        return nil
    }

    return Unmanaged.passRetained(event)
}

extension MediaKeyManager {
    func start() {
        if !self.isTrusted {
            checkAccessibility()

            if !self.isTrusted {
                return
            }
        }

        startHardwareKeyPolling()
        startSurveyTriggerEngine()

        hasStarted = true
        setupRawCapsLockDetection()
        setupMediaKeyTap()
        setupStandardKeyTap()
    }

    func getStandardKeyTap() -> CFMachPort? {
        return self.standardKeyTap
    }

    func sanitizeModifierKeys() {
        let forbidden = keyboardBrightnessModifier.lowercased()
        if volumeModifierKey.lowercased() == forbidden {
            volumeModifierKey = "none"
        }
        if brightnessModifierKey.lowercased() == forbidden {
            brightnessModifierKey = "none"
        }
        if keyboardBrightnessFastModifier.lowercased() == forbidden {
            keyboardBrightnessFastModifier = "none"
        }
    }

    func isModifierPressed(_ modifier: String, flags: CGEventFlags) -> Bool {
        switch modifier.lowercased() {
        case "option":
            return flags.contains(.maskAlternate)
        case "control":
            return flags.contains(.maskControl)
        case "command":
            return flags.contains(.maskCommand)
        default:
            return false
        }
    }

    func handleStandardKeyEvent(_ event: NSEvent, cgEvent: CGEvent) -> Bool {
        return DispatchQueue.main.sync {
            // Bypass synthetic paste events posted by VisorPro
            if self.isSimulatingPaste || cgEvent.getIntegerValueField(.eventSourceUserData) == 0x56505354 {
                return true
            }

            if event.type == .flagsChanged {
                // Check if user was cycling clipboard history and released the modifier key
                if self.isClipboardCycling {
                    let currentModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                    if !currentModifiers.contains(self.activeCycleModifier) {
                        self.finishClipboardCycling()
                    }
                }

                if event.keyCode == 57 { // 57 is kVK_CapsLock
                    if cgEvent.getIntegerValueField(.eventSourceUserData) != 12345 {
                        let isOn = event.modifierFlags.contains(.capsLock)
                        DispatchQueue.main.async {
                            if self.enableKeyboard {
                                self.isCapsLockOn = isOn
                                if !self.useSystemOSD {
                                    self.lastAction = "Caps Lock: \(isOn ? "On" : "Off")"
                                }
                                self.triggerCapsLockIndicator(isOn: isOn)
                            }
                        }
                    }
                    return true
                }
            } else if event.type == .keyDown {
                // Intercept standard function keys for media (F8 Play/Pause, F7 Prev, F9 Next)
                if event.keyCode == 100 { // F8 Play/Pause
                    if self.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                            self?.mediaObserver?.toggleOrFetchCurrentState(triggerNotification: true)
                        }
                    }
                } else if event.keyCode == 98 || event.keyCode == 101 { // F7 Prev, F9 Next
                    if self.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                            self?.mediaObserver?.fetchCurrentState(triggerNotification: true)
                        }
                    }
                }

                // Handle active clipboard cycling
                if self.isClipboardCycling {
                    if event.keyCode == 53 { // Escape cancels cycling
                        self.cancelClipboardCycling()
                        return false
                    }

                    let eventModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                    let char = event.charactersIgnoringModifiers?.lowercased() ?? ""

                    if char == self.activeCycleChar {
                        if !event.isARepeat {
                            let backwards = eventModifiers.contains(.shift)
                            self.cycleToNextClipboardItem(backwards: backwards)
                        }
                        return false
                    }

                    if event.keyCode == 125 { // Down arrow
                        self.cycleToNextClipboardItem(backwards: false)
                        return false
                    }
                    if event.keyCode == 126 { // Up arrow
                        self.cycleToNextClipboardItem(backwards: true)
                        return false
                    }

                    // Any other key while cycling cancels cycle mode and passes event through
                    self.cancelClipboardCycling()
                    return true
                }

                let eventModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
                let char = event.charactersIgnoringModifiers?.lowercased() ?? ""

                if self.isRecordingLastOverlayShortcut {
                    var str = ""
                    if eventModifiers.contains(.command) { str += "@" }
                    if eventModifiers.contains(.control) { str += "^" }
                    if eventModifiers.contains(.option) { str += "~" }
                    if eventModifiers.contains(.shift) { str += "$" }
                    if char != "" { str += char }
                    self.lastOverlayShortcutString = str
                    self.isRecordingLastOverlayShortcut = false
                    return false // block event
                }

                if !self.lastOverlayShortcutString.isEmpty {
                    let shortcut = self.parseShortcut(self.lastOverlayShortcutString)
                    if eventModifiers == shortcut.modifiers && char == shortcut.character.lowercased() {
                        if self.canShowLastOverlay {
                            self.showLastViewedOverlay()
                        }
                        return false // block event
                    }
                }

                if self.enableClipboard || self.enableKeyboard {
                    let isCustomCopy = (eventModifiers == self.copyShortcut.modifiers && char == self.copyShortcut.character.lowercased())
                    let isNativeCopy = (eventModifiers == .command && char == "c")

                    let isCustomPaste = (eventModifiers == self.pasteShortcut.modifiers && char == self.pasteShortcut.character.lowercased())
                    let isNativePaste = (eventModifiers == .command && char == "v")

                    let isCustomCut = (eventModifiers == self.cutShortcut.modifiers && char == self.cutShortcut.character.lowercased())
                    let isNativeCut = (eventModifiers == .command && char == "x")

                    if isCustomCopy || isNativeCopy {
                        self.isProgrammaticPasteboardChange = false
                        self.pendingClipboardAction = "copy"
                        self.pendingClipboardActionTimestamp = Date()
                    } else if isCustomPaste || isNativePaste {
                        guard self.enableClipboard else { return true }
                        let types = NSPasteboard.general.types ?? []
                        let isFile = types.contains(.fileURL) ||
                                     types.contains(NSPasteboard.PasteboardType("public.file-url")) ||
                                     types.contains(NSPasteboard.PasteboardType("NSFilenamesPboardType"))

                        let hasCustomPaste = !(self.pasteShortcut.character == "v" && self.pasteShortcut.modifiers == .command)

                        if isFile {
                            if !isNativePaste { return true }
                        } else if hasCustomPaste && !isCustomPaste {
                            return true
                        }

                        if !self.canPasteInFrontmostApp() {
                            return true
                        }

                        if self.clipboardCyclePasteEnabled {
                            let modifier = isCustomPaste ? self.pasteShortcut.modifiers : .command
                            let charToCycle = isCustomPaste ? self.pasteShortcut.character.lowercased() : "v"
                            if self.startClipboardCycling(shortcutModifiers: modifier, cycleChar: charToCycle) {
                                return false // Intercept so target app does not paste immediately!
                            }
                        }

                        self.pendingClipboardAction = "paste"
                        self.pendingClipboardActionTimestamp = Date()
                        self.lastPasteTrigger = Date()
                        let data = self.processClipboardData(for: "paste")
                        self.triggerClipboardIndicator(
                            text: data.text,
                            action: "paste",
                            app: data.app,
                            folder: data.folder,
                            size: data.size,
                            isMasked: data.isMasked,
                            rtfData: data.rtfData,
                            htmlData: data.htmlData,
                            imageData: data.imageData,
                            pasteboardData: data.pasteboardData,
                            pasteboardTypes: data.pasteboardTypes
                        )
                    } else if isCustomCut || isNativeCut {
                        self.isProgrammaticPasteboardChange = false
                        self.pendingClipboardAction = "cut"
                        self.pendingClipboardActionTimestamp = Date()
                    }
                }
            }

            return true
        }
    }

    func setupStandardKeyTap() {
        guard hasStarted else { return }

        if let tap = standardKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }

        let runLoopToStop = self.standardKeyRunLoop
        let sourceToRemove = self.standardKeyRunLoopSource

        self.standardKeyTap = nil
        self.standardKeyRunLoopSource = nil
        self.standardKeyRunLoop = nil

        if let runLoop = runLoopToStop {
            if let source = sourceToRemove {
                CFRunLoopRemoveSource(runLoop, source, .defaultMode)
            }
            CFRunLoopStop(runLoop)
        }

        guard self.isTrusted else { return }

        let eventMask = CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue))

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let callback = unsafeBitCast(standardEventTapCallbackSafeObj, to: CGEventTapCallBack.self)
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: callback,
            userInfo: selfPtr
        ) else {
            return
        }

        self.standardKeyTap = tap

        self.standardKeyThread = Thread { [weak self] in
            let currentRunLoop = CFRunLoopGetCurrent()
            let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

            DispatchQueue.main.async {
                guard let self = self else { return }
                if self.standardKeyTap == tap {
                    self.standardKeyRunLoop = currentRunLoop
                    self.standardKeyRunLoopSource = source
                }
            }

            if let source = source {
                CFRunLoopAddSource(currentRunLoop, source, .defaultMode)
                CGEvent.tapEnable(tap: tap, enable: true)
                CFRunLoopRun()
            }
        }
        self.standardKeyThread?.name = "VisorProStandardKeyTapThread"
        self.standardKeyThread?.start()
    }

    func setupMediaKeyTap() {
        guard hasStarted else { return }

        if let tap = mediaKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = mediaKeyRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        mediaKeyTap = nil
        mediaKeyRunLoopSource = nil

        // Only enable tap when at least one media/HUD key feature is enabled and native OSD is not selected
        guard (enableVolume || enableBrightness || enableKeyboardBrightness || enableMediaNotification) && !useSystemOSD && self.isTrusted else {
            return
        }

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let mediaEventMask = 1 << CGEventType(rawValue: UInt32(NX_SYSDEFINED))!.rawValue

        let mediaCallbackSafeObj: @convention(c) (CGEventTapProxy, CGEventType, CGEvent?, UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? = { proxy, type, event, refcon in
            let manager = Unmanaged<MediaKeyManager>.fromOpaque(refcon!).takeUnretainedValue()

            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = manager.mediaKeyTap {
                    if checkAXIsProcessTrustedReliably() {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    } else {
                        DispatchQueue.main.async {
                            manager.isTrusted = false
                        }
                    }
                }
                return event != nil ? Unmanaged.passRetained(event!) : nil
            }

            guard let event = event else { return nil }

            guard type == CGEventType(rawValue: UInt32(NX_SYSDEFINED))! else { return Unmanaged.passRetained(event) }
            guard let nsEvent = NSEvent(cgEvent: event), nsEvent.type == .systemDefined else { return Unmanaged.passRetained(event) }

            if nsEvent.subtype.rawValue == 8 { // NX_SUBTYPE_AUX_CONTROL_BUTTONS
                let data1 = nsEvent.data1
                let keyCode = (data1 & 0xFFFF0000) >> 16
                let keyFlags = data1 & 0x0000FFFF
                let keyState = (keyFlags & 0xFF00) >> 8
                let isKeyDown = (keyState == 0x0A)

                let flags = event.flags

                let NX_KEYTYPE_SOUND_UP = 0
                let NX_KEYTYPE_SOUND_DOWN = 1
                let NX_KEYTYPE_BRIGHTNESS_UP = 2
                let NX_KEYTYPE_BRIGHTNESS_DOWN = 3
                let NX_KEYTYPE_MUTE = 7
                let NX_KEYTYPE_PLAY = 16
                let NX_KEYTYPE_NEXT = 17
                let NX_KEYTYPE_PREVIOUS = 18
                let NX_KEYTYPE_ILLUMINATION_UP = 21
                let NX_KEYTYPE_ILLUMINATION_DOWN = 22

                let isVolumeKey = (keyCode == NX_KEYTYPE_SOUND_UP || keyCode == NX_KEYTYPE_SOUND_DOWN || keyCode == NX_KEYTYPE_MUTE)
                let isBrightnessKey = (keyCode == NX_KEYTYPE_BRIGHTNESS_UP || keyCode == NX_KEYTYPE_BRIGHTNESS_DOWN)
                let isKeyboardIlluminationKey = (keyCode == NX_KEYTYPE_ILLUMINATION_UP || keyCode == NX_KEYTYPE_ILLUMINATION_DOWN)

                // --- Passthrough: Volume disabled ---
                if isVolumeKey && !manager.enableVolume {
                    return Unmanaged.passRetained(event)
                }

                // --- Passthrough: Brightness disabled ---
                if isBrightnessKey && !manager.enableBrightness {
                    // If keyboard brightness is enabled and activation modifier is pressed,
                    // do not passthrough — let main handler handle keyboard brightness
                    let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)

                    if !(manager.enableKeyboardBrightness && hasKbdActivation) {
                        return Unmanaged.passRetained(event)
                    }
                }

                // --- Passthrough: Keyboard illumination disabled ---
                if isKeyboardIlluminationKey && !manager.enableKeyboardBrightness {
                    return Unmanaged.passRetained(event)
                }

                // --- Passthrough: Media keys (Play, Next, Previous, Fast, Rewind) ---
                // Allow macOS to natively dispatch media keys to Google Chrome, Safari, VLC, QuickTime, Spotify, Music
                let NX_KEYTYPE_FAST = 19
                let NX_KEYTYPE_REWIND = 20
                if keyCode == NX_KEYTYPE_PLAY || keyCode == NX_KEYTYPE_NEXT || keyCode == NX_KEYTYPE_PREVIOUS || keyCode == NX_KEYTYPE_FAST || keyCode == NX_KEYTYPE_REWIND {
                    if isKeyDown && manager.enableMediaNotification {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak manager] in
                            if keyCode == NX_KEYTYPE_PLAY {
                                manager?.mediaObserver?.toggleOrFetchCurrentState(triggerNotification: true)
                            } else {
                                manager?.mediaObserver?.fetchCurrentState(triggerNotification: true)
                            }
                        }
                    }
                    return Unmanaged.passRetained(event)
                }

                if isVolumeKey || isBrightnessKey || isKeyboardIlluminationKey {
                    if isKeyDown {
                        DispatchQueue.main.async {
                            if keyCode == NX_KEYTYPE_SOUND_UP {
                                manager.lastAction = "Volume up"
                                let isFast = manager.isModifierPressed(manager.volumeModifierKey, flags: flags)
                                let customStep = isFast ? manager.volumeModifierStep : nil
                                VolumeManager.shared.increaseVolume(step: customStep) { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_SOUND_DOWN {
                                manager.lastAction = "Volume down"
                                let isFast = manager.isModifierPressed(manager.volumeModifierKey, flags: flags)
                                let customStep = isFast ? manager.volumeModifierStep : nil
                                VolumeManager.shared.decreaseVolume(step: customStep) { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_MUTE {
                                VolumeManager.shared.toggleMute { vol, muted in
                                    manager.currentVolume = vol
                                    manager.isMuted = muted
                                    manager.lastAction = muted ? "Muted" : "Unmuted"
                                    manager.triggerVolumeIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_BRIGHTNESS_UP {
                                let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)

                                if manager.enableKeyboardBrightness && hasKbdActivation {
                                    manager.lastAction = "Keyboard brightness up"
                                    let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                    let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                    KeyboardBrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                        manager.currentKeyboardBrightness = newBright
                                        manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                    }
                                } else {
                                    manager.lastAction = "Brightness up"
                                    let isFast = manager.isModifierPressed(manager.brightnessModifierKey, flags: flags)
                                    let customStep = isFast ? manager.brightnessModifierStep : nil
                                    BrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                        manager.currentBrightness = newBright
                                        manager.triggerBrightnessIndicator(playSound: true)
                                    }
                                }
                            } else if keyCode == NX_KEYTYPE_BRIGHTNESS_DOWN {
                                let hasKbdActivation = manager.isModifierPressed(manager.keyboardBrightnessModifier, flags: flags)

                                if manager.enableKeyboardBrightness && hasKbdActivation {
                                    manager.lastAction = "Keyboard brightness down"
                                    let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                    let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                    KeyboardBrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                        manager.currentKeyboardBrightness = newBright
                                        manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                    }
                                } else {
                                    manager.lastAction = "Brightness down"
                                    let isFast = manager.isModifierPressed(manager.brightnessModifierKey, flags: flags)
                                    let customStep = isFast ? manager.brightnessModifierStep : nil
                                    BrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                        manager.currentBrightness = newBright
                                        manager.triggerBrightnessIndicator(playSound: true)
                                    }
                                }
                            } else if keyCode == NX_KEYTYPE_ILLUMINATION_UP {
                                manager.lastAction = "Keyboard brightness up"
                                let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                KeyboardBrightnessManager.shared.increaseBrightness(step: customStep) { newBright in
                                    manager.currentKeyboardBrightness = newBright
                                    manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                }
                            } else if keyCode == NX_KEYTYPE_ILLUMINATION_DOWN {
                                manager.lastAction = "Keyboard brightness down"
                                let isFast = manager.isModifierPressed(manager.keyboardBrightnessFastModifier, flags: flags)
                                let customStep = isFast ? manager.keyboardBrightnessModifierStep : nil
                                KeyboardBrightnessManager.shared.decreaseBrightness(step: customStep) { newBright in
                                    manager.currentKeyboardBrightness = newBright
                                    manager.triggerKeyboardBrightnessIndicator(playSound: true)
                                }
                            }
                        }
                    }
                    // Return nil for both key down AND key up!
                    // macOS Sequoia handles HUD triggers differently, and passing key-up triggers the native HUD.
                    return nil
                }
            }
            return Unmanaged.passRetained(event)
        }

        let callback = unsafeBitCast(mediaCallbackSafeObj, to: CGEventTapCallBack.self)
        mediaKeyTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mediaEventMask),
            callback: callback,
            userInfo: selfPtr
        )

        if let tap = mediaKeyTap {
            mediaKeyRunLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            if let source = mediaKeyRunLoopSource {
                CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
    }

    func stopEventTaps() {
        if let tap = mediaKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = mediaKeyRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        mediaKeyTap = nil
        mediaKeyRunLoopSource = nil

        if let tap = standardKeyTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        let runLoopToStop = self.standardKeyRunLoop
        let sourceToRemove = self.standardKeyRunLoopSource

        self.standardKeyTap = nil
        self.standardKeyRunLoopSource = nil
        self.standardKeyRunLoop = nil

        if let runLoop = runLoopToStop {
            if let source = sourceToRemove {
                CFRunLoopRemoveSource(runLoop, source, .defaultMode)
            }
            CFRunLoopStop(runLoop)
        }

        if let rawManager = rawHIDManager {
            IOHIDManagerClose(rawManager, IOOptionBits(kIOHIDOptionsTypeNone))
            self.rawHIDManager = nil
        }
    }
}
