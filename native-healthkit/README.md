# IRONLOG Apple Health / Apple Fitness integration

## Important: what works today
IRONLOG's GitHub Pages build is a Progressive Web App (PWA). Safari and a Home Screen PWA do **not** have the iOS HealthKit entitlement or APIs, so the current website cannot directly read Apple Health / Apple Fitness / Apple Watch records. There is no reliable browser-only permission prompt or workaround for this.

Apple Fitness activity rings and Watch workout data are surfaced to third-party iOS apps through Apple's HealthKit framework, subject to the user granting access. HealthKit integration requires a native iOS app target, the HealthKit capability/entitlement, a purpose string in Info.plist, device signing, and an explicit user authorization flow.

## Starter source
- `IRONLOGHealthKit.swift`: SwiftUI ObservableObject example for read-only daily steps, active energy, exercise minutes, walking/running distance, resting heart rate, and recent workouts.
- This is a starter integration component, not a complete signed iOS app. It is not compiled or installed from GitHub Pages.
- Keep the existing PWA usable while native iOS development is underway. Do not store HealthKit data on a server by default.

## Native setup checklist (Mac + Xcode required)
1. Create/open an iOS SwiftUI app target.
2. Add the HealthKit capability in Signing & Capabilities.
3. Add `NSHealthShareUsageDescription` to Info.plist with a clear reason for reading activity and workout data.
4. Use a physical iPhone/Apple Watch ecosystem for meaningful HealthKit testing; simulator data may be limited.
5. Add the Swift file to the app target and present `HealthDashboardView()`.
6. Test denied, partial, and granted read access; HealthKit intentionally does not reveal all permission details for privacy.
7. Keep all readings read-only unless a future feature explicitly needs HealthKit write access and requests that permission separately.

## Proposed bridge into IRONLOG
Native app reads HealthKit with the user's consent, then maps daily aggregates into an app-owned Health summary model. The web app should not claim it can access Apple Fitness directly. A future shared account/cloud sync could sync the user's IRONLOG logs across devices, but HealthKit permission stays on the native Apple device.
