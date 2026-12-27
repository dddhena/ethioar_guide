import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/api_config.dart';
import '../../services/chapa_service.dart';
import '../../services/gemini_service.dart';
import '../../theme/ethio_theme.dart';
import '../../services/theme_service.dart';

class AdminSystemConfigPage extends StatefulWidget {
  final bool isEmbedded;
  final int initialTabIndex;

  const AdminSystemConfigPage({
    super.key,
    this.isEmbedded = false,
    this.initialTabIndex = 0,
  });

  static Future<void> open(BuildContext context, {int initialTabIndex = 0}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminSystemConfigPage(
          isEmbedded: false,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
  }

  @override
  State<AdminSystemConfigPage> createState() => _AdminSystemConfigPageState();
}

class _AdminSystemConfigPageState extends State<AdminSystemConfigPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Gemini State
  late TextEditingController _geminiKeyCtrl;
  String _selectedGeminiModel = ApiConfig.selectedGeminiModel;
  List<String> _availableGeminiModels = [];

  // Chapa Controllers
  late TextEditingController _chapaSecretKeyCtrl;
  late TextEditingController _chapaPublicKeyCtrl;
  late bool _chapaIsSandbox;

  // OpenStreetMap Controllers
  late TextEditingController _osmTileUrlCtrl;
  late TextEditingController _osmApiKeyCtrl;
  late TextEditingController _osrmRoutingUrlCtrl;
  late TextEditingController _osmUserAgentCtrl;

