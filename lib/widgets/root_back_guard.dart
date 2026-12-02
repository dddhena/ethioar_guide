import 'package:flutter/material.dart';

/// Intercepts the device hardware/bottom Back button on root screens so
/// authenticated users are never logged out or bounced back to Welcome/Login.
///
/// Only signs out via explicit Logout actions (`SessionService().logout`).
class RootBackGuard extends StatefulWidget {
  final Widget child;

  /// Optional handler called on Back press before showing the stay-signed-in notice
  /// (e.g., returning from a sub-tab to tab 0). Return `true` if handled.
  final bool Function()? onBackToHomeTab;

  /// When `true` (default), Back is intercepted only when this route is the root
  /// route of the Navigator (`ModalRoute.of(context)?.isFirst ?? true`), allowing
  /// nested pushed screens (e.g. Change Journey or Classic Dashboard from Drawer)
  /// to pop back to the previous signed-in page normally.
  final bool guardOnlyWhenRoot;

  const RootBackGuard({
    super.key,
    required this.child,
    this.onBackToHomeTab,
    this.guardOnlyWhenRoot = true,
  });

  @override
  State<RootBackGuard> createState() => _RootBackGuardState();
}

class _RootBackGuardState extends State<RootBackGuard> {
  DateTime? _lastNoticeAt;

  @override
  Widget build(BuildContext context) {
    final isRootRoute = ModalRoute.of(context)?.isFirst ?? true;
    final shouldGuard = !widget.guardOnlyWhenRoot || isRootRoute;

    return PopScope(
      canPop: !shouldGuard,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !shouldGuard) return;

        if (widget.onBackToHomeTab != null && widget.onBackToHomeTab!()) {
          return;
        }

        final now = DateTime.now();
        if (_lastNoticeAt == null ||
            now.difference(_lastNoticeAt!) > const Duration(seconds: 3)) {
          _lastNoticeAt = now;
          final messenger = ScaffoldMessenger.maybeOf(context);
          messenger?.hideCurrentSnackBar();
          messenger?.showSnackBar(
            const SnackBar(
              content: Text('You are still signed in. Use the Logout button to sign out.'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: widget.child,
    );
  }
}
