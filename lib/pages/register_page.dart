import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';
import '../theme/ethio_theme.dart';
import '../widgets/ethio_brand_logo.dart';
import '../widgets/snackbar_helper.dart';
import 'tourist_home_router.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String _selectedRole = 'tourist';

  static const List<Map<String, dynamic>> _roles = [
    {
      'value': 'tourist',
      'label': 'Tourist',
      'icon': Icons.explore_rounded,
      'accent': EthioColors.forestLight,
      'desc': 'Explore landmarks, AR views, hotels & transport',
    },
    {
      'value': 'provider',
      'label': 'Service Provider',
      'icon': Icons.storefront_rounded,
      'accent': EthioColors.terracotta,
      'desc': 'Manage your hotel, restaurant or transport business',
    },
    {
      'value': 'tour_guide',
      'label': 'Tour Guide',
      'icon': Icons.tour_rounded,
      'accent': EthioColors.gold,
      'desc': 'Guide tourists through cultural & heritage sites',
    },
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await AuthService().register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        role: _selectedRole,
      );
      if (user != null) {
        await SessionService().recordLogin(user.uid, role: _selectedRole);
        if (!mounted) return;
        SnackbarHelper.show(context, 'Registration successful! Welcome aboard.');
        await TouristHomeRouter.navigateAfterLogin(context);
      } else {
        if (mounted) SnackbarHelper.show(context, 'Firebase not available or registration failed.');
      }
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('Register FirebaseAuthException: ${e.code} - ${e.message}');
      if (mounted) SnackbarHelper.show(context, _friendlyAuthError(e));
    } catch (e) {
      if (mounted) SnackbarHelper.show(context, 'Unexpected error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    final detail = e.message ?? '';
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in or use another email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'operation-not-allowed':
        return 'Email/password registration is disabled in Firebase Console.';
      case 'unknown':
        return 'Connection to the registration server was blocked (403/network). '
            'If you have a VPN or proxy active (such as Psiphon), turn it off or switch networks and try again.';
      default:
        if (detail.contains('403') ||
            detail.contains('Forbidden') ||
            detail.contains('internal error')) {
          return 'Connection to the registration server was blocked (403/network). '
              'If you have a VPN or proxy active (such as Psiphon), turn it off or switch networks and try again.';
        }
        return 'Registration failed (${e.code}). Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Row(
                    children: [
                      const EthioBrandLogo(size: 52, showShadow: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Join EthioAR Guide',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Choose your role to personalize your experience',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ── Role Selector ──
                  Text('SELECT YOUR ROLE', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 10),
                  ..._roles.map((r) => _buildRoleTile(r, isDark)),

                  const SizedBox(height: 16),

                  // ── Personal Details Card ──
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: ethioSurfaceCard(context, radius: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PERSONAL INFORMATION', style: theme.textTheme.labelLarge),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter your full name'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Please enter your email';
                            if (!v.contains('@') || !v.contains('.')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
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
                              ? 'Password must be at least 6 characters'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Confirm Password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) =>
                              (v != _passwordController.text) ? 'Passwords do not match' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  Container(
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [EthioColors.brandDeep, EthioColors.forestLight],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: EthioColors.brandDeep.withValues(alpha: isDark ? 0.45 : 0.25),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _loading ? null : _submit,
                      icon: _loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.2,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(_loading ? 'Creating Account...' : 'Create Account'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Already have an account? Sign In'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleTile(Map<String, dynamic> role, bool isDark) {
    final isSelected = _selectedRole == role['value'];
    final accent = role['accent'] as Color;
    final cardColor = isDark ? EthioColors.darkCard : Colors.white;
    final borderColor = isDark ? EthioColors.darkOutline : EthioColors.divider;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role['value'] as String),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [EthioColors.brandDeep, EthioColors.forestLight],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isSelected ? null : cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? EthioColors.forestLight : borderColor,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: EthioColors.brandDeep.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.18)
                    : accent.withValues(alpha: isDark ? 0.16 : 0.11),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                role['icon'] as IconData,
                color: isSelected ? Colors.white : accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role['label'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? EthioColors.darkText : EthioColors.charcoal),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    role['desc'] as String,
                    style: TextStyle(
                      fontSize: 12.2,
                      color: isSelected
                          ? Colors.white70
                          : (isDark ? EthioColors.darkMuted : EthioColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? EthioColors.goldBright
                  : (isDark ? EthioColors.darkMuted : EthioColors.divider),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
