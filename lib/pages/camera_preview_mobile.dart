import 'package:flutter/material.dart';
import '../models/landmark.dart';
import 'ar/ar_tourist_lens_page.dart';

class CameraPreviewPage extends StatelessWidget {
  final Landmark? initialLandmark;
  final ArLensMode initialMode;

  const CameraPreviewPage({
    super.key,
    this.initialLandmark,
    this.initialMode = ArLensMode.discover,
  });

  @override
  Widget build(BuildContext context) {
    // Opens the Unified AR Tourist Camera (Nearby AR Pins, AI Identify, 3D Heritage, Cultural Studio)
    return ArTouristLensPage(
      initialLandmark: initialLandmark,
      initialMode: initialMode,
    );
  }
}

