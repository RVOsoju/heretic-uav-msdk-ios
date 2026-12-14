# Mirrors the official SwiftSampleCode/Podfile: static linking (no
# use_frameworks!). Platform floor 15.0 matches the Xcode 16/26 minimum and
# the app deployment target (project.yml).
# Pod versions verified live on CocoaPods trunk on 2026-12-10.
platform :ios, '15.0'
source 'https://github.com/CocoaPods/Specs.git'

target 'HereticUav' do
  pod 'DJI-SDK-iOS', '~> 4.16.2'
  # DJIWidget is unused in the telemetry MVP (no video preview); kept because
  # the later video-relay phase needs it and the prebuilt binary is low risk.
  pod 'DJIWidget', '~> 1.6.8'
  # Pre-bundled safety database, same as the official sample - avoids the SDK
  # downloading the database while registering (flaky field networks).
  pod 'DJIFlySafeDatabaseResource', '~> 01.00.01.18'
end