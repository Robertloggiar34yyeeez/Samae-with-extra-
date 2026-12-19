# KRW2 Diagnostic Edition 0.1.0

A standalone, ordinary SwiftUI iOS diagnostics app. It is intentionally not a fork of the exploit project and contains no exploit code, private entitlements, privileged probes, injection, system-file inspection, or networking. The generated report is not evidence of kernel access or jailbreak compatibility.

## What the app measures
- System family, version and runtime string exposed by ordinary public APIs; simulator vs physical hardware.
- An app-local generated fixture: creation/read, SHA-256 verified backup, replacement, verified restoration, and cleanup.
- User-initiated export of a JSON report. No device serial, advertising identifier, account details, or actual personal files are collected.
- Failed steps are shown as failed; operations after an error are not claimed as passed.

## Build and run
Minimum deployment target is iOS 16.0. Use a Mac with a version of Xcode that supports the device and OS being tested, and install XcodeGen. From this folder, run `xcodegen generate`, open `KRW2Diagnostic.xcodeproj`, and select your regular Apple development signing team in Signing & Capabilities. Connect the device and run the app using Xcode's normal development procedure.

The included GitHub Actions workflow compiles both simulator and physical device targets without signing, and publishes an unsigned application build. The device build cannot be installed as-is; regular Apple code signing is required. No private entitlements or alternative signing system is included.

## On-device check
1. Open the app and confirm that the displayed version and runtime are correct.
2. Select Run diagnostics.
3. Review the five fixture checks. These demonstrate ordinary app-local operations only.
4. Export the JSON report using the system file picker.
5. The report's `kernelAccess` value must remain `Not tested`.

## Validation limits
The source was authored without the original KRW2 archive incorporated. No build or real device test has been completed in the authoring environment. Device compatibility is not guaranteed by the deployment target. This edition does not use or confirm kernel access, A17 Pro exploit compatibility, application injection, or system asset replacement.
