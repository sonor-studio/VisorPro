import Foundation

extension FocusObserver {

    // MARK: - Mode Configuration Loading

    func loadModeConfigurations() {
        var byId: [String: ModeConfig] = [
            "com.apple.donotdisturb.mode.default": ModeConfig(name: "Do Not Disturb", colorName: "systemIndigoColor", symbol: "moon.fill"),
            "com.apple.donotdisturb.mode.sleep": ModeConfig(name: "Sleep", colorName: "systemMintColor", symbol: "bed.double.fill"),
            "com.apple.focus.mode.sleep": ModeConfig(name: "Sleep", colorName: "systemMintColor", symbol: "bed.double.fill"),
            "com.apple.donotdisturb.mode.work": ModeConfig(name: "Work", colorName: "systemTealColor", symbol: "briefcase.fill"),
            "com.apple.donotdisturb.mode.personal": ModeConfig(name: "Personal", colorName: "systemPurpleColor", symbol: "person.fill"),
            "com.apple.donotdisturb.mode.driving": ModeConfig(name: "Driving", colorName: "systemIndigoColor", symbol: "car.fill"),
            "com.apple.donotdisturb.mode.fitness": ModeConfig(name: "Fitness", colorName: "systemOrangeColor", symbol: "figure.run"),
            "com.apple.donotdisturb.mode.gaming": ModeConfig(name: "Gaming", colorName: "systemPurpleColor", symbol: "gamecontroller.fill"),
            "com.apple.donotdisturb.mode.reading": ModeConfig(name: "Reading", colorName: "systemYellowColor", symbol: "book.closed.fill"),
            "com.apple.focus.reduce-interruptions": ModeConfig(name: "Reduce Interruptions", colorName: "reduceInterruptionsColor", symbol: "apple.intelligence")
        ]
        var byName: [String: ModeConfig] = [
            "do not disturb": ModeConfig(name: "Do Not Disturb", colorName: "systemIndigoColor", symbol: "moon.fill"),
            "nie przeszkadzać": ModeConfig(name: "Do Not Disturb", colorName: "systemIndigoColor", symbol: "moon.fill"),
            "sleep": ModeConfig(name: "Sleep", colorName: "systemMintColor", symbol: "bed.double.fill"),
            "sen": ModeConfig(name: "Sleep", colorName: "systemMintColor", symbol: "bed.double.fill"),
            "work": ModeConfig(name: "Work", colorName: "systemTealColor", symbol: "briefcase.fill"),
            "praca": ModeConfig(name: "Work", colorName: "systemTealColor", symbol: "briefcase.fill"),
            "personal": ModeConfig(name: "Personal", colorName: "systemPurpleColor", symbol: "person.fill"),
            "osobisty": ModeConfig(name: "Personal", colorName: "systemPurpleColor", symbol: "person.fill"),
            "fitness": ModeConfig(name: "Fitness", colorName: "systemOrangeColor", symbol: "figure.run"),
            "trening": ModeConfig(name: "Fitness", colorName: "systemOrangeColor", symbol: "figure.run"),
            "reduce interruptions": ModeConfig(name: "Reduce Interruptions", colorName: "reduceInterruptionsColor", symbol: "apple.intelligence")
        ]

        guard let data = try? Data(contentsOf: URL(fileURLWithPath: configPath)),
              let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
              let dataArray = json["data"] as? [[String: Any]],
              let firstData = dataArray.first,
              let configs = firstData["modeConfigurations"] as? [String: Any] else {
            self.modeConfigsCache = byId
            self.modeConfigsByName = byName
            return
        }

        for (identifier, configData) in configs {
            guard let configDict = configData as? [String: Any] else { continue }
            let mode = configDict["mode"] as? [String: Any] ?? [:]

            let rawName = (mode["name"] as? String) ?? (configDict["name"] as? String) ?? (mode["localizedName"] as? String) ?? ""
            let lowerRaw = rawName.lowercased()
            let lowerId = identifier.lowercased()
            let isReduceInterruptions = lowerRaw == "_gm" || lowerRaw.contains("reduce") || lowerRaw.contains("interrupt") || lowerRaw.contains("redukuj") || lowerId.contains("reduce") || lowerId.contains("interrupt") || lowerId.contains("_gm")

            let name: String
            let symbol: String
            let colorName: String

            if isReduceInterruptions {
                name = "Reduce Interruptions"
                symbol = "apple.intelligence"
                colorName = "reduceInterruptionsColor"
            } else if lowerRaw == "itunes u" || lowerRaw == "itunes" || lowerId.contains("itunes") {
                // Apple's legacy internal template identifier for the School / Education Focus mode
                let isPolish = Locale.current.language.languageCode?.identifier == "pl" || Locale.preferredLanguages.first?.hasPrefix("pl") == true
                name = isPolish ? "Szkoła" : "School"
                symbol = "graduationcap.fill"
                colorName = "systemYellowColor"
            } else {
                name = rawName.isEmpty ? "Focus" : rawName
                let rawSymbol = mode["symbolImageName"] as? String ?? ""
                symbol = (rawSymbol.isEmpty || rawSymbol == "_gm" || rawSymbol.contains("gm")) ? (rawSymbol == "_gm" ? "apple.intelligence" : "moon.fill") : rawSymbol
                colorName = mode["tintColorName"] as? String ?? "systemIndigoColor"
            }

            let config = ModeConfig(name: name, colorName: colorName, symbol: symbol)

            // Map by all possible identifiers (UUID, domain key, lowercase variants)
            byId[identifier] = config
            byId[identifier.lowercased()] = config
            if let modeId = mode["identifier"] as? String {
                byId[modeId] = config
                byId[modeId.lowercased()] = config
            }
            if let modeId2 = mode["modeIdentifier"] as? String {
                byId[modeId2] = config
                byId[modeId2.lowercased()] = config
            }
            if let uuid = configDict["identifier"] as? String {
                byId[uuid] = config
                byId[uuid.lowercased()] = config
            }

            byName[name.lowercased()] = config
            if !rawName.isEmpty {
                byName[rawName.lowercased()] = config
            }
            if lowerRaw == "itunes u" || lowerRaw == "itunes" {
                byName["itunes u"] = config
                byName["szkoła"] = config
                byName["school"] = config
            }
            if isReduceInterruptions {
                byId["com.apple.focus.reduce-interruptions"] = config
                byName["_gm"] = config
                byName["reduce interruptions"] = config
            }
        }

        self.modeConfigsCache = byId
        self.modeConfigsByName = byName
    }

