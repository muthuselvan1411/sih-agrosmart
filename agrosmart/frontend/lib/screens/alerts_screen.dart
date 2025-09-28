import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String _selectedFilter = 'All';

  final List<String> _filterOptions = [
    'All',
    'Critical',
    'Warning',
    'Info',
    'Resolved'
  ];

  final List<AlertItem> _alerts = [
    AlertItem(
      id: 1,
      title: 'Low Soil Moisture Detected',
      description:
          'Zone B soil moisture has dropped below 40%. Immediate irrigation recommended.',
      severity: AlertSeverity.critical,
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
      zone: 'Zone B - Fruits',
      isResolved: false,
      icon: Icons.water_drop,
    ),
    AlertItem(
      id: 2,
      title: 'Weather Alert: Heavy Rain Expected',
      description:
          'Heavy rainfall predicted for tomorrow. Consider adjusting irrigation schedule.',
      severity: AlertSeverity.warning,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      zone: 'All Zones',
      isResolved: false,
      icon: Icons.cloud,
    ),
    AlertItem(
      id: 3,
      title: 'Sensor Maintenance Required',
      description:
          'Temperature sensor in Zone A showing irregular readings. Check connection.',
      severity: AlertSeverity.warning,
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      zone: 'Zone A - Vegetables',
      isResolved: false,
      icon: Icons.sensors,
    ),
    AlertItem(
      id: 4,
      title: 'Irrigation Completed Successfully',
      description:
          'Zone C irrigation cycle completed. 45 minutes duration, 150L water used.',
      severity: AlertSeverity.info,
      timestamp: DateTime.now().subtract(const Duration(hours: 6)),
      zone: 'Zone C - Grains',
      isResolved: true,
      icon: Icons.check_circle,
    ),
    AlertItem(
      id: 5,
      title: 'High Temperature Alert',
      description:
          'Temperature in Zone D exceeded 35°C. Monitor plant stress levels.',
      severity: AlertSeverity.critical,
      timestamp: DateTime.now().subtract(const Duration(hours: 8)),
      zone: 'Zone D - Herbs',
      isResolved: true,
      icon: Icons.thermostat,
    ),
  ];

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
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  List<AlertItem> get _filteredAlerts {
    if (_selectedFilter == 'All') return _alerts;
    if (_selectedFilter == 'Resolved')
      return _alerts.where((alert) => alert.isResolved).toList();

    AlertSeverity? severity;
    switch (_selectedFilter) {
      case 'Critical':
        severity = AlertSeverity.critical;
        break;
      case 'Warning':
        severity = AlertSeverity.warning;
        break;
      case 'Info':
        severity = AlertSeverity.info;
        break;
    }

    return _alerts
        .where((alert) => alert.severity == severity && !alert.isResolved)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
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
                      _buildSummaryCards(),
                      const SizedBox(height: 24),
                      _buildFilterTabs(),
                      const SizedBox(height: 16),
                      _buildAlertsList(),
                      const SizedBox(height: 20),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewAlert,
        icon: const Icon(Icons.add_alert),
        label: const Text('New Alert'),
        backgroundColor: const Color(0xFF354024), // Kombu Green
        foregroundColor: const Color(0xFFE5D7C4), // Bone
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: const Color(0xFF354024), // Kombu Green
      foregroundColor: const Color(0xFFE5D7C4), // Bone
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Alerts & Notifications',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Color(0xFFE5D7C4), // Bone
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF354024), // Kombu Green
                Color(0xFF889063), // Moss Green
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.mark_email_read),
          onPressed: _markAllAsRead,
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: _showSettings,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSummaryCards() {
    int criticalCount = _alerts
        .where((a) => a.severity == AlertSeverity.critical && !a.isResolved)
        .length;
    int warningCount = _alerts
        .where((a) => a.severity == AlertSeverity.warning && !a.isResolved)
        .length;
    int totalCount = _alerts.where((a) => !a.isResolved).length;

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Critical',
            criticalCount.toString(),
            Icons.error,
            Colors.red,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'Warnings',
            warningCount.toString(),
            Icons.warning,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'Total Active',
            totalCount.toString(),
            Icons.notifications_active,
            Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
      String title, String count, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFCFBB99), // Tan
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF354024)
                .withValues(alpha: 0.15), // Kombu Green shadow
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: const Color(0xFF889063)
              .withValues(alpha: 0.3), // Moss Green border
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF889063)
                    .withValues(alpha: 0.2), // Moss Green background
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              count,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF4C3D19), // Café Noir
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filterOptions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = _filterOptions[index];
          final isSelected = _selectedFilter == option;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = option);
              HapticFeedback.lightImpact();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF354024) // Kombu Green
                    : const Color(0xFFE5D7C4), // Bone
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF354024) // Kombu Green
                      : const Color(0xFF889063), // Moss Green
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF354024)
                              .withValues(alpha: 0.3), // Kombu Green shadow
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                option,
                style: TextStyle(
                  color: isSelected
                      ? const Color(0xFFE5D7C4)
                      : const Color(0xFF4C3D19), // Bone/Café Noir
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAlertsList() {
    final filteredAlerts = _filteredAlerts;

    if (filteredAlerts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No alerts found',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            Text(
              'All systems are running normally',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[500],
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredAlerts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildAlertCard(filteredAlerts[index]),
    );
  }

  Widget _buildAlertCard(AlertItem alert) {
    Color severityColor = _getSeverityColor(alert.severity);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE5D7C4), // Bone
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF354024)
                .withValues(alpha: 0.15), // Kombu Green shadow
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: alert.isResolved
              ? const Color(0xFF889063).withValues(alpha: 0.3) // Moss Green
              : severityColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: severityColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    alert.icon,
                    color: severityColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              alert.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    decoration: alert.isResolved
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color:
                                        alert.isResolved ? Colors.grey : null,
                                  ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: severityColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              alert.severity.name.toUpperCase(),
                              style: TextStyle(
                                color: severityColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.zone,
                        style: const TextStyle(
                          color: Color(0xFF4C3D19), // Café Noir
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              alert.description,
              style: TextStyle(
                color: alert.isResolved
                    ? const Color(0xFF889063) // Moss Green for resolved
                    : const Color(0xFF4C3D19), // Café Noir for active
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatTimestamp(alert.timestamp),
                  style: const TextStyle(
                    color: Color(0xFF889063), // Moss Green
                    fontSize: 12,
                  ),
                ),
                Row(
                  children: [
                    if (!alert.isResolved) ...[
                      TextButton(
                        onPressed: () => _resolveAlert(alert),
                        child: const Text('Resolve'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    TextButton(
                      onPressed: () => _showAlertDetails(alert),
                      child: const Text('Details'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getSeverityColor(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.critical:
        return Colors.red;
      case AlertSeverity.warning:
        return Colors.orange;
      case AlertSeverity.info:
        return Colors.blue;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }

  void _resolveAlert(AlertItem alert) {
    setState(() {
      alert.isResolved = true;
    });
    HapticFeedback.mediumImpact();
    _performAction('Alert resolved: ${alert.title}');
  }

  void _showAlertDetails(AlertItem alert) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                alert.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Text('Zone: ${alert.zone}'),
              Text('Time: ${alert.timestamp.toString()}'),
              Text('Severity: ${alert.severity.name}'),
              const SizedBox(height: 16),
              Text(alert.description),
              const SizedBox(height: 20),
              if (!alert.isResolved)
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _resolveAlert(alert);
                  },
                  child: const Text('Mark as Resolved'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _createNewAlert() {
    _performAction('Opening alert creation form...');
  }

  void _markAllAsRead() {
    _performAction('Marked all alerts as read');
  }

  void _showSettings() {
    _performAction('Opening alert settings...');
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

class AlertItem {
  final int id;
  final String title;
  final String description;
  final AlertSeverity severity;
  final DateTime timestamp;
  final String zone;
  bool isResolved;
  final IconData icon;

  AlertItem({
    required this.id,
    required this.title,
    required this.description,
    required this.severity,
    required this.timestamp,
    required this.zone,
    required this.isResolved,
    required this.icon,
  });
}

enum AlertSeverity { critical, warning, info }
