import 'package:flutter/material.dart';

class IconTestScreen extends StatelessWidget {
  const IconTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Icon Diagnostic Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Diagnostic Information
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🔍 Icon Diagnostic Information:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Platform: ${Theme.of(context).platform}'),
                  Text(
                      'Material Design: ${Theme.of(context).useMaterial3 ? "Material 3" : "Material 2"}'),
                  Text('Icon Theme: ${Theme.of(context).iconTheme}'),
                  const SizedBox(height: 8),
                  const Text(
                    'If you can see these colored icons below, then Material Icons are working:',
                    style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              '✅ Basic Material Icons Test:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Test basic Material Icons with explicit colors
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Icon(Icons.home, size: 40, color: Colors.blue[700]),
                      const SizedBox(height: 4),
                      const Text('Home', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.person, size: 40, color: Colors.green[700]),
                      const SizedBox(height: 4),
                      const Text('Person', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.notifications,
                          size: 40, color: Colors.orange[700]),
                      const SizedBox(height: 4),
                      const Text('Notify', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.settings, size: 40, color: Colors.purple[700]),
                      const SizedBox(height: 4),
                      const Text('Settings', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              '🌾 Dashboard-Specific Icons Test:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Test specific icons used in dashboard
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Icon(Icons.wb_sunny,
                              size: 40, color: Colors.amber[700]),
                          const SizedBox(height: 4),
                          const Text('Weather', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.water_drop,
                              size: 40, color: Colors.blue[700]),
                          const SizedBox(height: 4),
                          const Text('Water', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.air, size: 40, color: Colors.grey[700]),
                          const SizedBox(height: 4),
                          const Text('Wind', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.analytics,
                              size: 40, color: Colors.deepPurple[700]),
                          const SizedBox(height: 4),
                          const Text('Analytics',
                              style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Icon(Icons.play_circle_filled,
                              size: 40, color: Colors.green[700]),
                          const SizedBox(height: 4),
                          const Text('Play', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.notifications_active,
                              size: 40, color: Colors.red[700]),
                          const SizedBox(height: 4),
                          const Text('Alert', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.refresh,
                              size: 40, color: Colors.teal[700]),
                          const SizedBox(height: 4),
                          const Text('Refresh', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(Icons.info, size: 40, color: Colors.indigo[700]),
                          const SizedBox(height: 4),
                          const Text('Info', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              '🎯 IconButton Test:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Favorite icon works!')),
                          );
                        },
                        icon: Icon(Icons.favorite, color: Colors.red[700]),
                        iconSize: 40,
                      ),
                      const Text('Tap me', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Star icon works!')),
                          );
                        },
                        icon: Icon(Icons.star, color: Colors.amber[700]),
                        iconSize: 40,
                      ),
                      const Text('Tap me', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Thumb up works!')),
                          );
                        },
                        icon: Icon(Icons.thumb_up, color: Colors.blue[700]),
                        iconSize: 40,
                      ),
                      const Text('Tap me', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              '⚠️ Problematic Color Test:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'These icons might be invisible due to color matching background:',
              style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Container(
                        color: Colors.white,
                        child: Icon(Icons.home, size: 40, color: Colors.white),
                      ),
                      const Text('White on White',
                          style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Container(
                        color: Colors.grey[100],
                        child: Icon(Icons.person,
                            size: 40, color: Colors.grey[100]),
                      ),
                      const Text('Light Grey', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Container(
                        color: Colors.transparent,
                        child: const Icon(Icons.notifications,
                            size: 40, color: Colors.transparent),
                      ),
                      const Text('Transparent', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to Dashboard'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'If you can see all the colored icons above, '
                            'then Material Icons are working properly in your app!',
                          ),
                          duration: Duration(seconds: 5),
                        ),
                      );
                    },
                    icon: const Icon(Icons.info),
                    label: const Text('Show Result'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Debug information
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '💡 Troubleshooting Tips:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                      '1. If no icons are visible, check if uses-material-design: true in pubspec.yaml'),
                  Text(
                      '2. If icons are barely visible, check color contrast with background'),
                  Text(
                      '3. If only some icons are missing, they might be using incorrect icon names'),
                  Text(
                      '4. Try hot restart (not hot reload) if icons suddenly disappeared'),
                  Text(
                      '5. Check if any custom IconTheme is overriding default colors'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
