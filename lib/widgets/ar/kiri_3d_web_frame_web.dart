// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

final Set<String> _registeredViewTypes = <String>{};

Widget buildKiri3dWebFrame({
  required String viewKey,
  String? url,
  String? htmlContent,
}) {
  final viewType = 'kiri-3d-frame-${viewKey.hashCode}';
  if (!_registeredViewTypes.contains(viewType)) {
    _registeredViewTypes.add(viewType);
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'autoplay; fullscreen; xr-spatial-tracking; camera; microphone'
        ..allowFullscreen = true;
      if (htmlContent != null && htmlContent.isNotEmpty) {
        iframe.srcdoc = htmlContent;
      } else if (url != null && url.isNotEmpty) {
        iframe.src = url;
      }
      return iframe;
    });
  }

  return HtmlElementView(viewType: viewType);
}
