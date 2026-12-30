import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/ethio_theme.dart';
import '../../services/theme_service.dart';
import '../../services/auth_service.dart';
import '../../services/session_service.dart';
import '../../widgets/ethio_brand_logo.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/l10n_context.dart';
import '../tourist_home_router.dart';
import '../login_page.dart';
import '../register_page.dart';
import '../journey/choose_journey_page.dart';

class WelcomeLandingPage extends StatefulWidget {
  const WelcomeLandingPage({super.key});

  @override
  State<WelcomeLandingPage> createState() => _WelcomeLandingPageState();
}

class _WelcomeLandingPageState extends State<WelcomeLandingPage> {
  final ThemeService _themeService = ThemeService();
  final SessionService _sessionService = SessionService();
  final AuthService _authService = AuthService();

  bool _checkingSession = true;
  bool _hasActiveSession = false;
  String? _currentUserName;
  String? _currentUserEmail;
  String? _sessionNotice;

  late PageController _heritagePageController;
  int _activeHeritageIndex = 0;
  Timer? _carouselTimer;

  final List<Map<String, String>> _heritageHighlights = [
    {
      'title': 'Fasil Ghebbi Castles',
      'location': 'Gondar, Amhara Region',
      'tag': 'UNESCO World Heritage',
      'desc': '17th-century Camelot of Africa featuring majestic imperial castles, banquet halls, and royal archives.',
      'image': 'https://images.unsplash.com/photo-1609137144813-7d8bfe2a0e44?auto=format&fit=crop&w=900&q=80',
      'accent': '0xFF144D3B',
    },
    {
      'title': 'Rock-Hewn Churches',
      'location': 'Lalibela, Wollo',
      'tag': '12th Century Marvel',
      'desc': 'Eleven monolithic medieval cave churches carved from pink volcanic tuff rock.',
      'image': 'https://images.unsplash.com/photo-1544717305-2782549b5136?auto=format&fit=crop&w=900&q=80',
      'accent': '0xFFD4693F',
    },
    {
      'title': 'Towering Obelisks',
      'location': 'Aksum, Tigray',
      'tag': 'Ancient Axumite Empire',
      'desc': 'Towering granite stelae marking underground royal burial chambers of ancient emperors and queens.',
      'image': 'https://images.unsplash.com/photo-1578925518470-4def7a0f08bb?auto=format&fit=crop&w=900&q=80',
      'accent': '0xFF275B7D',
    },
    {
      'title': 'Simien Mountains',
      'location': 'Debark, Gondar',
      'tag': 'Roof of Africa',
      'desc': 'Jagged peaks, deep valleys, and rare endemic wildlife including the Walia Ibex and Gelada Baboon.',
      'image': 'https://images.unsplash.com/photo-1526772662000-3f88f10405ff?auto=format&fit=crop&w=900&q=80',
      'accent': '0xFFC59B27',
    },
  ];