  // Testing states
  bool _testingConnection = false;
  String? _testStatusMessage;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );

    _geminiKeyCtrl = TextEditingController(text: ApiConfig.geminiApiKey);
    _selectedGeminiModel = ApiConfig.selectedGeminiModel;

    GeminiService.listAvailableModels().then((models) {
      if (mounted && models.isNotEmpty) {
        setState(() => _availableGeminiModels = models);
      }
    });

    _chapaSecretKeyCtrl = TextEditingController(text: ApiConfig.chapaSecretKey);
    _chapaPublicKeyCtrl = TextEditingController(text: ApiConfig.chapaPublicKey);
    _chapaIsSandbox = ApiConfig.isChapaSandbox;

    // OpenStreetMap
    _osmTileUrlCtrl = TextEditingController(text: ApiConfig.osmTileUrl);
    _osmApiKeyCtrl = TextEditingController(text: ApiConfig.osmApiKey);
    _osrmRoutingUrlCtrl = TextEditingController(text: ApiConfig.osrmRoutingUrl);
    _osmUserAgentCtrl = TextEditingController(text: ApiConfig.osmUserAgent);

    ApiConfig.syncFromCloud().then((synced) {
      if (!mounted || !synced) return;
      setState(() {
        if (_geminiKeyCtrl.text.trim().isEmpty && ApiConfig.geminiApiKey.isNotEmpty) {
          _geminiKeyCtrl.text = ApiConfig.geminiApiKey;
        }
        _selectedGeminiModel = ApiConfig.selectedGeminiModel;
        if (_chapaSecretKeyCtrl.text.trim().isEmpty && ApiConfig.chapaSecretKey.isNotEmpty) {
          _chapaSecretKeyCtrl.text = ApiConfig.chapaSecretKey;
        }
        if (_chapaPublicKeyCtrl.text.trim().isEmpty && ApiConfig.chapaPublicKey.isNotEmpty) {
          _chapaPublicKeyCtrl.text = ApiConfig.chapaPublicKey;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _geminiKeyCtrl.dispose();
    _chapaSecretKeyCtrl.dispose();
    _chapaPublicKeyCtrl.dispose();
    _osmTileUrlCtrl.dispose();
    _osmApiKeyCtrl.dispose();
    _osrmRoutingUrlCtrl.dispose();
    _osmUserAgentCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAllSettings() async {
    // 1. Gemini
    ApiConfig.customApiKey = _geminiKeyCtrl.text.trim();
    ApiConfig.selectedGeminiModel = _selectedGeminiModel;

    // 2. Chapa
    ApiConfig.setChapaConfig(
      secretKey: _chapaSecretKeyCtrl.text.trim(),
      publicKey: _chapaPublicKeyCtrl.text.trim(),
      isSandbox: _chapaIsSandbox,
    );

    // 3. OpenStreetMap
    ApiConfig.setOsmConfig(
      tileUrl: _osmTileUrlCtrl.text.trim(),
      apiKey: _osmApiKeyCtrl.text.trim(),
      routingUrl: _osrmRoutingUrlCtrl.text.trim(),
      userAgent: _osmUserAgentCtrl.text.trim(),
    );

    final cloudRes = await ApiConfig.saveToCloud();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cloudRes.saved
              ? '✅ Saved locally & synced across all mobile devices!'
              : 'Saved on this phone (Cloud sync skipped: ${cloudRes.error}).',
        ),
        backgroundColor: cloudRes.saved ? Colors.green : Colors.orange.shade800,
        duration: const Duration(seconds: 3),
      ),
    );

    if (!widget.isEmbedded) {
      Navigator.pop(context);
    }
  }

  Future<void> _testGeminiConnection() async {
    final key = _geminiKeyCtrl.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a Gemini API key to test.')),
      );
      return;
    }

    setState(() {
      _testingConnection = true;
      _testStatusMessage = 'Querying Google Generative AI API and discovering models...';
      _testSuccess = false;
    });

    ApiConfig.customApiKey = key;
    ApiConfig.selectedGeminiModel = _selectedGeminiModel;

    final res = await GeminiService().testConnection(apiKey: key);
    if (!mounted) return;

    final models = (res['availableModels'] as List?)?.cast<String>() ?? [];
    final success = res['success'] as bool? ?? false;

    if (success && res['model'] != null) {
      ApiConfig.selectedGeminiModel = res['model'] as String;
    }

    bool syncedCloud = false;
    if (success) {
      final cloudRes = await ApiConfig.saveToCloud();
      syncedCloud = cloudRes.saved;
    }
    if (!mounted) return;

    setState(() {
      _testingConnection = false;
      _testSuccess = success;
      _testStatusMessage = _testSuccess
          ? '${res['message']} (Response: "${res['reply']}")${syncedCloud ? " • Synced to all devices!" : ""}'
          : '${res['message']}';
      if (models.isNotEmpty) {
        _availableGeminiModels = models;
        if (res['model'] != null) {
          _selectedGeminiModel = res['model'] as String;
        }
      }
    });
  }

  Future<void> _testChapaConnection() async {
    setState(() {
      _testingConnection = true;
      _testStatusMessage = 'Testing Chapa gateway credentials...';
      _testSuccess = false;
    });

    ApiConfig.setChapaConfig(
      secretKey: _chapaSecretKeyCtrl.text.trim(),
      publicKey: _chapaPublicKeyCtrl.text.trim(),
      isSandbox: _chapaIsSandbox,
    );

    final res = await ChapaService().testConnection();
    if (!mounted) return;

    setState(() {
      _testingConnection = false;
      _testStatusMessage = res['message'] as String;
      _testSuccess = res['success'] as bool;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeService(),
      builder: (context, _) {
        final isDark = ThemeService().isDarkMode;
        
        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 768;
            
            final content = Column(
              children: [
                // Header Section
                Container(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: isMobile ? 14 : 18),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: EthioColors.forest.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.settings_suggest, color: EthioColors.forest, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'System & Gateway Configuration',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white : EthioColors.charcoal,
                                        ),
                                      ),
                                      Text(
                                        'Admin Restricted • Configure Gemini AI, Payment Gateways & OpenStreetMap',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? Colors.white60 : EthioColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: EthioColors.forest,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Save Configuration', style: TextStyle(fontWeight: FontWeight.bold)),
                                onPressed: _saveAllSettings,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: EthioColors.forest.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.settings_suggest, color: EthioColors.forest, size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'System & Gateway Configuration',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : EthioColors.charcoal,
                                    ),
                                  ),
                                  Text(
                                    'Admin Restricted • Configure Gemini AI, Payment Gateways & OpenStreetMap',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? Colors.white60 : EthioColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: EthioColors.forest,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('Save Configuration', style: TextStyle(fontWeight: FontWeight.bold)),
                              onPressed: _saveAllSettings,
                            ),
                          ],
                        ),
                ),

                // Tab Bar
                Container(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: EthioColors.forest,
                    indicatorWeight: 3,
                    labelColor: EthioColors.forest,
                    unselectedLabelColor: isDark ? Colors.white54 : EthioColors.muted,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    isScrollable: isMobile,
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.auto_awesome, size: 18),
                        text: 'Gemini AI',
                      ),
                      Tab(
                        icon: Icon(Icons.credit_card, size: 18),
                        text: 'Chapa 💳',
                      ),
                      Tab(
                        icon: Icon(Icons.map, size: 18),
                        text: 'OpenStreetMap 🗺️',
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: isDark ? Colors.white12 : EthioColors.divider),

                // Test Status Banner if present
                if (_testStatusMessage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    color: _testSuccess ? Colors.green.shade50 : Colors.amber.shade50,
                    child: Row(
                      children: [
                        Icon(
                          _testSuccess ? Icons.check_circle : Icons.info_outline,
                          size: 18,
                          color: _testSuccess ? Colors.green.shade800 : Colors.amber.shade900,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _testStatusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: _testSuccess ? Colors.green.shade900 : Colors.amber.shade900,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildGeminiTab(),
                      _buildChapaTab(),
                      _buildOsmTab(),
                    ],
                  ),
                ),
              ],
            );

            if (widget.isEmbedded) {
              return content;
            }

            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey.shade50,
              appBar: AppBar(
                title: const Text('System & Map Configuration', style: TextStyle(fontWeight: FontWeight.bold)),
                backgroundColor: const Color(0xFF1B4D3E),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              body: content,
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // 1. GEMINI AI TAB
  // ===========================================================================
  Widget _buildGeminiTab() {
    final hasKey = _geminiKeyCtrl.text.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        
        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: hasKey ? Colors.green.shade50 : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasKey ? Colors.green.shade300 : Colors.amber.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasKey ? Icons.bolt : Icons.vpn_key_outlined,
                      size: 14,
                      color: hasKey ? Colors.green.shade800 : Colors.amber.shade800,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasKey ? 'Live AI Key Active' : 'Offline Travel Knowledge Mode',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: hasKey ? Colors.green.shade900 : Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Google Gemini API Key',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _geminiKeyCtrl,
            decoration: InputDecoration(
              hintText: 'AIzaSy...',
              prefixIcon: const Icon(Icons.key, color: EthioColors.forest),
              suffixIcon: _geminiKeyCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() => _geminiKeyCtrl.clear());
                      },
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),

          // Active Gemini Model Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Active Gemini Model',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              if (_availableGeminiModels.isNotEmpty)
                Flexible(
                  child: Text(
                    '${_availableGeminiModels.length} models discovered',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: (_availableGeminiModels.contains(_selectedGeminiModel))
                ? _selectedGeminiModel
                : (_availableGeminiModels.isNotEmpty ? _availableGeminiModels.first : 'gemini-3.6-flash'),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.smart_toy_outlined, color: EthioColors.forest),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              isDense: true,
            ),
            items: (_availableGeminiModels.isNotEmpty
                    ? _availableGeminiModels
                    : ['gemini-3.6-flash', 'gemini-3.7-flash', 'gemini-3.8-flash', 'gemini-2.5-flash'])
                .map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(
                        '$m ${m.contains('3.6') ? '⭐ (Recommended)' : ''}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedGeminiModel = val);
              }
            },
          ),
          const SizedBox(height: 14),

          // Test Gemini Connection Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: EthioColors.forest,
                side: const BorderSide(color: EthioColors.forest),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _testingConnection ? null : _testGeminiConnection,
              icon: _testingConnection
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.network_check, size: 16),
              label: const Text(
                'Test Gemini API & Fetch Live Models',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: EthioColors.sand.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: EthioColors.sand),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, size: 18, color: EthioColors.terracotta),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Future-Proof Dynamic Model Discovery',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: EthioColors.charcoal),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'The system dynamically queries Google Generative AI for supported models. Any new models (such as Gemini 3.6, 3.7, 3.8, etc.) or future Gemini updates released by Google are automatically discovered, tested, and prioritized without requiring code changes.',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
        );
      },
    );
  }

  // ===========================================================================
  // 2. CHAPA PAYMENT GATEWAY TAB
  // ===========================================================================
  Widget _buildChapaTab() {
    final hasKey = _chapaSecretKeyCtrl.text.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: hasKey ? Colors.green.shade50 : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasKey ? Colors.green.shade300 : Colors.amber.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasKey ? Icons.verified : Icons.vpn_key_outlined,
                      size: 14,
                      color: hasKey ? Colors.green.shade800 : Colors.amber.shade800,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasKey
                          ? (_chapaIsSandbox ? 'Test Mode Active' : 'Live Mode Active')
                          : 'Not Configured',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: hasKey ? Colors.green.shade900 : Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Portal callout
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.teal.shade50,
                      Colors.cyan.shade50.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'CHAPA',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Chapa Payment Gateway',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF00695C)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create API keys on the Chapa dashboard (Settings → API Keys). Test keys start with CHAPA_TEST_PRIV_ / CHAPA_TEST_PUB_; live keys start with CHAPA_LIVE_PRIV_ / CHAPA_LIVE_PUB_. (Legacy v1 keys CHASECK_/CHAPUB_ are not supported.)',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(const ClipboardData(text: ApiConfig.chapaPortalUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Copied ${ApiConfig.chapaPortalUrl} to clipboard! 📋'),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.teal.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.link_rounded, size: 18, color: EthioColors.forest),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ApiConfig.chapaPortalUrl,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: EthioColors.forest,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.teal.shade100,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.copy, size: 13, color: EthioColors.forest),
                                  SizedBox(width: 4),
                                  Text('Copy Link', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: EthioColors.forest)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Mode chips
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const Text('Mode:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ChoiceChip(
                        label: const Text('Test Keys'),
                        selected: _chapaIsSandbox,
                        selectedColor: Colors.teal.shade100,
                        onSelected: (val) => setState(() => _chapaIsSandbox = true),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Live Keys'),
                        selected: !_chapaIsSandbox,
                        selectedColor: Colors.green.shade100,
                        onSelected: (val) => setState(() => _chapaIsSandbox = false),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              const Text('Private Key (secret — CHAPA_*_PRIV_...)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 4),
              TextField(
                controller: _chapaSecretKeyCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'CHAPA_TEST_PRIV-XXXXXXXXXXXXXXXXXXXXXXXXX',
                  prefixIcon: const Icon(Icons.key, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  isDense: true,
                  errorText: _chapaSecretKeyCtrl.text.trim().isNotEmpty &&
                          !RegExp(r'^(CHASECK|CHAPA_(TEST|LIVE)_PRIV)')
                              .hasMatch(_chapaSecretKeyCtrl.text.trim())
                      ? 'Must be a private key (CHAPA_TEST_PRIV_... or CHASECK_...)'
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),

              const Text('Public Key (CHAPA_*_PUB_...)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 4),
              TextField(
                controller: _chapaPublicKeyCtrl,
                decoration: InputDecoration(
                  hintText: 'CHAPA_TEST_PUB-XXXXXXXXXXXXXXXXXXXXXXXXX',
                  prefixIcon: const Icon(Icons.public, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  isDense: true,
                  errorText: _chapaPublicKeyCtrl.text.trim().isNotEmpty &&
                          !RegExp(r'^(CHAPUB|CHAPA_(TEST|LIVE)_PUB)')
                              .hasMatch(_chapaPublicKeyCtrl.text.trim())
                      ? 'Must be a public key (CHAPA_TEST_PUB_... or CHAPUB_...)'
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),

              // Test button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.teal.shade800,
                    side: BorderSide(color: Colors.teal.shade700),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _testingConnection ? null : _testChapaConnection,
                  icon: _testingConnection
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.network_check, size: 16),
                  label: const Text(
                    'Test Chapa Connection',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.credit_card, size: 18, color: Colors.teal.shade800),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hosted Checkout Flow',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: EthioColors.charcoal),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Chapa opens a secure hosted checkout page inside the app. After payment, the transaction is verified against Chapa\'s API before the booking or entrance fee is confirmed. Supports Telebirr, CBE Birr, cards and bank transfers through one gateway.',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade700, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ===========================================================================
  // 3. OPENSTREETMAP CONFIGURATION TAB
  // ===========================================================================
  Widget _buildOsmTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        
        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.shade50,
                      Colors.indigo.shade50.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '🗺️ OSM',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'OpenStreetMap Configuration',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1565C0)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Configure OpenStreetMap tile servers, routing (OSRM), and API keys for map functionality.',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Tile URL
              const Text(
                'Tile Server URL',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _osmTileUrlCtrl,
                decoration: InputDecoration(
                  hintText: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                  prefixIcon: const Icon(Icons.layers, color: Colors.blue),
                  suffixIcon: _osmTileUrlCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() => _osmTileUrlCtrl.clear());
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(
                'Use {z}, {x}, {y} placeholders for zoom, x, and y coordinates. Add {apiKey} if your provider requires an API key.',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),

              // API Key (optional)
              const Text(
                'API Key (Optional)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _osmApiKeyCtrl,
                decoration: InputDecoration(
                  hintText: 'Enter API key if required by tile provider',
                  prefixIcon: const Icon(Icons.key, color: Colors.blue),
                  suffixIcon: _osmApiKeyCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() => _osmApiKeyCtrl.clear());
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),

              // OSRM Routing URL
              const Text(
                'OSRM Routing URL',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _osrmRoutingUrlCtrl,
                decoration: InputDecoration(
                  hintText: 'https://router.project-osrm.org',
                  prefixIcon: const Icon(Icons.route, color: Colors.blue),
                  suffixIcon: _osrmRoutingUrlCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() => _osrmRoutingUrlCtrl.clear());
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(
                'OSRM (Open Source Routing Machine) server URL for route calculations and navigation.',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),

              // User Agent
              const Text(
                'User Agent',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _osmUserAgentCtrl,
                decoration: InputDecoration(
                  hintText: 'com.example.ethioar_guide',
                  prefixIcon: const Icon(Icons.devices, color: Colors.blue),
                  suffixIcon: _osmUserAgentCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() => _osmUserAgentCtrl.clear());
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(
                'User agent string for OSM API requests (identifies your app to tile/routing servers).',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),

              // Preset Buttons
              const Text(
                'Quick Presets',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.public, size: 16),
                    label: const Text('OpenStreetMap Standard', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setState(() {
                        _osmTileUrlCtrl.text = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
                        _osrmRoutingUrlCtrl.text = 'https://router.project-osrm.org';
                        _osmUserAgentCtrl.text = 'com.example.ethioar_guide';
                      });
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.satellite, size: 16),
                    label: const Text('CartoDB Voyager', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setState(() {
                        _osmTileUrlCtrl.text = 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
                        _osrmRoutingUrlCtrl.text = 'https://router.project-osrm.org';
                        _osmUserAgentCtrl.text = 'com.example.ethioar_guide';
                      });
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.terrain, size: 16),
                    label: const Text('CartoDB Dark', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setState(() {
                        _osmTileUrlCtrl.text = 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png';
                        _osrmRoutingUrlCtrl.text = 'https://router.project-osrm.org';
                        _osmUserAgentCtrl.text = 'com.example.ethioar_guide';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Info Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: Colors.blue.shade700),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Free & Open Source',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue.shade900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'OpenStreetMap is free and open-source. Use their servers responsibly. For production, consider hosting your own tile server or using a paid provider.',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade700, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
