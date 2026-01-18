# NearLink 🚀

**Secure, Local-First Peer-to-Peer Communication.**

NearLink is a Flutter-based mobile application designed for seamless communication on local networks. Whether you're in an office, at a remote campsite, or just want private communication without the internet, NearLink connects you directly to peers over Wi-Fi/LAN.

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Flutter](https://img.shields.io/badge/Built%20with-Flutter-02569B.svg)

## ✨ Features

*   **📡 Offline Connectivity**: No Internet? No Problem. Works entirely over your local Wi-Fi or Hotspot.
*   **🔍 Auto-Discovery**: Automatically detects other NearLink users on the same network using UDP broadcasts.
*   **💬 Real-Time Chat**: Instant text messaging with a modern, bubble-style interface.
*   **📞 Voice Calls**: High-quality P2P voice calling (Experimental).
*   **🔔 Always Connected**:
    *   **Background Service**: Keeps the connection alive even when the app is minimized.
    *   **Instant Notifications**: Get alerted for incoming calls and messages even if your phone is locked.
*   **🎨 Modern UI/UX**:
    *   Smooth animations with `flutter_animate`.
    *   Dark Mode / HSL Teal Aesthetics.
    *   Responsive "Radar" scanning effects.
*   **🔒 Privacy Focused**: Data stays on your local network. Zero cloud storage.

## 🛠️ Technology Stack

*   **Framework**: Flutter & Dart
*   **Architecture**: MVVM (Stacked)
*   **Networking**:
    *   `dart:io` Raw Sockets (TCP/UDP) for data transport.
    *   Multicast UDP for Service Discovery.
*   **Services**:
    *   `flutter_background_service`: For persistent connectivity.
    *   `flutter_local_notifications`: For system-level alerts.
*   **State Management**: Stacked & GetX (Navigation).

## 🚀 Getting Started

### Prerequisites

*   [Flutter SDK](https://flutter.dev/docs/get-started/install) (3.0+)
*   Android Studio / VS Code
*   Physical Android Device (Recommended for P2P features)

### Installation

1.  **Clone the repository:**
    ```bash
    git clone https://github.com/Heebu/NearLinkChat.git
    cd NearLinkChat
    ```

2.  **Install Dependencies:**
    ```bash
    flutter pub get
    ```

3.  **Run the App:**
    ```bash
    flutter run
    ```
    *Note: For P2P functionality, run on two different devices connected to the same Wi-Fi.*

## 📱 Permissions

NearLink requires specific permissions to function correctly on Android 12+:
*   **Nearby Devices**: To find peers on the local network.
*   **Location**: Required by Android for Wi-Fi discovery (legacy).
*   **Notifications**: To alert you of incoming calls/messages.
*   **Microphone**: For voice calls.

## 🤝 Contributing

Contributions are welcome!
1.  Fork the Project
2.  Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3.  Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4.  Push to the Branch (`git push origin feature/AmazingFeature`)
5.  Open a Pull Request

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.

---
*Built with ❤️ by Heebu.*