    // MARK: - Appearance Resolution

    private func fallbackPreset(for lowerModeName: String) -> (color: String, symbol: String) {
        if lowerModeName.contains("reduce") || lowerModeName.contains("interrupt") || lowerModeName.contains("redukuj") || lowerModeName.contains("zakłócenia") || lowerModeName == "_gm" {
            return ("reduceInterruptionsColor", "apple.intelligence")
        } else if lowerModeName.contains("disturb") || lowerModeName.contains("nie przeszkadzać") || lowerModeName == "focus" {
            return ("systemIndigoColor", "moon.fill")
        } else if lowerModeName.contains("work") || lowerModeName.contains("praca") {
            return ("systemTealColor", "briefcase.fill")
        } else if lowerModeName.contains("sleep") || lowerModeName.contains("sen") || lowerModeName.contains("bedtime") {
            return ("systemMintColor", "bed.double.fill")
        } else if lowerModeName.contains("personal") || lowerModeName.contains("osobisty") {
            return ("systemPurpleColor", "person.fill")
        } else if lowerModeName.contains("fitness") || lowerModeName.contains("trening") || lowerModeName.contains("running") || lowerModeName.contains("workout") {
            return ("systemOrangeColor", "figure.run")
        } else if lowerModeName.contains("school") || lowerModeName.contains("study") || lowerModeName.contains("szkoła") || lowerModeName.contains("nauka") || lowerModeName.contains("itunes") {
            return ("systemYellowColor", "graduationcap.fill")
        } else if lowerModeName.contains("reading") || lowerModeName.contains("czytanie") {
            return ("systemYellowColor", "book.closed.fill")
        } else if lowerModeName.contains("gaming") || lowerModeName.contains("gry") {
            return ("systemPurpleColor", "gamecontroller.fill")
        } else if lowerModeName.contains("driving") || lowerModeName.contains("kierowanie") || lowerModeName.contains("samochód") {
            return ("systemIndigoColor", "car.fill")
        }
        return ("systemIndigoColor", "moon.fill")
    }

