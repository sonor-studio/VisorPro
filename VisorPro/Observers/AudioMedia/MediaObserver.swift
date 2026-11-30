import Cocoa
import Foundation
import CoreAudio

// MARK: - MediaObserver
// Uses macOS's pre-installed /usr/bin/osascript (JXA) to monitor MediaRemote.framework
// with zero Command Line Tools prompt and system rights on Sonoma & Sequoia.
// Runs a low-overhead (300ms sleep) background JXA loop emitting JSON lines over an anonymous Pipe
// whenever media starts, pauses, resumes, or changes track, with duration & elapsed seconds.

class MediaObserver {
    weak var manager: MediaKeyManager?
    private var helperProcess: Process?
    private var outputPipe: Pipe?
    private var pipeBuffer: String = ""
    private var restartBackoffSeconds: TimeInterval = 1.0
    private var helperLaunchGeneration: UInt64 = 0
    private var isStopped = false

    // CoreAudio Output State
    private var outputDevice: AudioDeviceID = 0
    private var isAudioRunning = false
    private var audioPauseTimer: Timer?

    // Playback State Cache
    var lastTitle = ""
    var lastArtist = ""
    var lastAlbum = ""
    var lastDuration = 0.0
    var lastElapsedTime = 0.0
    var lastIsPlaying = false
    var lastBundleId = ""
    var isFirstRun = true

    init(manager: MediaKeyManager) {
        self.manager = manager
    }

    func startObserving() {
        // 1. Direct distributed notifications for Spotify and Apple Music (zero-overhead secondary path)
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(
            self,
            selector: #selector(handleSpotifyNotification(_:)),
            name: NSNotification.Name("com.spotify.client.PlaybackStateChanged"),
            object: nil
        )
        dnc.addObserver(
            self,
            selector: #selector(handleAppleMusicNotification(_:)),
            name: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil
        )

        // 2. CoreAudio output device listener
        setupAudioOutputObserver()

        // 3. Start background JXA helper daemon
        startHelperProcess()
    }

    // MARK: - Background JXA Helper Daemon

