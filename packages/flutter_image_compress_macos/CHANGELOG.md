## 1.2.0

 - **FEAT**(darwin): add FlutterFramework to SwiftPM when available ([#419](https://github.com/fluttercandies/flutter_image_compress/issues/419)). ([84c0bab4](https://github.com/fluttercandies/flutter_image_compress/commit/84c0bab4f00d0bad782f6c87742842a4a61a2405))

## 1.1.0

 - **FIX**(macOS): offload compression off the AppKit main thread ([#398](https://github.com/fluttercandies/flutter_image_compress/issues/398)). ([3d458027](https://github.com/fluttercandies/flutter_image_compress/commit/3d45802762473d46356bfb642d1d1008a50dea5a))
 - **FIX**(*): translate native compress failures to CompressError instead of null ([#397](https://github.com/fluttercandies/flutter_image_compress/issues/397)). ([296af9a3](https://github.com/fluttercandies/flutter_image_compress/commit/296af9a32f04e86c1cc10a836d00baedcb0770f0))
 - **FIX**(macOS): guard remaining force-unwraps in handleImage ([#378](https://github.com/fluttercandies/flutter_image_compress/issues/378)). ([664c18f4](https://github.com/fluttercandies/flutter_image_compress/commit/664c18f46e5cad08722481c39a8fba60e185c766))
 - **FIX**(macOS): stop crashing when CGImageDestinationCreate returns nil ([#339](https://github.com/fluttercandies/flutter_image_compress/issues/339), [#314](https://github.com/fluttercandies/flutter_image_compress/issues/314)) ([#371](https://github.com/fluttercandies/flutter_image_compress/issues/371)). ([99370c8d](https://github.com/fluttercandies/flutter_image_compress/commit/99370c8dce63f1038f3f565961d5b2cea992ecc6))
 - **FEAT**(darwin): migrate to Swift Package Manager ([#323](https://github.com/fluttercandies/flutter_image_compress/issues/323)). ([a77d6c49](https://github.com/fluttercandies/flutter_image_compress/commit/a77d6c49e5118e8990b75a2a8bf6f9e869b8ccd9))

## 1.0.3

 - **FIX**: Correct image size calculation for macOS with NSImage ([#316](https://github.com/fluttercandies/flutter_image_compress/issues/316)). ([e67ddf96](https://github.com/fluttercandies/flutter_image_compress/commit/e67ddf96ad1495281d3c5ac017d153b81f95d456))

## 1.0.2

 - **DOCS**: The first version for OpenHarmony. ([5fcab8da](https://github.com/fluttercandies/flutter_image_compress/commit/5fcab8dac6277b36b7169962474e5af3cf88724b))

## 1.0.1

 - Update a dependency to the latest release.

## 1.0.0

- The first version of flutter_image_compress_macos.
