// swift-tools-version: 5.9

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
    .package(name: "FlutterFramework", path: "../FlutterFramework"),
  ],
  targets: [
    .target(
      name: "flutter_image_compress_macos",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework"),
      ]
    ),
  ]
)
