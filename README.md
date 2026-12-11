# DeepAir: hands-free browser for iPhone and Apple Watch (prototype)

Browse the web without touching the phone. The iPhone camera reads your hand pose, the Apple Watch reads wrist gestures, and both turn into browser actions: scroll down and up, back and forward, double tap on the watch to reload.

Status: working prototype, June 2026.

## How it works

- **Camera gestures:** Vision `VNDetectHumanHandPoseRequest` finds hand landmarks; a recognizer maps poses to actions
- **Watch gestures:** Core Motion on the watch detects wrist flicks; WatchConnectivity sends them to the phone
- **Confirmation:** an action fires only when the watch and the camera see the same direction within one second, which cuts false triggers
- **Physical therapy mode:** an extended runtime session keeps the watch app running during exercises
- **Browser:** WKWebView with an address bar and a floating camera preview

**Stack:** Swift · SwiftUI · Vision · Core Motion · watchOS · WatchConnectivity · WebKit

## Run

Open the Xcode project, select a real iPhone (the camera is needed) and a paired Apple Watch, and run both targets.

---

More projects: [github.com/Danylyuk](https://github.com/Danylyuk)
