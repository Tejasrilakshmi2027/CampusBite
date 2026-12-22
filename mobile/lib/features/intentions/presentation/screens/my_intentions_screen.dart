import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers.dart';

class MyIntentionsScreen extends ConsumerStatefulWidget {
  const MyIntentionsScreen({super.key});

  @override
  ConsumerState<MyIntentionsScreen> createState() =>
      _MyIntentionsScreenState();
}

class _MyIntentionsScreenState extends ConsumerState<MyIntentionsScreen> {
  late Future<List<Map<String, dynamic>>> _intentionsFuture;

  @override
  void initState() {
    super.initState();
    _loadIntentions();
  }

  void _loadIntentions() {
    _intentionsFuture =
        ref.read(intentionRepositoryProvider).getMyIntentions();
  }

  Future<void> _refresh() async {
    setState(_loadIntentions);
    await _intentionsFuture;
  }

  Future<void> _cancelIntention(
    Map<String, dynamic> intention,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel meal intention?'),
        content: const Text(
          'Are you sure you want to cancel this meal intention?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel intention'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(intentionRepositoryProvider).cancelIntention(
            intention['id'].toString(),
          );

      if (!mounted) return;

      setState(_loadIntentions);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meal intention cancelled successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  String _display(String value) {
    return value
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

  String _formatDate(String value) {
    try {
      return DateFormat('EEE, dd MMM yyyy').format(
        DateTime.parse(value),
      );
    } catch (_) {
      return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Home',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text(
          'My meal intentions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Home',
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/home'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _intentionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),
                    const SizedBox(height: 12),
                    const Text('Could not load your intentions.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final intentions = snapshot.data ?? [];

          if (intentions.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 100),
                  const Icon(
                    Icons.restaurant_menu,
                    size: 64,
                    color: Colors.black38,
                  ),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'No active meal intentions yet.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'Share what you are planning to eat!',
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/intentions/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Create meal intention'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to Home'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  '${intentions.length} active intention'
                  '${intentions.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                ...intentions.map(_buildIntentionCard),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push('/intentions/new'),
                  icon: const Icon(Icons.add),
                  label: const Text('Add another intention'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIntentionCard(Map<String, dynamic> intention) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.restaurant,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _display(intention['category'].toString()),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 19,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailRow(
              Icons.calendar_today,
              _formatDate(intention['meal_date'].toString()),
            ),
            _detailRow(
              Icons.access_time,
              _display(intention['meal_slot'].toString()),
            ),
            _detailRow(
              Icons.restaurant_menu,
              _display(intention['dietary_preference'].toString()),
            ),
            _detailRow(
              Icons.currency_rupee,
              '₹${intention['min_budget']} – ₹${intention['max_budget']}',
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Campus: ${intention['campus_id']}',
                    style: const TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _cancelIntention(intention),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                  ),
                  label: const Text('Cancel'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Icon(
            icon,
            size: 19,
            color: Colors.black54,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}