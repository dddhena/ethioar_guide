import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../l10n/l10n_context.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';
import '../theme/ethio_theme.dart';
import '../widgets/ethio_brand_logo.dart';
import '../widgets/snackbar_helper.dart';
import 'register_page.dart';
import 'tourist_home_router.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await AuthService().login(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (user != null) {
        await SessionService().recordLogin(user.uid);
        if (!mounted) return;
        await TouristHomeRouter.navigateAfterLogin(context);
      } else {
        if (!mounted) return;
        SnackbarHelper.show(context, context.l10n.authErrLoginFailed);
      }
    } on FirebaseAuthException catch (e) {
      final message = _friendlyAuthError(context, e);
      // ignore: avoid_print
      print('Login FirebaseAuthException: ${e.code} - ${e.message}');
      if (mounted) SnackbarHelper.show(context, message);
    } catch (e, st) {
      // ignore: avoid_print
      print('Login unexpected error: $e\n$st');
      final text = e.toString();
      if (mounted) {
        SnackbarHelper.show(
          context,
          text.contains('SocketException') || text.contains('Failed host lookup') || text.contains('network')
              ? context.l10n.authErrNoInternet
              : '${context.l10n.authErrLoginFailed}: $text',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendlyAuthError(BuildContext context, FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return context.l10n.authErrWrongCredentials;
      case 'user-not-found':
        return context.l10n.authErrNoAccount;
      case 'user-disabled':
        return context.l10n.authErrDisabled;
      case 'invalid-email':
        return context.l10n.authErrInvalidEmail;
      case 'network-request-failed':
        return context.l10n.authErrNoInternet;
      case 'too-many-requests':
        return context.l10n.authErrTooMany;
      case 'operation-not-allowed':
        return 'Email/password sign-in is disabled in Firebase Console.';
      case 'unknown':
        return 'Connection to the sign-in server was blocked (403/network). '
            'If you have a VPN or proxy active (such as Psiphon), turn it off or switch networks and try again.';
      default:
        final detail = e.message ?? '';
        if (detail.contains('403') ||
            detail.contains('Forbidden') ||
            detail.contains('internal error')) {
          return 'Connection to the sign-in server was blocked (403/network). '
              'If you have a VPN or proxy active (such as Psiphon), turn it off or switch networks and try again.';
        }
        return '${context.l10n.authErrLoginFailed} (${e.code}).';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: EthioBrandLogo(
                      size: 84,
                      showShadow: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.l10n.authWelcomeBack,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.authLoginSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: ethioSurfaceCard(context, radius: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: context.l10n.authEmailAddress,
                              hintText: 'you@example.com',
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty || !v.contains('@'))
                                    ? context.l10n.authEnterValidEmail
                                    : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: context.l10n.authPassword,
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? context.l10n.authShowPassword
                                    : context.l10n.authHidePassword,
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                                onPressed: () =>
                                    setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 6)
                                ? context.l10n.authPasswordTooShort
                                : null,
                          ),
                          const SizedBox(height: 22),
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: const LinearGradient(
                                colors: [EthioColors.brandDeep, EthioColors.forestLight],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: EthioColors.brandDeep.withValues(alpha: isDark ? 0.45 : 0.22),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : Text(context.l10n.authSignIn),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.l10n.authNewToApp,
                        style: theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RegisterPage()),
                        ),
                        child: Text(context.l10n.authCreateAccount),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
