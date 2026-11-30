import Foundation
import AppKit
import AudioToolbox

extension MediaKeyManager {
    func playNotificationSound(named soundName: String) {
        if soundName == "None" || soundName.isEmpty { return }
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            var sound: NSSound?
            
            DispatchQueue.main.sync {
                sound = self.soundCache[soundName]
            }
            
            if sound == nil {
                if soundName == "Default" {
                    let soundFile = "/System/Library/LoginPlugins/BezelServices.loginPlugin/Contents/Resources/volume.aiff"
                    if FileManager.default.fileExists(atPath: soundFile) {
                        sound = NSSound(contentsOfFile: soundFile, byReference: true)
                    } else {
                        sound = NSSound(named: "Pop")
                    }
                } else if soundName == "Power Chime" {
                    let soundFile = "/System/Library/CoreServices/PowerChime.app/Contents/Resources/connect_power.aif"
                    if FileManager.default.fileExists(atPath: soundFile) {
                        sound = NSSound(contentsOfFile: soundFile, byReference: true)
                    } else {
                        sound = NSSound(named: "Pop")
                    }
                } else {
                    sound = NSSound(named: soundName)
                }
                
                if let newSound = sound {
                    DispatchQueue.main.async {
                        self.soundCache[soundName] = newSound
                    }
                }
            }
            
            if let sound = sound {
                if sound.isPlaying {
                    sound.stop()
                    sound.currentTime = 0
                }
                DispatchQueue.main.async {
                    self.currentPlayingSound = sound
                }
                
                // We use AudioServicesPlaySystemSound instead of NSSound.play()
                // because NSSound steals the "Now Playing" media key focus on macOS,
                // which completely breaks the user's ability to pause Spotify/Music from AirPods!
                if let url = sound.value(forKey: "url") as? URL {
                    var soundID: SystemSoundID = 0
                    let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
                    if status == kAudioServicesNoError {
                        AudioServicesPlaySystemSoundWithCompletion(soundID) {
                            AudioServicesDisposeSystemSoundID(soundID)
                        }
                    } else {
                        sound.play()
                    }
                } else {
                    sound.play()
                }
            }
        }
    }
}
