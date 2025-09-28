import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Settings values
  bool _notificationsEnabled = true;
  bool _autoIrrigation = true;
  bool _weatherAlerts = true;
  bool _dataSync = true;
  bool _darkMode = false;
  double _alertSensitivity = 0.7;
  String _language = 'English';
  String _temperatureUnit = 'Celsius';
  String _timezone = 'UTC+05:30';
  bool _aiChatbotEnabled = true;
  // Loaded from backend
  String? _farmerFirstName;
  String? _farmerLastName;
  String? _farmerEmail;
  List<Map<String, dynamic>> _zones = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _animationController.forward();
    final api = ApiService();
    if (api.token == null || api.token!.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/login', (route) => false);
        }
      });
    } else {
      _loadProfileAndZones();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.all(20.0),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildProfileSection(),
                      const SizedBox(height: 24),
                      _buildAccountSection(),
                      const SizedBox(height: 24),
                      _buildSystemSettings(),
                      const SizedBox(height: 24),
                      _buildZonesSection(),
                      const SizedBox(height: 24),
                      _buildNotificationSettings(),
                      const SizedBox(height: 24),
                      _buildGeneralSettings(),
                      const SizedBox(height: 24),
                      _buildAdvancedSettings(),
                      const SizedBox(height: 24),
                      _buildSupportSection(),
                      const SizedBox(height: 20),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAccountSection() {
    return _buildSettingsCard(
      'Account',
      [
        _buildListTile(
          'Sign out',
          'Logout from this device',
          Icons.logout,
          () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Sign out'),
                content: const Text('Are you sure you want to sign out?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sign out')),
                ],
              ),
            );
            if (confirm == true && mounted) {
              ApiService().setToken(null);
              if (mounted)
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (route) => false);
            }
          },
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.grey.shade700,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.grey.shade700,
                Colors.grey.shade800,
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.backup),
          onPressed: _backupSettings,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildProfileSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.green.shade600],
                    ),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _composeFarmerName(),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        'Farm Owner',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      if (_farmerEmail != null && _farmerEmail!.isNotEmpty)
                        Text(
                          _farmerEmail!,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[500],
                                  ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey[100],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _composeFarmerName() {
    final parts = <String>[];
    if (_farmerFirstName != null && _farmerFirstName!.isNotEmpty)
      parts.add(_farmerFirstName!);
    if (_farmerLastName != null && _farmerLastName!.isNotEmpty)
      parts.add(_farmerLastName!);
    return parts.isNotEmpty ? parts.join(' ') : 'Farmer';
  }

  Future<void> _loadProfileAndZones() async {
    try {
      final api = ApiService();
      final me = await api.me();
      final zones = await api.getZones();
      if (!mounted) return;
      setState(() {
        _farmerFirstName = (me['first_name'] ?? '') as String;
        _farmerLastName = (me['last_name'] ?? '') as String;
        _farmerEmail = (me['email'] ?? '') as String; // optional; may be empty
        _zones = zones;
      });
    } catch (e) {
      if (!mounted) return;
      // If unauthorized, redirect to login
      final msg = e.toString();
      if (msg.contains('401')) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/login', (route) => false);
          }
        });
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile or zones: $e')),
      );
    }
  }

  Widget _buildZonesSection() {
    return _buildSettingsCard(
      'Manage Zones',
      [
        for (final z in _zones) _buildZoneTile(z),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Zone'),
            onPressed: _showAddZoneDialog,
          ),
        ),
      ],
    );
  }

  Widget _buildZoneTile(Map<String, dynamic> zone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.crop_square),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (zone['name'] ?? '') as String,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  (zone['code'] ?? '') as String,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _showEditZoneDialog(zone),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDeleteZone(zone),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddZoneDialog() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Zone'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name')),
            TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Code')),
            TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok == true) {
      try {
        final created = await ApiService().createZone({
          'name': nameCtrl.text.trim(),
          'code': codeCtrl.text.trim(),
          if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
        });
        if (!mounted) return;
        setState(() => _zones.insert(0, created));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to add zone: $e')));
      }
    }
  }

  Future<void> _showEditZoneDialog(Map<String, dynamic> zone) async {
    final nameCtrl =
        TextEditingController(text: (zone['name'] ?? '') as String);
    final codeCtrl =
        TextEditingController(text: (zone['code'] ?? '') as String);
    final notesCtrl =
        TextEditingController(text: (zone['notes'] ?? '') as String);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Zone'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name')),
            TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Code')),
            TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      try {
        final updated =
            await ApiService().updateZone((zone['_id'] ?? '') as String, {
          'name': nameCtrl.text.trim(),
          'code': codeCtrl.text.trim(),
          'notes': notesCtrl.text.trim(),
        });
        if (!mounted) return;
        setState(() {
          final idx = _zones.indexWhere((z) => z['_id'] == zone['_id']);
          if (idx != -1) _zones[idx] = updated;
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to update zone: $e')));
      }
    }
  }

  Future<void> _confirmDeleteZone(Map<String, dynamic> zone) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Zone'),
        content: Text('Delete zone "${zone['name'] ?? ''}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiService().deleteZone((zone['_id'] ?? '') as String);
        if (!mounted) return;
        setState(() => _zones.removeWhere((z) => z['_id'] == zone['_id']));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to delete zone: $e')));
      }
    }
  }

  Widget _buildSystemSettings() {
    return _buildSettingsCard(
      'System Settings',
      [
        _buildSwitchTile(
          'Auto Irrigation',
          'Enable automatic irrigation based on sensor data',
          Icons.water_drop,
          _autoIrrigation,
          (value) => setState(() => _autoIrrigation = value),
        ),
        _buildSwitchTile(
          'Weather Alerts',
          'Receive notifications about weather changes',
          Icons.cloud,
          _weatherAlerts,
          (value) => setState(() => _weatherAlerts = value),
        ),
        _buildSwitchTile(
          'Data Synchronization',
          'Sync data with cloud servers',
          Icons.sync,
          _dataSync,
          (value) => setState(() => _dataSync = value),
        ),
        _buildSwitchTile(
          'AI Chatbot',
          'Enable AI-powered agricultural assistant (uses Gemini API)',
          Icons.smart_toy,
          _aiChatbotEnabled,
          (value) => setState(() => _aiChatbotEnabled = value),
        ),
        _buildSliderTile(
          'Alert Sensitivity',
          'Adjust sensitivity for automated alerts',
          Icons.tune,
          _alertSensitivity,
          (value) => setState(() => _alertSensitivity = value),
        ),
      ],
    );
  }

  Widget _buildNotificationSettings() {
    return _buildSettingsCard(
      'Notifications',
      [
        _buildSwitchTile(
          'Push Notifications',
          'Enable push notifications',
          Icons.notifications,
          _notificationsEnabled,
          (value) => setState(() => _notificationsEnabled = value),
        ),
        _buildListTile(
          'Notification Schedule',
          'Configure quiet hours and frequency',
          Icons.schedule,
          () => _showNotificationSchedule(),
        ),
        _buildListTile(
          'Alert Categories',
          'Choose which alerts to receive',
          Icons.category,
          () => _showAlertCategories(),
        ),
      ],
    );
  }

  Widget _buildGeneralSettings() {
    return _buildSettingsCard(
      'General',
      [
        _buildSwitchTile(
          'Dark Mode',
          'Enable dark theme',
          Icons.dark_mode,
          _darkMode,
          (value) => setState(() => _darkMode = value),
        ),
        _buildDropdownTile(
          'Language',
          'Select your preferred language',
          Icons.language,
          _language,
          ['English', 'Spanish', 'French', 'German', 'Hindi'],
          (value) => setState(() => _language = value ?? 'English'),
        ),
        _buildDropdownTile(
          'Temperature Unit',
          'Choose temperature display unit',
          Icons.thermostat,
          _temperatureUnit,
          ['Celsius', 'Fahrenheit'],
          (value) => setState(() => _temperatureUnit = value ?? 'Celsius'),
        ),
        _buildDropdownTile(
          'Timezone',
          'Set your local timezone',
          Icons.access_time,
          _timezone,
          ['UTC+05:30', 'UTC+00:00', 'UTC-05:00', 'UTC+08:00'],
          (value) => setState(() => _timezone = value ?? 'UTC+05:30'),
        ),
      ],
    );
  }

  Widget _buildAdvancedSettings() {
    return _buildSettingsCard(
      'Advanced',
      [
        _buildListTile(
          'Data Export',
          'Export your farm data',
          Icons.file_download,
          () => _exportData(),
        ),
        _buildListTile(
          'Reset Settings',
          'Reset all settings to defaults',
          Icons.restore,
          () => _showResetDialog(),
        ),
        _buildListTile(
          'Clear Cache',
          'Clear temporary files and cache',
          Icons.cleaning_services,
          () => _clearCache(),
        ),
        _buildListTile(
          'System Diagnostics',
          'Run system health check',
          Icons.medical_services,
          () => _runDiagnostics(),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return _buildSettingsCard(
      'Support & Information',
      [
        _buildListTile(
          'Help & Documentation',
          'Access user guides and tutorials',
          Icons.help,
          () => _showHelp(),
        ),
        _buildListTile(
          'Contact Support',
          'Get help from our support team',
          Icons.support_agent,
          () => _contactSupport(),
        ),
        _buildListTile(
          'About AgriSmart',
          'Version 2.1.0 - Build 2024.09.25',
          Icons.info,
          () => _showAbout(),
        ),
        _buildListTile(
          'Privacy Policy',
          'Review our privacy policy',
          Icons.privacy_tip,
          () => _showPrivacyPolicy(),
        ),
      ],
    );
  }

  Widget _buildSettingsCard(String title, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, IconData icon,
      bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (newValue) {
              HapticFeedback.lightImpact();
              onChanged(newValue);
            },
            activeColor: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSliderTile(String title, String subtitle, IconData icon,
      double value, ValueChanged<double> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Slider(
            value: value,
            onChanged: onChanged,
            activeColor: Theme.of(context).colorScheme.primary,
            inactiveColor: Colors.grey[300],
            divisions: 10,
            label: '${(value * 100).round()}%',
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownTile(String title, String subtitle, IconData icon,
      String value, List<String> options, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
          DropdownButton<String>(
            value: value,
            onChanged: onChanged,
            underline: Container(),
            items: options.map((String option) {
              return DropdownMenuItem<String>(
                value: option,
                child: Text(option),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(
      String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editProfile() => _performAction('Opening profile editor...');
  void _showNotificationSchedule() =>
      _performAction('Opening notification schedule...');
  void _showAlertCategories() => _performAction('Opening alert categories...');
  void _exportData() => _performAction('Exporting farm data...');
  void _clearCache() => _performAction('Clearing cache...');
  void _runDiagnostics() => _performAction('Running system diagnostics...');
  void _showHelp() => _performAction('Opening help documentation...');
  void _contactSupport() => _performAction('Opening support contact...');
  void _showAbout() => _performAction('Opening about information...');
  void _showPrivacyPolicy() => _performAction('Opening privacy policy...');
  void _backupSettings() => _performAction('Backing up settings...');

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text(
            'Are you sure you want to reset all settings to defaults? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performAction('Settings reset to defaults');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _performAction(String message) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
