import 'package:flutter/material.dart';

Widget buildKiri3dWebFrame({
  required String viewKey,
  String? url,
  String? htmlContent,
}) {
  return const Center(
    child: Text(
      'Web 3D frame is only active on Flutter Web.',
      style: TextStyle(color: Colors.white70),
    ),
  );
}
