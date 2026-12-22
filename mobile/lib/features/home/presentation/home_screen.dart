
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';


class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late Future<Map<String, dynamic>> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = ref.read(authRepositoryProvider).getProfile();
  }

  Future<void> _refreshProfile() async {
    setState(() {
      _profileFuture = ref.read(authRepositoryProvider).getProfile();
    });
    await _profileFuture;
  }

  Future<void> _logout() async {
    await ref.read(authRepositoryProvider).logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CampusBite'),
        actions: [
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 100),
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Could not load your profile.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: _refreshProfile,
                      child: const Text('Try again'),
                    ),
                  ),
                ],
              );
            }

            final profile = snapshot.data ?? {};
            final name = profile['name']?.toString() ?? 'Student';
            final campus = profile['campus_id']?.toString() ?? 'Your campus';

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'WELCOME TO CAMPUSBITE',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Hi, $name!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        campus,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Predict demand. Discover affordable meals. '
                        'Help reduce food waste.',
                        style: TextStyle(
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Explore CampusBite',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                _FeatureTile(
                   icon: Icons.restaurant_menu,
                   title: 'Share meal intention',
                   subtitle: 'Tell us what you may want to eat.',
                   onTap: () => context.push('/intentions/new'),
                 ),
                 _FeatureTile(
                    icon: Icons.receipt_long,
                    title: 'My meal intentions',
                    subtitle: 'View and manage your saved meal plans.',
                    onTap: () => context.push('/intentions'),
                 ),
                _FeatureTile(
                  icon: Icons.insights,
                  title: 'Campus demand insights',
                  subtitle: 'Explore aggregated meal demand.',
                  onTap: () => _showComingSoon(context),
                ),
                _FeatureTile(
                  icon: Icons.local_offer,
                  title: 'Affordable meal offers',
                  subtitle: 'Discover offers from campus restaurants.',
                  onTap: () => _showComingSoon(context),
                ),
                _FeatureTile(
                  icon: Icons.person_outline,
                  title: 'My profile',
                  subtitle: 'Your registered CampusBite account.',
                  onTap: () => _showComingSoon(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This feature will be implemented in the next milestone.'),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