  @override
  void initState() {
    super.initState();
    _heritagePageController = PageController(viewportFraction: 0.89);
    _checkUserSession();
    _startCarouselTimer();
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _heritagePageController.dispose();
    super.dispose();
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_heritagePageController.hasClients) return;
      final next = (_activeHeritageIndex + 1) % _heritageHighlights.length;
      _heritagePageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  Future<void> _checkUserSession() async {
    try {
      final status = await _sessionService.checkSessionStatus();
      final user = _authService.currentUser ?? await _authService.waitForCurrentUser();

      if (!mounted) return;

      if (status == SessionStatus.active && user != null) {
        await TouristHomeRouter.navigateAfterLogin(context);
        return;
      }

      setState(() {
        _checkingSession = false;
        _hasActiveSession = false;
        if (status == SessionStatus.expired) {
          _sessionNotice = 'Your previous session expired for security. Please sign in again.';
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _checkingSession = false);
      }
    }
  }

  void _resumeSession() async {
    await TouristHomeRouter.navigateAfterLogin(context);
  }

  void _signOutNow() async {
    await _sessionService.logout(context, reason: 'Signed out successfully.');
    setState(() {
      _hasActiveSession = false;
      _currentUserName = null;
      _currentUserEmail = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeService,
      builder: (context, _) {
        final isDark = _themeService.isDarkMode;
        final bgColor = isDark ? EthioColors.darkBg : EthioColors.cream;
        final cardColor = isDark ? EthioColors.darkCard : Colors.white;
        final borderColor = isDark ? EthioColors.darkOutline : EthioColors.divider;
        final textColor = isDark ? EthioColors.darkText : EthioColors.charcoal;
        final subtextColor = isDark ? EthioColors.darkMuted : EthioColors.muted;

        return Scaffold(
          backgroundColor: bgColor,
          body: _checkingSession
              ? _buildSplashBody()
              : SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: CustomScrollView(
                        slivers: [
                          // 1. Top Navigation Bar
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
                              child: Row(
                                children: [
                                  EthioBrandLockup(
                                    logoSize: 38,
                                    subtitle: context.l10n.welcomeHeritageGuide,
                                  ),
                                  const Spacer(),
                                  _HeaderIconButton(
                                    icon: isDark
                                        ? Icons.light_mode_rounded
                                        : Icons.dark_mode_rounded,
                                    tooltip: isDark ? context.l10n.welcomeSwitchToLight : context.l10n.welcomeSwitchToDark,
                                    color: isDark ? EthioColors.goldBright : EthioColors.charcoal,
                                    bgColor: cardColor,
                                    borderColor: borderColor,
                                    onPressed: () => _themeService.toggleTheme(),
                                  ),
                                  const SizedBox(width: 8),
                                  _HeaderIconButton(
                                    icon: Icons.info_outline_rounded,
                                    tooltip: context.l10n.welcomeAbout,
                                    color: textColor,
                                    bgColor: cardColor,
                                    borderColor: borderColor,
                                    onPressed: _showAboutDialog,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Language switcher: visible before login so an
                          // Amharic speaker can switch immediately.
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
                              child: Row(
                                children: [
                                  const Icon(Icons.language_rounded, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    context.l10n.languageChoose,
                                    style: TextStyle(
                                      color: subtextColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const Spacer(),
                                  const LanguageToggle(),
                                ],
                              ),
                            ),
                          ),

                          // 2. Active Session Card
                          if (_hasActiveSession)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [EthioColors.brandDeep, EthioColors.forestLight],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: EthioColors.brandDeep.withValues(alpha: 0.28),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 22),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              context.l10n.welcomeBack(_currentUserName ?? context.l10n.welcomeTraveler),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _currentUserEmail ?? context.l10n.welcomeActiveSession,
                                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor: EthioColors.forest,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        onPressed: _resumeSession,
                                        child: Text(context.l10n.commonContinue, style: const TextStyle(fontWeight: FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: context.l10n.welcomeLogOut,
                                        icon: const Icon(Icons.logout_rounded, color: Colors.white70, size: 20),
                                        onPressed: _signOutNow,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                          // 3. Session Expiration Notice
                          if (_sessionNotice != null)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: EthioColors.terracotta.withValues(alpha: isDark ? 0.18 : 0.1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: EthioColors.terracotta.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, color: EthioColors.terracotta, size: 20),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _sessionNotice!,
                                          style: const TextStyle(
                                            color: EthioColors.terracotta,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                          // 4. Editorial Hero Header
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: EthioColors.gold.withValues(alpha: isDark ? 0.16 : 0.12),
                                      borderRadius: BorderRadius.circular(100),
                                      border: Border.all(
                                        color: EthioColors.gold.withValues(alpha: isDark ? 0.35 : 0.32),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: EthioColors.terracotta,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          '3,000 YEARS OF LIVING HERITAGE',
                                          style: TextStyle(
                                            color: isDark ? EthioColors.goldBright : EthioColors.earth,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Discover Ethiopia in\nAugmented Reality',
                                    style: TextStyle(
                                      fontSize: 33,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                      height: 1.12,
                                      letterSpacing: -0.9,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Explore ancient castles, rock-hewn wonders, and mountain landscapes with real-time AR navigation and certified local guides.',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      color: subtextColor,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 5. Heritage Carousel
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 256,
                              child: PageView.builder(
                                controller: _heritagePageController,
                                itemCount: _heritageHighlights.length,
                                onPageChanged: (idx) => setState(() => _activeHeritageIndex = idx),
                                itemBuilder: (context, index) {
                                  return _buildHeritageCard(_heritageHighlights[index], index);
                                },
                              ),
                            ),
                          ),

                          // Carousel Indicators
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12, bottom: 22),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(_heritageHighlights.length, (idx) {
                                  final isSelected = _activeHeritageIndex == idx;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    margin: const EdgeInsets.symmetric(horizontal: 3.5),
                                    width: isSelected ? 24 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? (isDark ? EthioColors.goldBright : EthioColors.forest)
                                          : subtextColor.withValues(alpha: 0.28),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),

                          // 6. Primary Action Stack
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: const LinearGradient(
                                        colors: [EthioColors.brandDeep, EthioColors.forestLight],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: EthioColors.brandDeep.withValues(alpha: isDark ? 0.45 : 0.28),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () {
                                          if (_hasActiveSession) {
                                            _resumeSession();
                                          } else {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => const ChooseJourneyPage()),
                                            );
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 20),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                                const Icon(Icons.explore_rounded, color: Colors.white, size: 22),
                                                const SizedBox(width: 10),
                                                Flexible(
                                                  child: Text(
                                                    _hasActiveSession
                                                        ? 'Enter My Journey Dashboard'
                                                        : 'Explore Tourist Journeys',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 15.5,
                                                      fontWeight: FontWeight.w700,
                                                      letterSpacing: 0.2,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(Icons.arrow_forward_rounded, color: Colors.white70, size: 19),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 50,
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              backgroundColor: cardColor,
                                              padding: const EdgeInsets.symmetric(horizontal: 10),
                                              side: BorderSide(color: borderColor, width: 1.3),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                            ),
                                            onPressed: () => Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => const LoginPage()),
                                            ),
                                            icon: Icon(Icons.login_rounded, size: 17, color: textColor),
                                            label: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Sign In',
                                                maxLines: 1,
                                                style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: SizedBox(
                                          height: 50,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: EthioColors.terracotta,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 10),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              elevation: 0,
                                            ),
                                            onPressed: () => Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => const RegisterPage()),
                                            ),
                                            icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                                            label: const FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Create Account',
                                                maxLines: 1,
                                                style: TextStyle(fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const ChooseJourneyPage()),
                                    ),
                                    icon: Icon(Icons.lock_open_rounded, size: 15, color: subtextColor),
                                    label: Text(
                                      'Continue as Guest (no login needed)',
                                      style: TextStyle(
                                        color: subtextColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 7. Key Experiences
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 18,
                                        height: 2.5,
                                        decoration: BoxDecoration(
                                          color: EthioColors.terracotta,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'KEY EXPERIENCES',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.3,
                                          color: subtextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  _buildFeatureTile(
                                    icon: Icons.view_in_ar_rounded,
                                    iconColor: EthioColors.forestLight,
                                    title: 'AR Spatial Navigation & Wayfinding',
                                    desc: 'Directional ground paths and floating indicators guide you straight to historic gates and monuments.',
                                    cardColor: cardColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subtextColor: subtextColor,
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 10),
                                  _buildFeatureTile(
                                    icon: Icons.castle_rounded,
                                    iconColor: EthioColors.terracotta,
                                    title: '3D Heritage Scanner & Markers',
                                    desc: 'Point your camera at landmarks to unlock 3D reconstructions and authenticated audio narrations.',
                                    cardColor: cardColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subtextColor: subtextColor,
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 10),
                                  _buildFeatureTile(
                                    icon: Icons.groups_rounded,
                                    iconColor: isDark ? const Color(0xFF6AB0DC) : EthioColors.slate,
                                    title: 'Certified Local Guides & Providers',
                                    desc: 'Book verified Ethiopian tour guides, transport, and stays directly inside the app.',
                                    cardColor: cardColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subtextColor: subtextColor,
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 10),
                                  _buildFeatureTile(
                                    icon: Icons.map_rounded,
                                    iconColor: EthioColors.goldBright,
                                    title: 'Free OpenStreetMap & Offline Ready',
                                    desc: 'Fast, license-free maps and cached guides built to work smoothly across Ethiopia.',
                                    cardColor: cardColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subtextColor: subtextColor,
                                    isDark: isDark,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 8. Branded Footer
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                              child: Center(
                                child: Text(
                                  'EthioAR Guide · Crafted for Ethiopian Heritage',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: subtextColor.withValues(alpha: 0.75),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildSplashBody() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A66D6), EthioColors.brandDeep, Color(0xFF042256)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EthioBrandLogo(size: 112, showShadow: true),
            const SizedBox(height: 22),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: Colors.white,
                ),
                children: [
                  TextSpan(text: 'Ethio'),
                  TextSpan(
                    text: 'AR',
                    style: TextStyle(color: EthioColors.skyAccent),
                  ),
                  TextSpan(
                    text: ' Guide',
                    style: TextStyle(fontWeight: FontWeight.w500, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'LIVING HERITAGE IN AUGMENTED REALITY',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: const LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(EthioColors.skyAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeritageCard(Map<String, String> item, int index) {
    final accent = Color(int.parse(item['accent']!));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              item['image']!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, EthioColors.brandDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.landscape_rounded, size: 64, color: Colors.white24),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.28),
                    Colors.black.withValues(alpha: 0.88),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              right: 14,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      item['tag']!.toUpperCase(),
                      style: const TextStyle(
                        color: EthioColors.goldBright,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '${index + 1}/${_heritageHighlights.length}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 18,
              left: 18,
              right: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item['title']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, size: 14, color: EthioColors.goldBright),
                      const SizedBox(width: 4),
                      Text(
                        item['location']!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['desc']!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12.2,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color subtextColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(color: EthioColors.cardShadow, blurRadius: 12, offset: Offset(0, 4)),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: isDark ? 0.16 : 0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: subtextColor,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            EthioBrandLogo(size: 36, showBorder: true),
            SizedBox(width: 12),
            Text('EthioAR Guide'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EthioAR Guide is an augmented-reality tourism platform showcasing Ethiopian cultural heritage, historic routes, and certified local guides.',
              style: TextStyle(fontSize: 13.5, height: 1.45),
            ),
            SizedBox(height: 12),
            Text(
              '• 100% Free OpenStreetMap & Offline Ready\n'
              '• Certified Local Guide Integration\n'
              '• Real-Time Spatial AR Directions\n'
              '• Chapa Payments — Cards, Telebirr & CBE Birr',
              style: TextStyle(fontSize: 12.5, height: 1.6),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, color: color, size: 19),
        onPressed: onPressed,
      ),
    );
  }
}
