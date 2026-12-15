import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/models/heritage_3d_landmark.dart';
import 'package:ethioar_guide/models/landmark.dart';
import 'package:ethioar_guide/pages/ar/heritage_3d_explorer_page.dart';
import 'package:ethioar_guide/utils/kiri_3d_model_utils.dart';
import 'package:ethioar_guide/widgets/ar/kiri_3d_viewer.dart';

void main() {
  group('Kiri3DModelUtils URL parsing and validation', () {
    test('recognizes real KIRI Engine share links and extracts iframe embed src', () {
      const shareUrl = 'https://www.kiriengine.app/share/shareModel?taskId=123456';
      expect(Kiri3DModelUtils.isValid3dUrl(shareUrl), isTrue);
      expect(Kiri3DModelUtils.isKiriEngineUrl(shareUrl), isTrue);
      expect(
        Kiri3DModelUtils.classifySource(shareUrl),
        Kiri3dSourceType.kiriShareOrWebViewer,
      );
      expect(Kiri3DModelUtils.resolveRealModelUrl(shareUrl), shareUrl);

      const iframeSnippet =
          '<iframe src="https://www.kiriengine.app/webapp/Viewer?id=abc" width="600" height="400"></iframe>';
      expect(
        Kiri3DModelUtils.extractUrlFromInput(iframeSnippet),
        'https://www.kiriengine.app/webapp/Viewer?id=abc',
      );
      expect(
        Kiri3DModelUtils.isKiriEngineUrl(iframeSnippet),
        isTrue,
      );
    });

    test('recognizes direct .glb and .gltf URLs including tokenized Firebase Storage links', () {
      const glbUrl =
          'https://firebasestorage.googleapis.com/v0/b/ethioar.appspot.com/o/3d%2Flalibela.glb?alt=media&token=xyz';
      expect(
        Kiri3DModelUtils.classifySource(glbUrl),
        Kiri3dSourceType.directGlbModel,
      );
      expect(Kiri3DModelUtils.validateAdminInput(glbUrl), isNull);

      final html = Kiri3DModelUtils.buildGlbHtmlViewer(
        modelUrl: glbUrl,
        title: 'Bete Giyorgis',
        subtitle: 'Lalibela',
      );
      expect(html, contains('<model-viewer'));
      expect(html, contains('camera-controls'));
      expect(html, contains('Bete Giyorgis'));
      expect(html, isNot(contains('Astronaut.glb')));
    });

    test('rejects hardcoded placeholder Astronaut/sample demo links', () {
      const placeholder = 'https://modelviewer.dev/shared-assets/models/Astronaut.glb';
      expect(Kiri3DModelUtils.isPlaceholderDemoUrl(placeholder), isTrue);
      expect(Kiri3DModelUtils.resolveRealModelUrl(placeholder), isEmpty);
      expect(Kiri3DModelUtils.validateAdminInput(placeholder), isNotNull);

      for (final profile in Heritage3DLandmark.sampleHeritageModels) {
        expect(profile.glbModelUrl, isEmpty);
      }
    });

    test('rejects invalid non-http schemes or malformed hosts', () {
      expect(Kiri3DModelUtils.isValid3dUrl('not a valid link'), isFalse);
      expect(Kiri3DModelUtils.classifySource('ftp://example.com/a.glb'), Kiri3dSourceType.invalid);
      expect(Kiri3DModelUtils.validateAdminInput('not-a-url'), isNotNull);
    });
  });

  group('Kiri3dViewer & Heritage3DExplorerPage widget behavior', () {
    testWidgets('shows attach KIRI Engine prompt when landmark has no 3D link', (tester) async {
      final landmark = Landmark(
        id: 'lm-empty',
        name: 'Fasil Ghebbi',
        description: 'Royal fortress in Gondar',
        latitude: 12.6075,
        longitude: 37.4697,
        city: 'Gondar',
        site3dModelUrl: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Heritage3DExplorerPage(landmark: landmark),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fasil Ghebbi'), findsOneWidget);
      expect(find.text('No KIRI Engine 3D Scan Linked Yet'), findsOneWidget);
      expect(find.text('Attach KIRI Engine 3D Link'), findsOneWidget);
      expect(find.text('NO KIRI LINK'), findsOneWidget);
    });

    testWidgets('uses landmark real KIRI Engine link and opens link dialog to load live URL',
        (tester) async {
      const kiriLink = 'https://www.kiriengine.app/share/shareModel?taskId=rockchurch99';
      final landmark = Landmark(
        id: 'lm-kiri',
        name: 'Bete Giyorgis',
        description: 'Rock-hewn monolithic church in Lalibela',
        latitude: 12.0319,
        longitude: 39.0411,
        city: 'Lalibela',
        site3dModelUrl: kiriLink,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Heritage3DExplorerPage(landmark: landmark),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('KIRI ENGINE 3D'), findsOneWidget);
      expect(find.byType(Kiri3dViewer), findsOneWidget);
      expect(find.text(kiriLink), findsOneWidget);
      expect(find.text('No KIRI Engine 3D Scan Linked Yet'), findsNothing);
    });
  });
}
