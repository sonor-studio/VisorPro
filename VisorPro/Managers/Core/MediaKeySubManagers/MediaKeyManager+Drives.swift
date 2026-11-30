import Foundation
import AppKit
import SwiftUI
import DiskArbitration

extension MediaKeyManager {
    func getMountPoint(for notification: DeviceNotification) -> URL? {
        let keys: [URLResourceKey] = [.volumeIsInternalKey, .volumeTotalCapacityKey]
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: []) ?? []
        let bsdName = notification.details?["BSD Name"]
        let productName = notification.details?["Product"]?.lowercased() ?? ""
        let deviceName = notification.deviceName.lowercased()

        var matchingUrls: [URL] = []

        for url in urls {
            guard url.path.hasPrefix("/Volumes/") else { continue }
            if let session = DASessionCreate(kCFAllocatorDefault),
               let disk = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, url as CFURL) {

                var matched = false

                // 1. Try strict BSD match if available and valid
                if let bsdCStr = DADiskGetBSDName(disk) {
                    let volBsd = String(cString: bsdCStr)
                    if let b = bsdName, b.hasPrefix("disk"), (volBsd == b || volBsd.hasPrefix(b + "s")) {
                        matched = true
                    }
                }

                // 2. Try matching the hardware product name via DiskArbitration
                if !matched, let desc = DADiskCopyDescription(disk) as? [String: Any] {
                    let model = (desc[kDADiskDescriptionDeviceModelKey as String] as? String ?? "").lowercased()
                    let vendor = (desc[kDADiskDescriptionDeviceVendorKey as String] as? String ?? "").lowercased()
                    let combined = "\(vendor) \(model)"

                    if !productName.isEmpty && (combined.contains(productName) || productName.contains(model)) {
                        matched = true
                    } else if !deviceName.isEmpty && deviceName != "usb device" && deviceName != "mass storage" {
                        if combined.contains(deviceName) || deviceName.contains(model) {
                            matched = true
                        }
                    }
                }

                // 3. Try matching the volume name itself as a fallback
                if !matched {
                    let pathLower = url.lastPathComponent.lowercased()
                    if !productName.isEmpty && (pathLower.contains(productName) || productName.contains(pathLower)) {
                        matched = true
                    } else if !deviceName.isEmpty && deviceName != "usb device" && deviceName != "mass storage" {
                        if pathLower.contains(deviceName) || deviceName.contains(pathLower) {
                            matched = true
                        }
                    }
                }

                if matched {
                    matchingUrls.append(url)
                }
            }
        }

        // If multiple partitions matched (e.g. HDD with System Reserved + Data), pick the largest one!
        if matchingUrls.count > 1 {
            return matchingUrls.max { u1, u2 in
                let c1 = (try? u1.resourceValues(forKeys: [.volumeTotalCapacityKey]))?.volumeTotalCapacity ?? 0
                let c2 = (try? u2.resourceValues(forKeys: [.volumeTotalCapacityKey]))?.volumeTotalCapacity ?? 0
                return c1 < c2
            }
        }

        return matchingUrls.first
    }

    func getDeviceNode(for volume: String) -> String? {
        let task = Process()
        task.launchPath = "/usr/sbin/diskutil"
        task.arguments = ["info", "-plist", volume]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
           let deviceNode = plist["DeviceNode"] as? String {
            return deviceNode
        }
        return nil
    }

    func hasOpticalMedia() -> Bool? {
        let task = Process()
        task.launchPath = "/usr/bin/drutil"
        task.arguments = ["status"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: data, encoding: .utf8) {
            if output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
            let lower = output.lowercased()
            if lower.contains("no media inserted") || lower.contains("no media") || lower.contains("empty") {
                return false
            }
            return true
        }
        return nil
    }

    func getDriveCapacity(for notification: DeviceNotification) -> (total: Int, available: Int)? {
        guard let target = getMountPoint(for: notification) else { return nil }
        
        let keys: [URLResourceKey] = [.volumeTotalCapacityKey, .volumeAvailableCapacityKey]
        if let values = try? target.resourceValues(forKeys: Set(keys)),
           let total = values.volumeTotalCapacity, let available = values.volumeAvailableCapacity {
            return (total, available)
        }
        return nil
    }

    func openDrive(for notification: DeviceNotification) {
        if let target = getMountPoint(for: notification) {
            if notification.type == "CD/DVD Drive" {
                let videoTs = target.appendingPathComponent("VIDEO_TS")
                if FileManager.default.fileExists(atPath: videoTs.path) {
                    let task = Process()
                    task.launchPath = "/usr/bin/open"
                    task.arguments = ["-a", "DVD Player"]
                    try? task.run()
                    return
                }
                
                if let files = try? FileManager.default.contentsOfDirectory(atPath: target.path), files.contains(where: { $0.lowercased().hasSuffix(".aiff") || $0.lowercased().hasSuffix(".cda") }) {
                    let task = Process()
                    task.launchPath = "/usr/bin/open"
                    task.arguments = ["-a", "Music"]
                    try? task.run()
                    return
                }
            }
            
            NSWorkspace.shared.open(target)
        }
    }

    func ejectDrive(for notification: DeviceNotification, completion: @escaping (Bool, String?) -> Void = { _,_ in }) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let target = self.getMountPoint(for: notification) else {
                DispatchQueue.main.async { completion(false, nil) }
                return
            }
            
            let deviceNode = self.getDeviceNode(for: target.path)
            let task = Process()
            task.launchPath = "/usr/sbin/diskutil"
            task.arguments = ["unmount", target.path]
            do {
                try task.run()
                task.waitUntilExit()
                DispatchQueue.main.async { completion(task.terminationStatus == 0, deviceNode) }
            } catch {
                DispatchQueue.main.async { completion(false, nil) }
            }
        }
    }

    func mountDrive(deviceNode: String, completion: @escaping (Bool) -> Void = { _ in }) {
        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.launchPath = "/usr/sbin/diskutil"
            task.arguments = ["mount", deviceNode]
            do {
                try task.run()
                task.waitUntilExit()
                DispatchQueue.main.async { completion(task.terminationStatus == 0) }
            } catch {
                DispatchQueue.main.async { completion(false) }
            }
        }
    }

}
