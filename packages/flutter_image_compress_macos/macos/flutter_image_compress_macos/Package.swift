// swift-tools-version: 5.9

import Foundation
import PackageDescription

let package = Package(
  name: "flutter_image_compress_macos",
  platforms: [
    .macOS("10.15"),
  ],
  products: [
    .library(name: "flutter-image-compress-macos", targets: ["flutter_image_compress_macos"]),
  ],
  dependencies: [
  ],
  targets: [
    .target(
      name: "flutter_image_compress_macos",
      dependencies: [
      ]
    ),
  ]
)

// Older Flutter SDKs do not generate the sibling FlutterFramework package.
let parent = (Context.packageDirectory as NSString).deletingLastPathComponent
// `flutter build swift-package` may already have injected a path-only dependency.
if FileManager.default.fileExists(atPath: parent + "/FlutterFramework/Package.swift"),
   !package.dependencies.contains(where: { dependency in
     if case .fileSystem(_, let path) = dependency.kind {
       return (path as NSString).lastPathComponent == "FlutterFramework"
     }
     return false
   }) {
  package.dependencies.append(.package(name: "FlutterFramework", path: "../FlutterFramework"))
  package.targets[0].dependencies.append(.product(name: "FlutterFramework", package: "FlutterFramework"))
}