    func getColorName(for modeName: String) -> String {
        let lower = modeName.lowercased()
        if let configColor = modeConfigsByName[lower]?.colorName {
            return configColor
        }
        return fallbackPreset(for: lower).color
    }

    func getSymbol(for modeName: String) -> String {
        let lower = modeName.lowercased()
        if let configSymbol = modeConfigsByName[lower]?.symbol {
            return configSymbol
        }
        return fallbackPreset(for: lower).symbol
    }

    // MARK: - Assertions Database Status Parsing

    /// Standard Focus Status (Non-Detailed Mode).
    /// Determines whether Focus is active via assertion presence or file size heuristics without reading mode configs or schedules.
    func getStandardFocusStatus() -> (isActive: Bool, modeName: String, colorName: String, symbol: String, details: MediaKeyManager.ActiveFocusDetails?) {
        let isFocusActive: Bool

        if canReadAssertionsFile() {
            // Check if there are active assertion records in Assertions.json without parsing details
            if let data = try? Data(contentsOf: URL(fileURLWithPath: assertionsPath)),
               let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
               let dataArray = json["data"] as? [[String: Any]],
               let firstData = dataArray.first,
               let assertions = firstData["storeAssertionRecords"] as? [[String: Any]] {
                isFocusActive = !assertions.isEmpty
            } else {
                isFocusActive = false
            }
        } else if let currentSize = getAssertionsSize() {
            let lastSize = lastSeenSize ?? currentSize
            if let base = baselineOffSize {
                if !lastFocusActive {
                    // Currently OFF: requires a noticeable jump upwards (at least 200 bytes) to turn ON
                    if currentSize >= base + 200 || currentSize >= lastSize + 200 {
                        isFocusActive = true
                        baselineOnSize = currentSize
                    } else {
                        isFocusActive = false
                        // Allow subtle downward drift of baseline
                        if currentSize < base {
                            baselineOffSize = currentSize
                        }
                    }
                } else {
                    // Currently ON: turns OFF if it returns near baseline OFF or drops significantly
                    if currentSize <= base + 80 || currentSize <= lastSize - 200 {
                        isFocusActive = false
                        baselineOffSize = currentSize
                    } else {
                        isFocusActive = true
                        if let onBase = baselineOnSize, currentSize > onBase {
                            baselineOnSize = currentSize
                        }
                    }
                }
            } else {
                // Initial baseline: default to OFF and set this as the baseline OFF size
                baselineOffSize = currentSize
                isFocusActive = false
            }
        } else {
            isFocusActive = lastFocusActive
        }

        return (isFocusActive, "Focus", "systemIndigoColor", "moon.fill", nil)
    }

