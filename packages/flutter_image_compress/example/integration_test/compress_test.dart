import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('compressWithList', () {
    testWidgets(
      'JPEG default: emits JPEG, shrinks below source size, honors bounds',
      (_) async {
        final src = await loadAssetBytes('img/img.jpg');
        final result = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 640,
          minHeight: 480,
          quality: 80,
        );

        expectValidCompressed(
          bytes: result,
          expected: DetectedFormat.jpeg,
          description: 'JPEG compressWithList',
        );
        expect(
          result.length,
          lessThan(src.length),
          reason: 'compressed JPEG should be smaller than source',
        );

        final dims = await decodeDimensions(result);
        // Scaling preserves aspect ratio while honoring both minWidth and
        // minHeight (source is 4000x2327, so scale=480/2327 → 826x480).
        expect(
          dims.width,
          greaterThanOrEqualTo(640),
          reason: 'minWidth=640 should be respected',
        );
        expect(
          dims.height,
          greaterThanOrEqualTo(480),
          reason: 'minHeight=480 should be respected',
        );
      },
    );

    testWidgets(
      'PNG: emits PNG, decodable, dimensions honor bounds',
      (_) async {
        final src = await loadAssetBytes('img/header.png');
        final result = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 300,
          minHeight: 500,
          format: CompressFormat.png,
        );

        expectValidCompressed(
          bytes: result,
          expected: DetectedFormat.png,
          description: 'PNG compressWithList',
        );

        final dims = await decodeDimensions(result);
        expect(dims.width, greaterThanOrEqualTo(300));
        expect(dims.height, greaterThanOrEqualTo(500));
      },
    );

    testWidgets(
      'WebP: emits WebP container from a JPEG source',
      (_) async {
        final src = await loadAssetBytes('img/img.jpg');
        final result = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 800,
          minHeight: 800,
          quality: 80,
          format: CompressFormat.webp,
        );

        expectValidCompressed(
          bytes: result,
          expected: DetectedFormat.webp,
          description: 'WebP compressWithList',
        );
      },
      // WebP is only implemented on iOS/Android; validator throws on macOS.
      skip: !(Platform.isIOS || Platform.isAndroid),
    );
  });

  group('compressWithFile', () {
    testWidgets('reads a file path, emits JPEG bytes', (_) async {
      final srcBytes = await loadAssetBytes('img/img.jpg');
      final dir = await ensureScratchDirectory();
      final srcFile = File(
        '${dir.path}/fic-baseline-with-file-${DateTime.now().microsecondsSinceEpoch}.jpg',
      )..writeAsBytesSync(srcBytes);

      final result = await FlutterImageCompress.compressWithFile(
        srcFile.path,
        minWidth: 640,
        minHeight: 480,
        quality: 85,
      );

      expect(result, isNotNull, reason: 'compressWithFile returned null');
      expectValidCompressed(
        bytes: result!,
        expected: DetectedFormat.jpeg,
        description: 'compressWithFile JPEG',
      );
      final dims = await decodeDimensions(result);
      expect(dims.width, greaterThanOrEqualTo(640));
      expect(dims.height, greaterThanOrEqualTo(480));
    });
  });

  group('compressAndGetFile', () {
    testWidgets('writes to targetPath and returns a readable file', (_) async {
      final srcBytes = await loadAssetBytes('img/img.jpg');
      final dir = await ensureScratchDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final srcFile = File('${dir.path}/fic-baseline-src-$stamp.jpg')
        ..writeAsBytesSync(srcBytes);
      final targetPath = '${dir.path}/fic-baseline-out-$stamp.jpg';

      final result = await FlutterImageCompress.compressAndGetFile(
        srcFile.path,
        targetPath,
        minWidth: 800,
        minHeight: 600,
        quality: 88,
      );

      expect(result, isNotNull, reason: 'compressAndGetFile returned null');
      final outFile = File(result!.path);
      expect(
        outFile.existsSync(),
        isTrue,
        reason: 'output file was not written to disk',
      );
      final outBytes = await outFile.readAsBytes();
      expectValidCompressed(
        bytes: outBytes,
        expected: DetectedFormat.jpeg,
        description: 'compressAndGetFile JPEG',
      );
      final dims = await decodeDimensions(outBytes);
      expect(dims.width, greaterThanOrEqualTo(800));
      expect(dims.height, greaterThanOrEqualTo(600));
    });
  });

  group('compressAssetImage', () {
    testWidgets('reads an asset key, emits JPEG bytes', (_) async {
      final result = await FlutterImageCompress.compressAssetImage(
        'img/img.jpg',
        minWidth: 640,
        minHeight: 480,
        quality: 85,
      );
      expect(result, isNotNull, reason: 'compressAssetImage returned null');
      final bytes = Uint8List.fromList(result!);
      expectValidCompressed(
        bytes: bytes,
        expected: DetectedFormat.jpeg,
        description: 'compressAssetImage JPEG',
      );
      final dims = await decodeDimensions(bytes);
      expect(dims.width, greaterThanOrEqualTo(640));
      expect(dims.height, greaterThanOrEqualTo(480));
    });
  });

  group(
    'HEIC round-trip',
    () {
      testWidgets('JPEG -> HEIC -> JPEG round-trip is decodable', (_) async {
        final srcBytes = await loadAssetBytes('img/img.jpg');
        final dir = await ensureScratchDirectory();
        final stamp = DateTime.now().microsecondsSinceEpoch;
        final srcPath = '${dir.path}/fic-baseline-heic-src-$stamp.jpg';
        final heicPath = '${dir.path}/fic-baseline-heic-out-$stamp.heic';
        final jpgPath = '${dir.path}/fic-baseline-heic-rt-$stamp.jpg';
        File(srcPath).writeAsBytesSync(srcBytes);

        final heicResult = await FlutterImageCompress.compressAndGetFile(
          srcPath,
          heicPath,
          format: CompressFormat.heic,
          minWidth: 800,
          minHeight: 600,
          quality: 85,
        );
        expect(heicResult, isNotNull, reason: 'HEIC compressAndGetFile failed');
        final heicBytes = await File(heicResult!.path).readAsBytes();
        expectValidCompressed(
          bytes: heicBytes,
          expected: DetectedFormat.heic,
          description: 'HEIC compressAndGetFile',
        );

        final jpgResult = await FlutterImageCompress.compressAndGetFile(
          heicResult.path,
          jpgPath,
          format: CompressFormat.jpeg,
          minWidth: 400,
          minHeight: 300,
          quality: 85,
        );
        expect(
          jpgResult,
          isNotNull,
          reason: 'round-trip HEIC->JPEG returned null',
        );
        final jpgBytes = await File(jpgResult!.path).readAsBytes();
        expectValidCompressed(
          bytes: jpgBytes,
          expected: DetectedFormat.jpeg,
          description: 'HEIC->JPEG round-trip',
        );
        final dims = await decodeDimensions(jpgBytes);
        expect(dims.width, greaterThanOrEqualTo(400));
        expect(dims.height, greaterThanOrEqualTo(300));
      });
    },
    // Validator constrains HEIC to iOS/Android; macOS throws
    // UnsupportedError. Android is out of scope for this SPM baseline.
    skip: !Platform.isIOS,
  );

  group(
    'rotate',
    () {
      // Rotation runs *after* scaling; comparing base (rotate=0) to a
      // rotated variant lets us assert the swap/preserve invariant without
      // depending on the exact scaled dimensions the plugin picks. A ±1
      // tolerance covers the plugin's use of a floating-point bounding-box
      // for the rotated frame, which can round to N+1 pixels.
      const rotateTolerance = 1;

      Matcher approxEquals(int expected) => allOf(
            greaterThanOrEqualTo(expected - rotateTolerance),
            lessThanOrEqualTo(expected + rotateTolerance),
          );

      testWidgets(
        'rotate=90 swaps width/height relative to the unrotated output',
        (_) async {
          final src = await loadAssetBytes('img/img.jpg');
          final base = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
          );
          final rotated = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
            rotate: 90,
          );
          final baseDims = await decodeDimensions(base);
          final rotDims = await decodeDimensions(rotated);
          expect(
            rotDims.width,
            approxEquals(baseDims.height),
            reason: 'rotate=90 should swap width/height',
          );
          expect(rotDims.height, approxEquals(baseDims.width));
        },
      );

      testWidgets(
        'rotate=180 preserves width/height',
        (_) async {
          final src = await loadAssetBytes('img/img.jpg');
          final base = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
          );
          final rotated = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
            rotate: 180,
          );
          final baseDims = await decodeDimensions(base);
          final rotDims = await decodeDimensions(rotated);
          expect(rotDims.width, approxEquals(baseDims.width));
          expect(rotDims.height, approxEquals(baseDims.height));
        },
      );

      testWidgets(
        'rotate=270 swaps width/height relative to the unrotated output',
        (_) async {
          final src = await loadAssetBytes('img/img.jpg');
          final base = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
          );
          final rotated = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 800,
            minHeight: 800,
            quality: 85,
            rotate: 270,
          );
          final baseDims = await decodeDimensions(base);
          final rotDims = await decodeDimensions(rotated);
          expect(rotDims.width, approxEquals(baseDims.height));
          expect(rotDims.height, approxEquals(baseDims.width));
        },
      );
    },
  );

  group(
    'EXIF orientation',
    () {
      // have-exif.jpg stores pixels as 3264x2448 (landscape) but sets EXIF
      // Orientation=6 (rotate 90° CW → intended portrait 2448x3264). The
      // iOS pipeline applies orientation implicitly (via UIImage's
      // imageOrientation), so the compressed output must be portrait. This
      // locks in the observed behavior — a regression that silently drops
      // orientation would produce landscape output and fail this test.
      //
      // Note: the `autoCorrectionAngle` argument itself is a no-op in the
      // current native code (arg[5] is not read by the Objective-C
      // handlers), so this test does not vary it — orientation handling
      // is a property of the decode path, not that flag.
      testWidgets('portrait EXIF orientation is applied to output', (_) async {
        final src = await loadAssetBytes('img/have-exif.jpg');
        final result = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 600,
          minHeight: 600,
          quality: 85,
        );
        final dims = await decodeDimensions(result);
        expect(
          dims.height,
          greaterThan(dims.width),
          reason:
              'output should be portrait (h>w) because source EXIF Orientation=6',
        );
      });
    },
    // macOS uses a different decode path (NSBitmapImageRep) which does not
    // apply EXIF orientation implicitly. Gate this baseline invariant to
    // iOS rather than paper over the platform gap.
    skip: !Platform.isIOS,
  );

  group('transparency (PNG)', () {
    testWidgets(
      'transparent PNG retains alpha channel through compression',
      (_) async {
        final src = await loadAssetBytes('img/transparent-background.png');
        // Confirm the source really has transparent pixels somewhere —
        // otherwise the plugin's "preserved alpha" would be meaningless.
        expect(
          await imageHasAlpha(src),
          isTrue,
          reason: 'source PNG has no alpha < 255 anywhere — asset issue',
        );

        final result = await FlutterImageCompress.compressWithList(
          src,
          // Source is 320x284 — pick bounds <= source to avoid the no-scale
          // pass-through path masking a real regression.
          minWidth: 200,
          minHeight: 200,
          format: CompressFormat.png,
        );
        expectValidCompressed(
          bytes: result,
          expected: DetectedFormat.png,
          description: 'transparent PNG',
        );

        expect(
          await imageHasAlpha(result),
          isTrue,
          reason:
              'output PNG has no pixel with alpha<255 — alpha channel was dropped',
        );
      },
    );
  });

  group('format interop', () {
    testWidgets(
      'WebP asset can be decoded and re-encoded to JPEG',
      (_) async {
        final result = await FlutterImageCompress.compressAssetImage(
          'img/icon.webp',
          minWidth: 400,
          minHeight: 400,
          quality: 90,
        );
        expect(
          result,
          isNotNull,
          reason: 'compressAssetImage for WebP source returned null',
        );
        final bytes = Uint8List.fromList(result!);
        expectValidCompressed(
          bytes: bytes,
          expected: DetectedFormat.jpeg,
          description: 'WebP -> JPEG',
        );
        final dims = await decodeDimensions(bytes);
        expect(dims.width, greaterThanOrEqualTo(400));
        expect(dims.height, greaterThanOrEqualTo(400));
      },
      // WebP decode requires SDWebImageWebPCoder, which only ships in the
      // common (iOS/Android) package.
      skip: !Platform.isIOS,
    );
  });

  group(
    'keepExif',
    () {
      testWidgets('keepExif=true retains source EXIF keys keepExif=false drops',
          (_) async {
        // Use auto-angle.jpg — a real phone photo with a rich EXIF sub-dict
        // (30+ tags: exposure, focal length, DateTimeOriginal, etc.). Both
        // the plugin's default output and its keepExif=true output share a
        // small set of encoder-injected default keys (PixelXDimension,
        // PixelYDimension, ColorSpace), so a strict-count comparison won't
        // work — assert that keepExif=true retains at least one key that
        // *only* exists because the source carried it.
        final src = await loadAssetBytes('img/auto-angle.jpg');
        final srcKeys = (await readExifKeys(src)).toSet();
        if (srcKeys.isEmpty) {
          markTestSkipped(
            'auto-angle.jpg has no EXIF metadata reachable via test helper',
          );
          return;
        }

        final kept = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 500,
          minHeight: 500,
          quality: 90,
          keepExif: true,
        );
        final dropped = await FlutterImageCompress.compressWithList(
          src,
          minWidth: 500,
          minHeight: 500,
          quality: 90,
          keepExif: false,
        );
        final keptKeys = (await readExifKeys(kept)).toSet();
        final droppedKeys = (await readExifKeys(dropped)).toSet();

        expect(
          keptKeys,
          isNotEmpty,
          reason: 'keepExif=true should retain EXIF keys',
        );
        // The load-bearing invariant: keepExif=true retains at least one
        // source-provided EXIF key that keepExif=false does not emit.
        final retainedFromSource =
            keptKeys.intersection(srcKeys).difference(droppedKeys);
        expect(
          retainedFromSource,
          isNotEmpty,
          reason: 'keepExif=true should retain at least one source EXIF key '
              'that keepExif=false does not emit '
              '(src=$srcKeys kept=$keptKeys dropped=$droppedKeys)',
        );
      });

      testWidgets(
        'keepExif=true preserves DateTime-family EXIF/TIFF tags — locks in '
        'the direct CGImageSource->CGImageDestination passthrough path so '
        'later refactors that revert to a typed-model middleman (like the '
        'old SYMetadata roundtrip) cannot silently drop these keys',
        (_) async {
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final srcKeys = (await readExifKeys(src)).toSet();
          const canaries = <String>{
            'exif:DateTimeOriginal',
            'exif:DateTimeDigitized',
            'tiff:DateTime',
          };
          final srcCanaries = srcKeys.intersection(canaries);
          if (srcCanaries.isEmpty) {
            markTestSkipped(
                'auto-angle.jpg has no DateTime-family EXIF/TIFF tag '
                '(srcKeys=$srcKeys) — nothing to assert survival for');
            return;
          }

          final kept = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            quality: 90,
            keepExif: true,
          );
          final keptKeys = (await readExifKeys(kept)).toSet();
          final survivors = srcCanaries.intersection(keptKeys);
          expect(
            survivors,
            srcCanaries,
            reason: 'keepExif=true should preserve every DateTime-family '
                'EXIF/TIFF tag present in the source '
                '(src=$srcCanaries survived=$survivors kept=$keptKeys)',
          );
        },
      );

      testWidgets(
        'keepExif=false does not leak source-identifying EXIF/TIFF tags — '
        'locks in the current re-encode-only path (UIImageJPEGRepresentation '
        'discards source EXIF, so a future refactor that shares an ImageIO '
        'destination between the two branches cannot regress this invariant)',
        (_) async {
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final srcKeys = (await readExifKeys(src)).toSet();
          if (srcKeys.isEmpty) {
            markTestSkipped(
              'auto-angle.jpg has no EXIF/TIFF metadata reachable via helper',
            );
            return;
          }

          final dropped = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            quality: 90,
            keepExif: false,
          );
          final droppedKeys = (await readExifKeys(dropped)).toSet();

          // Anchor tags that identify the source photo (camera model, capture
          // time, lens). Encoder-injected defaults (ColorSpace, PixelXDimension,
          // PixelYDimension) are excluded on purpose — every JPEG carries
          // those regardless of source and asserting on them would fail
          // trivially, not usefully.
          const identifyingKeys = <String>{
            'exif:DateTimeOriginal',
            'exif:DateTimeDigitized',
            'exif:LensMake',
            'exif:LensModel',
            'tiff:DateTime',
            'tiff:Make',
            'tiff:Model',
            'tiff:Software',
          };
          final srcIdentifying = srcKeys.intersection(identifyingKeys);
          if (srcIdentifying.isEmpty) {
            markTestSkipped(
                'auto-angle.jpg carries none of the identifying tags this '
                'test asserts stripping of (srcKeys=$srcKeys)');
            return;
          }
          final leaked = srcIdentifying.intersection(droppedKeys);
          expect(
            leaked,
            isEmpty,
            reason: 'keepExif=false must not leak source identifying metadata '
                '(leaked=$leaked droppedKeys=$droppedKeys)',
          );
        },
      );

      testWidgets(
        'WebP + keepExif=true: does not crash, emits a valid WebP',
        (_) async {
          // Regression for issue #217: iOS crashed on WebP + keepExif=true
          // because SYMetadata's ImageIO-backed rewrite returns nil for
          // containers ImageIO can't author (WebP), and the nil bytes were
          // then handed to FlutterStandardTypedData typedDataWithBytes:.
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final result = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            quality: 80,
            format: CompressFormat.webp,
            keepExif: true,
          );
          expectValidCompressed(
            bytes: result,
            expected: DetectedFormat.webp,
            description: 'WebP + keepExif',
          );
        },
        // WebP is iOS/Android only in the common package.
        skip: !(Platform.isIOS || Platform.isAndroid),
      );

      testWidgets(
        'Android PNG + keepExif=true: source EXIF DateTime-family tag '
        'survives (regression for #130 — CommonHandler used to short-circuit '
        'ExifKeeper unless bitmapFormat == JPEG, silently dropping EXIF for '
        'PNG output)',
        (_) async {
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final srcKeys = (await readExifKeys(src)).toSet();
          const canaries = <String>{
            'exif:DateTimeOriginal',
            'exif:DateTimeDigitized',
            'tiff:DateTime',
          };
          final srcCanaries = srcKeys.intersection(canaries);
          if (srcCanaries.isEmpty) {
            markTestSkipped(
              'auto-angle.jpg has no DateTime-family tag reachable via helper',
            );
            return;
          }

          final result = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            format: CompressFormat.png,
            keepExif: true,
          );
          expectValidCompressed(
            bytes: result,
            expected: DetectedFormat.png,
            description: 'Android PNG + keepExif',
          );
          final keptKeys = (await readExifKeys(result)).toSet();
          final survivors = srcCanaries.intersection(keptKeys);
          expect(
            survivors,
            srcCanaries,
            reason:
                'PNG + keepExif=true should preserve DateTime tags on Android '
                '(src=$srcCanaries survived=$survivors kept=$keptKeys)',
          );
        },
        // Android-only regression: iOS/macOS PNG already preserved EXIF via
        // the CGImageDestination passthrough (#391 / #392).
        skip: !Platform.isAndroid,
      );

      testWidgets(
        'Android WebP + keepExif=true: source EXIF DateTime-family tag '
        'survives (regression for #130 — same JPEG-only guard dropped EXIF '
        'for WebP output)',
        (_) async {
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final srcKeys = (await readExifKeys(src)).toSet();
          const canaries = <String>{
            'exif:DateTimeOriginal',
            'exif:DateTimeDigitized',
            'tiff:DateTime',
          };
          final srcCanaries = srcKeys.intersection(canaries);
          if (srcCanaries.isEmpty) {
            markTestSkipped(
              'auto-angle.jpg has no DateTime-family tag reachable via helper',
            );
            return;
          }

          final result = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            quality: 85,
            format: CompressFormat.webp,
            keepExif: true,
          );
          expectValidCompressed(
            bytes: result,
            expected: DetectedFormat.webp,
            description: 'Android WebP + keepExif',
          );
          final keptKeys = (await readExifKeys(result)).toSet();
          final survivors = srcCanaries.intersection(keptKeys);
          expect(
            survivors,
            srcCanaries,
            reason:
                'WebP + keepExif=true should preserve DateTime tags on Android '
                '(src=$srcCanaries survived=$survivors kept=$keptKeys)',
          );
        },
        // Android-only: iOS WebP cannot preserve EXIF (ImageIO can't author
        // WebP metadata); macOS package doesn't ship WebP.
        skip: !Platform.isAndroid,
      );

      testWidgets(
        'HEIC + keepExif=true: emits a valid HEIC with a preserved '
        'DateTime-family tag — smoke test that the metadata-rich options '
        'dict does not trip the HEIC destination (macOS ImageIO used to '
        'be silently rejected by metadata sub-dicts before the finalize '
        'return was checked)',
        (_) async {
          final src = await loadAssetBytes('img/auto-angle.jpg');
          final srcKeys = (await readExifKeys(src)).toSet();
          const canaries = <String>{
            'exif:DateTimeOriginal',
            'exif:DateTimeDigitized',
            'tiff:DateTime',
          };
          final srcCanaries = srcKeys.intersection(canaries);

          final result = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 500,
            minHeight: 500,
            quality: 85,
            format: CompressFormat.heic,
            keepExif: true,
          );
          // Bytes-validity assertion runs on every platform — Android
          // included — even though the metadata-survival check below
          // cannot: HEIC + keepExif on Android is not expected to preserve
          // EXIF (see HeifHandler.warnKeepExifUnsupported), but the
          // encoder must still produce a valid HEIC file.
          expectValidCompressed(
            bytes: result,
            expected: DetectedFormat.heic,
            description: 'HEIC + keepExif',
          );

          // Metadata survival is only asserted on iOS/macOS. Android has
          // no in-tree library that writes EXIF into HEIF/HEIC containers —
          // androidx.exifinterface's saveAttributes refuses image/heic
          // explicitly ("ExifInterface only supports saving attributes for
          // JPEG, PNG, and WebP formats"), and there is no MediaMuxer /
          // HeifWriter path that authors HEIF metadata boxes. HeifHandler
          // logs a clear warning for this combination. See README's
          // "keepExif" section for the platform matrix.
          if (Platform.isAndroid) {
            return;
          }

          // Only assert metadata survival when the source carries one of
          // the canary tags — some CI base images may strip them.
          if (srcCanaries.isNotEmpty) {
            final keptKeys = (await readExifKeys(result)).toSet();
            final survivors = srcCanaries.intersection(keptKeys);
            expect(
              survivors,
              srcCanaries,
              reason: 'HEIC + keepExif=true should preserve DateTime tags '
                  '(src=$srcCanaries survived=$survivors kept=$keptKeys)',
            );
          }
        },
      );
    },
    // Now that macOS pumps source properties through as nested sub-dicts
    // (matching iOS's direct passthrough), the keepExif invariants run on
    // iOS + macOS + Android. The WebP-inner test stays iOS-only because
    // the macOS package doesn't ship the WebP coder; Android does support
    // WebP but its keepExif path is being fixed in a separate PR.
    skip: !(Platform.isIOS || Platform.isMacOS || Platform.isAndroid),
  );

  group(
    'wide-gamut sRGB normalization (Android)',
    () {
      // `img/display-p3-red.png` is a 128x128 Display P3 image filled with
      // Display P3 RGB(234, 51, 35), which corresponds to sRGB(255, 0, 0).
      //
      // When BitmapFactory decodes with `inPreferredColorSpace = SRGB`
      // (API 26+), pixels convert to ~(255, 0, 0) and the output color space
      // is sRGB. Without that guard:
      // - Encoders that preserve the bitmap's ICC profile (e.g. JPEG/PNG on
      //   newer Android) keep `outColorSpace = Display P3` (`isSrgb == false`),
      // - Encoders that drop the profile (e.g. HeifWriter / older Android)
      //   emit untagged Display P3 pixel values ~(234, 51, 35).
      // Checking both `outColorSpace.isSrgb` and the decoded RGB pixels
      // catches regressions on both encoder behaviors.
      Future<void> expectNormalizedSrgbRedOutput(
        Uint8List outBytes,
        String label, {
        bool checkColorSpace = true,
      }) async {
        if (checkColorSpace) {
          final cs = await readColorSpaceInfo(outBytes);
          expect(
            cs.isSrgb,
            isTrue,
            reason: '$label: expected sRGB output color space, got $cs',
          );
        }
        final pixel = await readCenterRgb(outBytes);
        expect(
          pixel.r,
          greaterThanOrEqualTo(240),
          reason: '$label: expected sRGB red R>=240, got $pixel',
        );
        expect(
          pixel.g,
          lessThanOrEqualTo(15),
          reason: '$label: expected sRGB red G<=15 '
              '(unconverted Display P3 stays ~51), got $pixel',
        );
        expect(
          pixel.b,
          lessThanOrEqualTo(15),
          reason: '$label: expected sRGB red B<=15 '
              '(unconverted Display P3 stays ~35), got $pixel',
        );
      }

      testWidgets(
        'compressWithList (byte-array) normalizes Display P3 to sRGB (JPEG & PNG)',
        (_) async {
          final src = await loadAssetBytes('img/display-p3-red.png');
          final srcCs = await readColorSpaceInfo(src);
          if (!srcCs.supported) {
            markTestSkipped('ColorSpace API requires Android 8.0+ (API 26+)');
            return;
          }
          expect(
            srcCs.isSrgb,
            isFalse,
            reason: 'fixture should be wide-gamut (Display P3), got $srcCs',
          );

          final jpegOut = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 64,
            minHeight: 64,
            quality: 95,
            format: CompressFormat.jpeg,
          );
          expectValidCompressed(
            bytes: jpegOut,
            expected: DetectedFormat.jpeg,
            description: 'Display P3 byte-array -> JPEG',
          );
          await expectNormalizedSrgbRedOutput(jpegOut, 'compressWithList JPEG');

          final pngOut = await FlutterImageCompress.compressWithList(
            src,
            minWidth: 64,
            minHeight: 64,
            format: CompressFormat.png,
          );
          expectValidCompressed(
            bytes: pngOut,
            expected: DetectedFormat.png,
            description: 'Display P3 byte-array -> PNG',
          );
          await expectNormalizedSrgbRedOutput(pngOut, 'compressWithList PNG');
        },
      );

      testWidgets(
        'compressWithFile and compressAndGetFile (file) normalize Display P3 to sRGB',
        (_) async {
          final srcBytes = await loadAssetBytes('img/display-p3-red.png');
          final srcCs = await readColorSpaceInfo(srcBytes);
          if (!srcCs.supported) {
            markTestSkipped('ColorSpace API requires Android 8.0+ (API 26+)');
            return;
          }

          final dir = await ensureScratchDirectory();
          final stamp = DateTime.now().microsecondsSinceEpoch;
          final srcFile = File('${dir.path}/fic-p3-src-$stamp.png')
            ..writeAsBytesSync(srcBytes);

          final withFileOut = await FlutterImageCompress.compressWithFile(
            srcFile.path,
            minWidth: 64,
            minHeight: 64,
            quality: 95,
            format: CompressFormat.jpeg,
          );
          expect(withFileOut, isNotNull);
          expectValidCompressed(
            bytes: withFileOut!,
            expected: DetectedFormat.jpeg,
            description: 'Display P3 compressWithFile -> JPEG',
          );
          await expectNormalizedSrgbRedOutput(
            withFileOut,
            'compressWithFile JPEG',
          );

          final targetPath = '${dir.path}/fic-p3-out-$stamp.jpg';
          final getFileOut = await FlutterImageCompress.compressAndGetFile(
            srcFile.path,
            targetPath,
            minWidth: 64,
            minHeight: 64,
            quality: 95,
            format: CompressFormat.jpeg,
          );
          expect(getFileOut, isNotNull);
          final outBytes = await File(getFileOut!.path).readAsBytes();
          expectValidCompressed(
            bytes: outBytes,
            expected: DetectedFormat.jpeg,
            description: 'Display P3 compressAndGetFile -> JPEG',
          );
          await expectNormalizedSrgbRedOutput(
            outBytes,
            'compressAndGetFile JPEG',
          );
        },
      );

      testWidgets(
        'HEIF (byte-array and file) normalizes Display P3 to sRGB where supported',
        (_) async {
          final srcBytes = await loadAssetBytes('img/display-p3-red.png');
          final srcCs = await readColorSpaceInfo(srcBytes);
          if (!srcCs.supported) {
            markTestSkipped('ColorSpace API requires Android 8.0+ (API 26+)');
            return;
          }

          final dir = await ensureScratchDirectory();
          final stamp = DateTime.now().microsecondsSinceEpoch;
          final srcFile = File('${dir.path}/fic-p3-heif-src-$stamp.png')
            ..writeAsBytesSync(srcBytes);

          late Uint8List heicListOut;
          try {
            heicListOut = await FlutterImageCompress.compressWithList(
              srcBytes,
              minWidth: 128,
              minHeight: 128,
              quality: 95,
              format: CompressFormat.heic,
            );
          } on UnsupportedError catch (e) {
            markTestSkipped('HEIF encoding unsupported on this device: $e');
            return;
          } on CompressError catch (e) {
            markTestSkipped('HEIF encoding unavailable on this device: $e');
            return;
          }

          expectValidCompressed(
            bytes: heicListOut,
            expected: DetectedFormat.heic,
            description: 'Display P3 byte-array -> HEIC',
          );
          // Inspect the HEIC output directly via Android's BitmapFactory with
          // default options (no inPreferredColorSpace override) rather than
          // re-encoding through this plugin, so the HEIF path is verified
          // independently of CommonHandler's sRGB decode.
          final heicListInfo = await inspectAndroidImage(heicListOut);
          expect(
            heicListInfo.colorSpace.isSrgb,
            isTrue,
            reason:
                'compressWithList HEIC: expected sRGB output color space, got $heicListInfo',
          );
          expect(
            heicListInfo.centerPixel.r,
            greaterThanOrEqualTo(240),
            reason:
                'compressWithList HEIC: expected sRGB red R>=240, got $heicListInfo',
          );
          expect(
            heicListInfo.centerPixel.g,
            lessThanOrEqualTo(15),
            reason:
                'compressWithList HEIC: expected sRGB red G<=15, got $heicListInfo',
          );
          expect(
            heicListInfo.centerPixel.b,
            lessThanOrEqualTo(15),
            reason:
                'compressWithList HEIC: expected sRGB red B<=15, got $heicListInfo',
          );

          final heicTarget = '${dir.path}/fic-p3-out-$stamp.heic';
          final heicFileOut = await FlutterImageCompress.compressAndGetFile(
            srcFile.path,
            heicTarget,
            minWidth: 128,
            minHeight: 128,
            quality: 95,
            format: CompressFormat.heic,
          );
          expect(heicFileOut, isNotNull);
          final heicFileBytes = await File(heicFileOut!.path).readAsBytes();
          expectValidCompressed(
            bytes: heicFileBytes,
            expected: DetectedFormat.heic,
            description: 'Display P3 file -> HEIC',
          );
          final heicFileInfo = await inspectAndroidImage(heicFileBytes);
          expect(
            heicFileInfo.colorSpace.isSrgb,
            isTrue,
            reason:
                'compressAndGetFile HEIC: expected sRGB output color space, got $heicFileInfo',
          );
          expect(
            heicFileInfo.centerPixel.r,
            greaterThanOrEqualTo(240),
            reason:
                'compressAndGetFile HEIC: expected sRGB red R>=240, got $heicFileInfo',
          );
          expect(
            heicFileInfo.centerPixel.g,
            lessThanOrEqualTo(15),
            reason:
                'compressAndGetFile HEIC: expected sRGB red G<=15, got $heicFileInfo',
          );
          expect(
            heicFileInfo.centerPixel.b,
            lessThanOrEqualTo(15),
            reason:
                'compressAndGetFile HEIC: expected sRGB red B<=15, got $heicFileInfo',
          );
        },
      );
    },
    skip: !Platform.isAndroid,
  );
}
