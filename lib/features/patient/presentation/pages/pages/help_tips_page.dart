import 'package:flutter/material.dart';

class HelpTipsPage extends StatelessWidget {
  const HelpTipsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Tips'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _TipCard(
            icon: Icons.location_on_outlined,
            title: 'Improving Distance Accuracy',
            tips: [
              'Ensure location permission is granted to the app.',
              'Enable GPS/high accuracy mode on your device.',
              'Use the Update Location button to refresh your position.',
            ],
          ),
          SizedBox(height: 12),
          _TipCard(
            icon: Icons.medical_services_outlined,
            title: 'Finding Medicines',
            tips: [
              'Use search to quickly find a medicine by name.',
              'Filter by categories such as Pain Relief or Antibiotics.',
              'Tap a pharmacy to see availability and details.',
            ],
          ),
          SizedBox(height: 12),
          _TipCard(
            icon: Icons.favorite_border,
            title: 'Favorites',
            tips: [
              'Tap the heart icon to add items to Favorites.',
              'Access Favorites from the dashboard or the drawer.',
            ],
          ),
          SizedBox(height: 12),
          _TipCard(
            icon: Icons.help_outline,
            title: 'Need More Help?',
            tips: [
              'If an action fails, try again after checking your internet.',
              'Make sure you are logged in with the correct account.',
              'Contact support if the issue persists.',
            ],
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> tips;

  const _TipCard({
    required this.icon,
    required this.title,
    required this.tips,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...tips.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(
                        t,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
