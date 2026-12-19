// swift-tools-version: 5.9

import Foundation
import PackageDescription

let package = Package(
  name: "flutter_image_compress_common",
  platforms: [
    .iOS("9.0"),
  ],
  products: [
    .library(name: "flutter-image-compress-common", targets: ["flutter_image_compress_common"]),
  ],
  dependencies: [
    .package(url: "https://github.com/SDWebImage/SDWebImage.git", from: "5.19.0"),
    .package(url: "https://github.com/SDWebImage/SDWebImageWebPCoder.git", from: "0.14.0"),
  ],
  targets: [
    .target(
      name: "flutter_image_compress_common",
      dependencies: [
        .product(name: "SDWebImage", package: "SDWebImage"),
        .product(name: "SDWebImageWebPCoder", package: "SDWebImageWebPCoder"),
      ],
      cSettings: [
        .headerSearchPath("include/flutter_image_compress_common"),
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
