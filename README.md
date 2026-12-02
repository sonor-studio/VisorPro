# VisorPro

VisorPro is an advanced, fully native macOS utility that transforms your system HUDs and brings real-time, interactive on-screen displays (OSD) and trackers to your Mac. Whether you want to replace the default macOS overlays, switch between multiple visual styles on the fly, or get instant visual feedback for 20+ system events, VisorPro integrates seamlessly into your workflow.

## ✨ Features

- **100% Native & Fast**: Built entirely in Swift and SwiftUI, universally optimized for **Apple Silicon (M-series)** and **Intel** Macs.
- **4 Distinct Overlay Styles**: Choose between **Default**, **Liquid Glass** (macOS 26+), **System** (macOS 26+), and **Classic** — or switch styles anytime from the Menu Bar.
- **Interactive & Expandable Overlays**: Click any supported overlay in any style to expand it into a rich control panel (switch audio devices, control media playback, inspect CPU/RAM charts, manage AirPods modes, and more).
- **Design Studio**: Customize your overlays with live previews — tweak color modes, animations, dismiss gestures (swipe or three-finger click), minimal mode, screen positions, margins, and custom invocation sounds.
- **Multi-Display Support**: Display overlays on your active screen, primary display, or across all connected monitors simultaneously.
- **Rich Trigger & Tracker Ecosystem**: Go far beyond volume and brightness with granular toggles for every system event.

## 🎯 Triggers & Trackers

VisorPro lets you choose exactly which system events trigger an overlay:

### Hardware & Essentials
- **Volume & Audio**: Volume changes with quick output device switching.
- **Brightness**: Screen brightness and keyboard backlight adjustments.
- **Battery**: Power source changes, charging status, and customizable battery percentage thresholds.
- **Keyboard**: Caps Lock state and keyboard input source / language switching.
- **Clipboard**: Rich clipboard history with formatting/image preservation and **Cycle Paste**.
- **Date & Calendar**: Quick date, time, and upcoming calendar event glance.

### System, Connectivity & Pro Trackers
- **Media**: Now Playing track info, album art, playback controls, and clickable elapsed/remaining ring.
- **Bluetooth & Accessories**: Device connections plus dedicated **AirPods** support (Left/Right/Case battery levels and ANC / Transparency mode switching).
- **Wi-Fi**: Network connection changes and live network speed tracking.
- **Privacy**: Real-time alerts when apps access your **Microphone**, **Camera**, or **Location**.
- **System Performance**: Live **CPU** temperature/load and **RAM** usage charts.
- **Focus & Theme**: Instant feedback when toggling macOS Focus modes or Dark/Light appearance.
- **Peripherals & Displays**: USB/Thunderbolt device connections, external drives, and display changes.
- **Trash**: Trash activity and file deletion notifications.

## 🖼️ Overlay Styles

VisorPro adapts to your taste and macOS version. You can switch styles in **Design Studio** or directly from the Menu Bar's **Overlay Style** submenu.

---

### ✨ Default

VisorPro's signature frosted pill with a clean border progress indicator and smooth expandability.

<img width="1512" height="982" alt="Screenshot 2026-11-28 at 16 41 38" src="https://github.com/user-attachments/assets/b1b017a8-decf-4fec-8cc6-94c5968b69cb" />

---

### 💧 Liquid Glass *(macOS 26+)*

A translucent, refractive glass appearance built natively for modern macOS.

<img width="1512" height="982" alt="Screenshot 2026-11-28 at 16 41 43" src="https://github.com/user-attachments/assets/aacc498c-55a3-4a09-a5a4-3631107a4c5e" />

---

###  System *(macOS 26+)*

A modern, native-inspired pill HUD that blends right into macOS while still supporting VisorPro's expandable panels.

<img width="1512" height="982" alt="Screenshot 2026-11-28 at 16 41 49" src="https://github.com/user-attachments/assets/81b2f908-ccb3-474f-9958-7963e9e228b7" />

---

### 🖥 Classic

The nostalgic centered square macOS HUD, upgraded with VisorPro's optional click-to-expand panels.

<img width="1512" height="982" alt="Screenshot 2026-11-28 at 16 41 54" src="https://github.com/user-attachments/assets/abd35fce-dad8-499c-a3c0-fe9da6161440" />

---

### 📊 Expanded View (Interactive)

Click on overlays to expand them into a rich dashboard showing real-time metrics like CPU/RAM usage, battery health, Wi-Fi, media controls, and connected peripherals.

<br>

<img width="1440" height="900" alt="644700237-4428f6fb-a97d-4dc8-9e3c-3a8e08c600bf Edited" src="https://github.com/user-attachments/assets/dc909434-29c9-4582-8cf7-166dad880358" />

---

## 🚀 Requirements

- **macOS**: macOS 14.6 (Sonoma) or newer.

## 🛠 Installation

### 1. Download Pre-built Release (Recommended)
You can easily install VisorPro by downloading the latest release directly:
1. Navigate to the [Releases](https://github.com/sonor-studio/VisorPro/releases) page.
2. Download the latest `.dmg` file.
3. Open the downloaded `.dmg` and drag the VisorPro app into your `Applications` folder.

### 2. Build from Source
If you prefer to compile the application yourself (requires Xcode 15.0+):
1. Clone this repository:
   ```bash
   git clone https://github.com/sonor-studio/VisorPro.git
   ```
2. Open `VisorPro.xcodeproj` in Xcode.
3. Select your Mac as the build destination and press `Cmd + R` to build and run.

## 🔓 Gatekeeper Workaround (Unsigned App)

Because VisorPro is an independent, open-source project and is not signed with a paid Apple Developer account certificate, macOS Gatekeeper may block it upon the first launch. You might see a warning that the app is from an "unidentified developer" or is "damaged and can't be opened."

This is standard macOS behavior for unsigned apps. **To safely bypass this and open VisorPro, use one of the following methods:**

### Method 1: System Settings
1. Try to open the app normally from your Applications folder. If a warning dialog appears, click **OK**.
2. Open **System Settings** > **Privacy & Security**.
3. Scroll down to the **Security** section.
4. You should see a message stating that VisorPro was blocked. Click the **Open Anyway** button.
5. Provide your Mac password if prompted, and click **Open** on the final warning dialog.

### Method 2: Terminal (For "Damaged" errors)
If macOS insists the app is "damaged and should be moved to the Trash," it means the system added a quarantine attribute. You can safely remove it via Terminal:
```bash
xattr -cr /Applications/VisorPro.app
```
*(Make sure to adjust the path if your app is located elsewhere).*

## 🤝 Contributing & Feedback

We welcome your ideas, bug reports, and feature requests! 

- **In-App**: You can easily send us your thoughts directly using the built-in **Feedback** tab inside VisorPro's settings.
- **GitHub**: Feel free to open an issue or submit a pull request on this repository.

## 📄 License

This project is licensed under the Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International License (CC BY-NC-SA 4.0) - see the [LICENSE.txt](LICENSE.txt) file for details.
