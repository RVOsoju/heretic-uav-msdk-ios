# Mirrors the official SwiftSampleCode/Podfile: static linking (no
# use_frameworks!), only the platform floor is raised to 13.0.
# Pod versions verified live on CocoaPods trunk on 2026-12-10.
platform :ios, '13.0'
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