    private func startHelperProcess() {
        guard !isStopped else { return }

        helperLaunchGeneration &+= 1
        let generation = helperLaunchGeneration

        outputPipe?.fileHandleForReading.readabilityHandler = nil
        try? outputPipe?.fileHandleForReading.close()
        outputPipe = nil

        helperProcess?.terminationHandler = nil
        if helperProcess?.isRunning == true {
            helperProcess?.terminate()
        }
        helperProcess = nil

        // JavaScript for Automation loop querying MRNowPlayingRequest and emitting JSON lines to stdout.
        let jxaScript = """
        const b = $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework/');
        b.load;
        const req = $.NSClassFromString('MRNowPlayingRequest');
        const stdout = $.NSFileHandle.fileHandleWithStandardOutput;

        function emit(dict) {
            try {
                const str = JSON.stringify(dict) + "\\n";
                const data = $.NSString.alloc.initWithString(str).dataUsingEncoding($.NSUTF8StringEncoding);
                stdout.writeData(data);
            } catch(e) {}
        }

        let lastTitle = '';
        let lastPlaying = null;

        function snapshot(isInitial) {
            let title = '';
            let artist = '';
            let album = '';
            let duration = 0;
            let elapsed = 0;
            let isPlaying = false;
            let appName = '';
            let bundleId = '';

            const item = req ? req.localNowPlayingItem : null;
            const path = req ? req.localNowPlayingPlayerPath : null;

            if (item && item.nowPlayingInfo) {
                const d = item.nowPlayingInfo;
                try { const t = d.valueForKey('kMRMediaRemoteNowPlayingInfoTitle'); if (t) title = t.js; } catch(e){}
                try { const a = d.valueForKey('kMRMediaRemoteNowPlayingInfoArtist'); if (a) artist = a.js; } catch(e){}
                try { const al = d.valueForKey('kMRMediaRemoteNowPlayingInfoAlbum'); if (al) album = al.js; } catch(e){}
                try { const dur = d.valueForKey('kMRMediaRemoteNowPlayingInfoDuration'); if (dur) duration = dur.js; } catch(e){}
                try { const el = d.valueForKey('kMRMediaRemoteNowPlayingInfoElapsedTime'); if (el) elapsed = el.js; } catch(e){}
                try { const rate = d.valueForKey('kMRMediaRemoteNowPlayingInfoPlaybackRate'); if (rate && rate.js > 0) isPlaying = true; } catch(e){}
            }
            if (path && path.client) {
                try { if (path.client.displayName) appName = path.client.displayName.js || ''; } catch(e){}
                try { if (path.client.parentApplicationBundleIdentifier) bundleId = path.client.parentApplicationBundleIdentifier.js || ''; } catch(e){}
                if (!bundleId) {
                    try { if (path.client.bundleIdentifier) bundleId = path.client.bundleIdentifier.js || ''; } catch(e){}
                }
            }

            lastTitle = title;
            lastPlaying = isPlaying;

            emit({
                isInitial: isInitial,
                title: title,
                artist: artist,
                album: album,
                duration: duration,
                elapsed: elapsed,
                isPlaying: isPlaying,
                appName: appName,
                bundleId: bundleId
            });
        }

        // 1. Immediate snapshot for cache warm-up
        snapshot(true);

        // 2. Real-time change observer loop
        while (true) {
            $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.date);
            $.NSThread.sleepForTimeInterval(0.3);

            try {
                let title = '';
                let isPlaying = false;
                const item = req ? req.localNowPlayingItem : null;
                if (item && item.nowPlayingInfo) {
                    const d = item.nowPlayingInfo;
                    try { const t = d.valueForKey('kMRMediaRemoteNowPlayingInfoTitle'); if (t) title = t.js; } catch(e){}
                    try { const rate = d.valueForKey('kMRMediaRemoteNowPlayingInfoPlaybackRate'); if (rate && rate.js > 0) isPlaying = true; } catch(e){}
                }

                if (title !== lastTitle || isPlaying !== lastPlaying) {
                    snapshot(false);
                }
            } catch(e) {}
        }
        """

        let proc = Process()
        let pipe = Pipe()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-l", "JavaScript", "-e", jxaScript]
        proc.standardOutput = pipe
        proc.standardError = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else {
                // Clear handler on EOF so DispatchSource stops firing in a busy spin loop
                handle.readabilityHandler = nil
                return
            }
            guard let self = self else {
                handle.readabilityHandler = nil
                return
            }
            guard let str = String(data: data, encoding: .utf8) else { return }

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.pipeBuffer += str
                while let newlineRange = self.pipeBuffer.range(of: "\n") {
                    let line = String(self.pipeBuffer[..<newlineRange.lowerBound])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    self.pipeBuffer.removeSubrange(..<newlineRange.upperBound)
                    if !line.isEmpty {
                        self.parseJSON(line)
                    }
                }
            }
        }

        let launchTime = Date()
        proc.terminationHandler = { [weak self] _ in
            pipe.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async {
                guard let self = self, !self.isStopped, self.helperLaunchGeneration == generation else { return }
                let uptime = Date().timeIntervalSince(launchTime)
                if uptime > 10.0 {
                    self.restartBackoffSeconds = 1.0
                } else {
                    self.restartBackoffSeconds = min(self.restartBackoffSeconds * 2.0, 30.0)
                }
                let delay = self.restartBackoffSeconds
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self = self, !self.isStopped, self.helperLaunchGeneration == generation else { return }
                    self.startHelperProcess()
                }
            }
        }

        do {
            try proc.run()
            self.helperProcess = proc
            self.outputPipe = pipe
        } catch {
            proc.terminationHandler = nil
            pipe.fileHandleForReading.readabilityHandler = nil
        }
    }

    // MARK: - CoreAudio Output Device Monitoring

    private func setupAudioOutputObserver() {
        var defaultOutputAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &defaultOutputAddress,
            DispatchQueue.main
        ) { [weak self] _, _ in
            self?.rebuildOutputDevice()
        }

        rebuildOutputDevice()
    }

    private func rebuildOutputDevice() {
        var defaultOutputAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dev: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &defaultOutputAddress, 0, nil, &size, &dev) == 0,
              dev != 0 else { return }

        self.outputDevice = dev
        var runningAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectAddPropertyListenerBlock(dev, &runningAddress, DispatchQueue.main) { [weak self] _, _ in
            self?.checkOutputAudioState()
        }
        checkOutputAudioState()
    }

    private func checkOutputAudioState() {
        guard outputDevice != 0 else { return }
        var runningAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var isRunning: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(outputDevice, &runningAddress, 0, nil, &size, &isRunning) == 0 else { return }
        let currentlyRunning = (isRunning > 0)

        if currentlyRunning {
            audioPauseTimer?.invalidate()
            audioPauseTimer = nil
            if !self.isAudioRunning {
                self.isAudioRunning = true
            }
        } else {
            audioPauseTimer?.invalidate()
            audioPauseTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
                guard let self = self else { return }
                if self.isAudioRunning {
                    self.isAudioRunning = false
                }
            }
        }
    }

    // MARK: - Public API (called from MediaKeyManager)

    func toggleOrFetchCurrentState(triggerNotification: Bool = true) {
        // Query the true playback state from MediaRemote without guessing or speculative inverting
        fetchOneShotState(triggerNotification: triggerNotification)
    }

    func fetchCurrentState(triggerNotification: Bool = false) {
        if self.lastTitle.isEmpty {
            fetchOneShotState(triggerNotification: triggerNotification)
            return
        }
        let shouldTrigger = triggerNotification && !isUserFocusedOnPlayingWindow(bundleId: self.lastBundleId, title: self.lastTitle)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.manager?.updateMediaInfo(
                title:               self.lastTitle,
                artist:              self.lastArtist,
                album:               self.lastAlbum,
                duration:            self.lastDuration,
                elapsedTime:         self.lastElapsedTime,
                isPlaying:           self.lastIsPlaying,
                mediaAction:         self.lastIsPlaying ? "resume" : "pause",
                bundleId:            self.lastBundleId,
                triggerNotification: shouldTrigger
            )
        }
    }

    private func fetchOneShotState(triggerNotification: Bool) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let oneShot = Process()
            let pipe = Pipe()
            oneShot.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            let script = """
            const b = $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework/');
            b.load;
            const req = $.NSClassFromString('MRNowPlayingRequest');
            const item = req ? req.localNowPlayingItem : null;
            const path = req ? req.localNowPlayingPlayerPath : null;
            let title = '', artist = '', album = '', duration = 0, elapsed = 0, isPlaying = false, appName = '', bundleId = '';
            if (item && item.nowPlayingInfo) {
                const d = item.nowPlayingInfo;
                try { const t = d.valueForKey('kMRMediaRemoteNowPlayingInfoTitle'); if (t) title = t.js; } catch(e){}
                try { const a = d.valueForKey('kMRMediaRemoteNowPlayingInfoArtist'); if (a) artist = a.js; } catch(e){}
                try { const al = d.valueForKey('kMRMediaRemoteNowPlayingInfoAlbum'); if (al) album = al.js; } catch(e){}
                try { const dur = d.valueForKey('kMRMediaRemoteNowPlayingInfoDuration'); if (dur) duration = dur.js; } catch(e){}
                try { const el = d.valueForKey('kMRMediaRemoteNowPlayingInfoElapsedTime'); if (el) elapsed = el.js; } catch(e){}
                try { const rate = d.valueForKey('kMRMediaRemoteNowPlayingInfoPlaybackRate'); if (rate && rate.js > 0) isPlaying = true; } catch(e){}
            }
            if (path && path.client) {
                try { if (path.client.displayName) appName = path.client.displayName.js || ''; } catch(e){}
                try { if (path.client.parentApplicationBundleIdentifier) bundleId = path.client.parentApplicationBundleIdentifier.js || ''; } catch(e){}
                if (!bundleId) {
                    try { if (path.client.bundleIdentifier) bundleId = path.client.bundleIdentifier.js || ''; } catch(e){}
                }
            }
            const s = JSON.stringify({ isInitial: false, title, artist, album, duration, elapsed, isPlaying, appName, bundleId }) + '\\n';
            $.NSFileHandle.fileHandleWithStandardOutput.writeData($.NSString.alloc.initWithString(s).dataUsingEncoding($.NSUTF8StringEncoding));
            """
            oneShot.arguments = ["-l", "JavaScript", "-e", script]
            oneShot.standardOutput = pipe
            oneShot.standardError = pipe
            do {
                try oneShot.run()
                oneShot.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let str = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !str.isEmpty {
                    DispatchQueue.main.async { [weak self] in
                        self?.parseJSON(str, forceTrigger: triggerNotification)
                    }
                }
            } catch {}
        }
    }

    deinit {
        isStopped = true
        helperLaunchGeneration &+= 1
        audioPauseTimer?.invalidate()
        audioPauseTimer = nil
        DistributedNotificationCenter.default().removeObserver(self)
        outputPipe?.fileHandleForReading.readabilityHandler = nil
        try? outputPipe?.fileHandleForReading.close()
        outputPipe = nil
        helperProcess?.terminationHandler = nil
        helperProcess?.terminate()
    }
}
