# Bubbl iOS SDK Example App

Public barebones host app for the Bubbl iOS SDK.

This example is aligned with:
- `guides/ios-sdk/quickstart.md`
- `guides/ios-sdk/method-reference.md`
- `guides/ios-sdk/usage-examples.md`
from `bubbl-docs-redocly`.

## What this app demonstrates

- Bubbl startup and token registration.
- Runtime location/push permissions.
- Geofence refresh and segment updates.
- Configuration/privacy APIs.
- Correlation ID APIs.
- Notification, CTA, media, and survey tracking.
- Log file access and clearing APIs.

The compiled source includes explicit method references for every API in `guides/ios-sdk/method-reference.md`.

## Setup

1. Open `Bubbl App/GoogleService-Info.plist` and replace placeholder values.
2. (Optional) Copy from `Bubbl App/GoogleService-Info.plist.example`.
3. Install pods:

```bash
bundle install
bundle exec pod install
```

4. Open:

```bash
open "Bubbl App.xcworkspace"
```

## Test / Validation

```bash
xcodebuild -list -project "Bubbl App.xcodeproj"
```

```bash
xcodebuild -workspace "Bubbl App.xcworkspace" -scheme "Bubbl App" -configuration Debug -sdk iphonesimulator build
```