    func getAssertionsSize() -> UInt64? {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: assertionsPath) else { return nil }
        return attrs[.size] as? UInt64
    }

    func canReadAssertionsFile() -> Bool {
        return FileManager.default.isReadableFile(atPath: assertionsPath)
    }

    /// Parses Assertions.json to find if there is an active assertion, filtering out expired records.
    func getDetailedFocusStatus() -> (isActive: Bool, modeName: String, colorName: String, symbol: String, details: MediaKeyManager.ActiveFocusDetails?) {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: assertionsPath)),
              let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
              let dataArray = json["data"] as? [[String: Any]],
              let firstData = dataArray.first else {
            let fallbackOffName = (self.lastModeName.isEmpty || self.lastModeName.lowercased() == "focus") ? "Do Not Disturb" : self.lastModeName
            return (false, fallbackOffName, self.lastFocusColorName, self.lastFocusSymbol, nil)
        }

        if let assertions = firstData["storeAssertionRecords"] as? [[String: Any]], !assertions.isEmpty {
            // Sort assertions by assertionStartDateTimestamp descending so that the latest activated Focus mode is evaluated first
            let sortedAssertions = assertions.sorted { a, b in
                let timeA = a["assertionStartDateTimestamp"] as? Double ?? 0
                let timeB = b["assertionStartDateTimestamp"] as? Double ?? 0
                return timeA > timeB
            }

            for activeAssertion in sortedAssertions {
                guard let details = activeAssertion["assertionDetails"] as? [String: Any],
                      let modeIdentifier = details["assertionDetailsModeIdentifier"] as? String else {
                    continue
                }

                // Check if assertion has an end date that has already passed
                if let endTimestamp = details["assertionDetailsUserVisibleEndDate"] as? Double {
                    let endDate = Date(timeIntervalSinceReferenceDate: endTimestamp)
                    if endDate < Date() {
                        continue
                    }
                } else if let lifetime = details["assertionDetailsLifetime"] as? [String: Any],
                          let endTimestamp = lifetime["assertionDetailsDateIntervalLifetimeEndDateTimestamp"] as? Double {
                    let endDate = Date(timeIntervalSinceReferenceDate: endTimestamp)
                    if endDate < Date() {
                        continue
                    }
                }

                var focusDetails = MediaKeyManager.ActiveFocusDetails()

                if let startTimestamp = activeAssertion["assertionStartDateTimestamp"] as? Double {
                    focusDetails.startDate = Date(timeIntervalSinceReferenceDate: startTimestamp)
                }
                if let endTimestamp = details["assertionDetailsUserVisibleEndDate"] as? Double {
                    focusDetails.endDate = Date(timeIntervalSinceReferenceDate: endTimestamp)
                } else if let lifetime = details["assertionDetailsLifetime"] as? [String: Any] {
                    if let endTimestamp = lifetime["assertionDetailsDateIntervalLifetimeEndDateTimestamp"] as? Double {
                        focusDetails.endDate = Date(timeIntervalSinceReferenceDate: endTimestamp)
                    } else if let lifetimeType = lifetime["assertionDetailsLifetimeType"] as? String, lifetimeType == "current-location" {
                        focusDetails.untilLocationLeft = true
                    }
                }
                if let source = activeAssertion["assertionSource"] as? [String: Any] {
                    if let client = source["assertionClientIdentifier"] as? String {
                        let clientLower = client.lowercased()
                        if clientLower.contains("controlcenter") { focusDetails.source = "Control Center" }
                        else if clientLower.contains("schedule") { focusDetails.source = "Schedule" }
                        else if clientLower.contains("sleeping") || clientLower.contains("sleep") || clientLower.contains("bedtime") { focusDetails.source = "Sleep Schedule" }
                        else if clientLower.contains("workout") || clientLower.contains("fitness") { focusDetails.source = "Workout Trigger" }
                        else if clientLower.contains("activity-manager") { focusDetails.source = "System Activity" }
                        else if clientLower.contains("intents") { focusDetails.source = "Shortcuts App" }
                        else { focusDetails.source = client }
                    }
                    if source["assertionSourceDeviceIdentifier"] as? String != nil {
                        focusDetails.device = "Other Device"
                    } else {
                        focusDetails.device = "This Mac"
                    }
                }

                let cleanModeId = modeIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)

                // 1. Direct configuration lookup by identifier (exact or lowercased)
                if let config = modeConfigsCache[cleanModeId] ?? modeConfigsCache[cleanModeId.lowercased()] {
                    return resolveConfigMatch(config, details: focusDetails)
                }

                // 2. If not found in cache, reload mode configurations from disk
                loadModeConfigurations()
                if let config = modeConfigsCache[cleanModeId] ?? modeConfigsCache[cleanModeId.lowercased()] {
                    return resolveConfigMatch(config, details: focusDetails)
                }

                // 3. Fallback to standard preset domain / keyword heuristics if custom config wasn't mapped
                let lowerId = cleanModeId.lowercased()
                if lowerId.contains("reduce") || lowerId.contains("interrupt") || lowerId.contains("_gm") {
                    return (true, "Reduce Interruptions", "reduceInterruptionsColor", "apple.intelligence", focusDetails)
                } else if lowerId.contains("sleep") || lowerId.contains("bedtime") || lowerId.contains("sen") {
                    return (true, "Sleep", "systemMintColor", "bed.double.fill", focusDetails)
                } else if lowerId.contains("fitness") || lowerId.contains("running") || lowerId.contains("trening") || lowerId.contains("workout") {
                    return (true, "Fitness", "systemOrangeColor", "figure.run", focusDetails)
                } else if lowerId.contains("itunes") || lowerId.contains("school") || lowerId.contains("szkoła") || lowerId.contains("study") {
                    let isPolish = Locale.current.language.languageCode?.identifier == "pl" || Locale.preferredLanguages.first?.hasPrefix("pl") == true
                    return (true, isPolish ? "Szkoła" : "School", "systemYellowColor", "graduationcap.fill", focusDetails)
                } else if lowerId.contains("work") || lowerId.contains("praca") {
                    return (true, "Work", "systemTealColor", "briefcase.fill", focusDetails)
                } else if lowerId.contains("personal") || lowerId.contains("osobisty") {
                    return (true, "Personal", "systemPurpleColor", "person.fill", focusDetails)
                } else if lowerId.contains("driving") || lowerId.contains("samochód") || lowerId.contains("kierowanie") {
                    return (true, "Driving", "systemIndigoColor", "car.fill", focusDetails)
                } else if lowerId.contains("reading") || lowerId.contains("czytanie") {
                    return (true, "Reading", "systemYellowColor", "book.closed.fill", focusDetails)
                } else if lowerId.contains("gaming") || lowerId.contains("gry") || lowerId.contains("gra") {
                    return (true, "Gaming", "systemPurpleColor", "gamecontroller.fill", focusDetails)
                } else if lowerId.contains("default") || lowerId.contains("disturb") || lowerId.contains("nie przeszkadzać") {
                    return (true, "Do Not Disturb", "systemIndigoColor", "moon.fill", focusDetails)
                }

                let fallbackName = (self.lastModeName.isEmpty || self.lastModeName.lowercased() == "focus") ? "Do Not Disturb" : self.lastModeName
                let fallbackColor = self.getColorName(for: fallbackName)
                let fallbackSymbol = self.getSymbol(for: fallbackName)
                return (true, fallbackName, fallbackColor, fallbackSymbol, focusDetails)
            }
        }

        let fallbackOffName = (self.lastModeName.isEmpty || self.lastModeName.lowercased() == "focus") ? "Do Not Disturb" : self.lastModeName
        return (false, fallbackOffName, self.lastFocusColorName, self.lastFocusSymbol, nil)
    }

    private func resolveConfigMatch(
        _ config: ModeConfig,
        details: MediaKeyManager.ActiveFocusDetails
    ) -> (isActive: Bool, modeName: String, colorName: String, symbol: String, details: MediaKeyManager.ActiveFocusDetails?) {
        let lowerName = config.name.lowercased()
        let cName = (lowerName == "_gm" || lowerName.contains("reduce") || lowerName.contains("interrupt")) ? "Reduce Interruptions" : config.name
        let cSymbol = (config.symbol == "_gm" || cName == "Reduce Interruptions") ? "apple.intelligence" : config.symbol
        return (true, cName, config.colorName, cSymbol, details)
    }
}
