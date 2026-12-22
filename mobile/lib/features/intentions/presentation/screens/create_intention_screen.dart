
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers.dart';
import 'package:go_router/go_router.dart';
class CreateIntentionScreen extends ConsumerStatefulWidget {
  const CreateIntentionScreen({super.key});

  @override
  ConsumerState<CreateIntentionScreen> createState() =>
      _CreateIntentionScreenState();
}

class _CreateIntentionScreenState
    extends ConsumerState<CreateIntentionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _minBudgetController = TextEditingController(text: '50');
  final _maxBudgetController = TextEditingController(text: '120');

  DateTime _selectedDate = DateTime.now();
  String _mealSlot = 'lunch';
  String _category = 'south_indian';
  String _dietaryPreference = 'no_preference';
  bool _isSubmitting = false;

  final Map<String, String> _mealSlots = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'evening_snack': 'Evening snack',
    'dinner': 'Dinner',
  };

  final Map<String, String> _categories = {
    'south_indian': 'South Indian',
    'north_indian': 'North Indian',
    'biryani': 'Biryani',
    'chinese': 'Chinese',
    'fast_food': 'Fast food',
    'healthy': 'Healthy food',
    'snacks': 'Snacks',
    'other': 'Other',
  };

  final Map<String, String> _dietaryOptions = {
    'vegetarian': 'Vegetarian',
    'non_vegetarian': 'Non-vegetarian',
    'vegan': 'Vegan',
    'eggetarian': 'Eggetarian',
    'no_preference': 'No preference',
  };

  @override
  void dispose() {
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    super.dispose();
  }

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
      helpText: 'Choose your meal date',
    );

    if (selected != null && mounted) {
      setState(() => _selectedDate = selected);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final minBudget = int.parse(_minBudgetController.text.trim());
    final maxBudget = int.parse(_maxBudgetController.text.trim());

    if (minBudget > maxBudget) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum budget cannot exceed maximum budget.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref.read(intentionRepositoryProvider).createOrUpdateIntention(
            mealDate: _formattedDate,
            mealSlot: _mealSlot,
            category: _category,
            dietaryPreference: _dietaryPreference,
            minBudget: minBudget,
            maxBudget: maxBudget,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your meal intention was saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      context.go('/home');
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Share meal intention'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.restaurant_menu, size: 32),
                    SizedBox(height: 12),
                    Text(
                      'What would you like to eat?',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Share your meal plans. Your response contributes '
                      'to aggregated campus demand insights.',
                      style: TextStyle(height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              _sectionTitle('1. When are you planning to eat?'),
              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  DateFormat('EEE, dd MMM yyyy').format(_selectedDate),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(height: 14),

              _dropdown(
                label: 'Meal time',
                value: _mealSlot,
                options: _mealSlots,
                onChanged: (value) => setState(() => _mealSlot = value!),
              ),

              const SizedBox(height: 24),
              _sectionTitle('2. What would you prefer?'),
              const SizedBox(height: 12),

              _dropdown(
                label: 'Food category',
                value: _category,
                options: _categories,
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 14),

              _dropdown(
                label: 'Dietary preference',
                value: _dietaryPreference,
                options: _dietaryOptions,
                onChanged: (value) =>
                    setState(() => _dietaryPreference = value!),
              ),

              const SizedBox(height: 24),
              _sectionTitle('3. What is your budget?'),
              const SizedBox(height: 8),
              const Text(
                'Enter the minimum and maximum amount you are comfortable '
                'spending (in ₹).',
                style: TextStyle(color: Colors.black54, height: 1.5),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _budgetField(
                      controller: _minBudgetController,
                      label: 'Minimum (₹)',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _budgetField(
                      controller: _maxBudgetController,
                      label: 'Maximum (₹)',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Submit meal intention'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Your individual preferences are not shown to restaurants '
                'through the aggregated demand view.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options.entries
          .map(
            (entry) => DropdownMenuItem<String>(
              value: entry.key,
              child: Text(entry.value),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _budgetField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final amount = int.tryParse(value?.trim() ?? '');

        if (amount == null) return 'Enter a valid amount';
        if (amount < 20 || amount > 2000) {
          return 'Enter ₹20–₹2000';
        }

        return null;
      },
    );
  }
}
