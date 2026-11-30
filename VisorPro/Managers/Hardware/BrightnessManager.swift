import Foundation
import Cocoa

class BrightnessManager {
    static let shared = BrightnessManager()

    private let queue = DispatchQueue(label: "com.visor.brightnessQueue")

    private var DisplayServicesGetBrightness: (@convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32)?
    private var DisplayServicesSetBrightness: (@convention(c) (CGDirectDisplayID, Float) -> Int32)?

    private var cachedBrightness: Float = 0.5
    private var isInitialized: Bool = false

    private var actualHardwareBrightness: Float = 0.5
    private var brightnessAnimationTask: Task<Void, Never>?
    private var pollingTimer: Timer?

    init() {
        let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
        if handle != nil {
            if let getSym = dlsym(handle, "DisplayServicesGetBrightness") {
                typealias GetFunc = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
                DisplayServicesGetBrightness = unsafeBitCast(getSym, to: GetFunc.self)
            }
            if let setSym = dlsym(handle, "DisplayServicesSetBrightness") {
                typealias SetFunc = @convention(c) (CGDirectDisplayID, Float) -> Int32
                DisplayServicesSetBrightness = unsafeBitCast(setSym, to: SetFunc.self)
            }
        }

        queue.async {
            var brightness: Float = 0.5
            if let getFunc = self.DisplayServicesGetBrightness {
                let _ = getFunc(CGMainDisplayID(), &brightness)
            }
            DispatchQueue.main.async {
                self.cachedBrightness = brightness
                self.actualHardwareBrightness = brightness
                self.isInitialized = true
            }
        }
    }

    func fetchCurrentBrightness(completion: @escaping (Int) -> Void) {
        queue.async {
            var brightness: Float = 0.5
            if let getFunc = self.DisplayServicesGetBrightness {
                let _ = getFunc(CGMainDisplayID(), &brightness)
            }

            DispatchQueue.main.async {
                self.cachedBrightness = brightness
                self.actualHardwareBrightness = brightness
                self.isInitialized = true

                completion(Int(brightness * 100))
            }
        }
    }

    func startPolling() {
        guard pollingTimer == nil else { return }
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.queue.async {
                var currentSystemBrightness: Float = self.cachedBrightness
                if let getFunc = self.DisplayServicesGetBrightness {
                    let _ = getFunc(CGMainDisplayID(), &currentSystemBrightness)
                }

                if abs(currentSystemBrightness - self.actualHardwareBrightness) > 0.015 {
                    if self.actualHardwareBrightness > 1.0 {
                        // Completely ignore polling when operating in XDR (above SDR).
                        // macOS native API will never report > 1.0 and its clamping and rounding (e.g., 0.98) ruins the state sync.
                    } else {
                        DispatchQueue.main.async {
                            self.cachedBrightness = currentSystemBrightness
                            self.actualHardwareBrightness = currentSystemBrightness

                            OverlayStateRelay.shared.currentBrightness = Int(currentSystemBrightness * 100)
                        }
                    }
                }
            }
        }
    }

    func stopPolling() {
        pollingTimer?.invalidate()
        pollingTimer = nil
    }

    private func applyBrightnessSmoothly(to target: Float) {
        brightnessAnimationTask?.cancel()
        brightnessAnimationTask = Task { @MainActor [weak self] in
            guard let self = self else { return }

            if target <= 0.0 {
                self.queue.async {
                    if let setFunc = self.DisplayServicesSetBrightness {
                        let _ = setFunc(CGMainDisplayID(), 0.0)
                    }
                }
                self.actualHardwareBrightness = 0.0
                return
            }

            let start = self.actualHardwareBrightness
            let diff = target - start
            guard abs(diff) > 0.001 else { return }

            let duration: TimeInterval = 0.15
            let steps = 10
            let stepDuration = UInt64((duration / Double(steps)) * 1_000_000_000)

            for i in 1...steps {
                if Task.isCancelled { break }
                let progress = Float(i) / Float(steps)
                let current = start + (diff * progress)

                self.queue.async {
                    if let setFunc = self.DisplayServicesSetBrightness {
                        let _ = setFunc(CGMainDisplayID(), current)
                    }
                }
                self.actualHardwareBrightness = current
                try? await Task.sleep(nanoseconds: stepDuration)
            }
            if !Task.isCancelled {
                self.queue.async {
                    if let setFunc = self.DisplayServicesSetBrightness {
                        let _ = setFunc(CGMainDisplayID(), target)
                    }
                }
                self.actualHardwareBrightness = target
            }
        }
    }

    func changeBrightness(increase: Bool, step: Double? = nil, completion: @escaping (Int) -> Void) {
        queue.async {
            DispatchQueue.main.async {
                let defaultBrightnessStep = UserDefaults.standard.object(forKey: "brightnessStep") != nil ? UserDefaults.standard.double(forKey: "brightnessStep") : 6.0
                let effectiveStep = step ?? defaultBrightnessStep
                let stepFloat: Float = Float(effectiveStep) / 100.0

                let current = self.actualHardwareBrightness
                var newBrightness = increase ? current + stepFloat : current - stepFloat
                newBrightness = max(0.0, min(1.0, newBrightness))

                self.cachedBrightness = newBrightness
                completion(Int(newBrightness * 100))

                self.applyBrightnessSmoothly(to: newBrightness)
            }
        }
    }

    func increaseBrightness(step: Double? = nil, completion: @escaping (Int) -> Void) {
        changeBrightness(increase: true, step: step, completion: completion)
    }

    func decreaseBrightness(step: Double? = nil, completion: @escaping (Int) -> Void) {
        changeBrightness(increase: false, step: step, completion: completion)
    }

    func setBrightness(to level: Int, completion: @escaping (Int) -> Void) {
        queue.async {
            DispatchQueue.main.async {
                var newBrightness = Float(level) / 100.0
                newBrightness = max(0.0, min(1.0, newBrightness))

                self.cachedBrightness = newBrightness
                completion(Int(newBrightness * 100))

                self.applyBrightnessSmoothly(to: newBrightness)
            }
        }
    }
}
