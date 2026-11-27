import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.trackingService});

  final ActivityTrackingService trackingService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _apiKeyController;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    final p = widget.trackingService.profile;
    _nameController = TextEditingController(text: p.name);
    _apiKeyController = TextEditingController(text: p.geminiApiKey);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveEdits() async {
    final current = widget.trackingService.profile;
    await widget.trackingService.updateProfile(
      current.copyWith(
        name: _nameController.text.trim().isEmpty
            ? current.name
            : _nameController.text.trim(),
        geminiApiKey: _apiKeyController.text.trim(),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile & AI settings saved locally'),
          backgroundColor: AppColors.surfaceElevated,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.trackingService,
      builder: (context, _) {
        final p = widget.trackingService.profile;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
              children: [
                const Text(
                  'Profile & Settings',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'BMR ${p.estimatedBmrKcal} KCAL · TDEE ${p.maintenanceTdeeKcal} KCAL',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.green.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AUTO-CALCULATED DAILY KCAL TARGET',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p.dailyCalorieGoal} KCAL / day',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p.goal.label} (${p.goal.subtitle}) · Turns Green at 80% (${p.greenThresholdKcal} KCAL)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Body Metrics & Goal (Auto-updates KCAL)',
                  children: [
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<BiologicalSex>(
                      initialValue: p.sex,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Sex'),
                      items: BiologicalSex.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: (s) {
                        if (s != null) {
                          widget.trackingService.updateProfile(
                            p.copyWith(sex: s),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<FitnessGoal>(
                      initialValue: p.goal,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Goal Type'),
                      items: FitnessGoal.values
                          .map(
                            (g) => DropdownMenuItem(
                              value: g,
                              child: Text(g.label),
                            ),
                          )
                          .toList(),
                      onChanged: (g) {
                        if (g != null) {
                          widget.trackingService.updateProfile(
                            p.copyWith(goal: g),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    _GoalRow(
                      label: 'Age',
                      value: '${p.age} yrs',
                      onMinus: () => widget.trackingService.updateProfile(
                        p.copyWith(age: (p.age - 1).clamp(14, 80)),
                      ),
                      onPlus: () => widget.trackingService.updateProfile(
                        p.copyWith(age: (p.age + 1).clamp(14, 80)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _GoalRow(
                      label: 'Height',
                      value: '${p.heightCm.round()} cm',
                      onMinus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          heightCm: (p.heightCm - 1).clamp(130, 220),
                        ),
                      ),
                      onPlus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          heightCm: (p.heightCm + 1).clamp(130, 220),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _GoalRow(
                      label: 'Weight',
                      value: '${p.weightKg.round()} kg',
                      onMinus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          weightKg: (p.weightKg - 1).clamp(40, 160),
                        ),
                      ),
                      onPlus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          weightKg: (p.weightKg + 1).clamp(40, 160),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _GoalRow(
                      label: 'Daily Step Target',
                      value: '${p.dailyStepGoal}',
                      onMinus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          dailyStepGoal:
                              (p.dailyStepGoal - 500).clamp(2000, 30000),
                        ),
                      ),
                      onPlus: () => widget.trackingService.updateProfile(
                        p.copyWith(
                          dailyStepGoal:
                              (p.dailyStepGoal + 500).clamp(2000, 30000),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Sensors & Health Sync',
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.green,
                      title: const Text(
                        'Simulator Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        p.simulatorMode
                            ? 'Using test controls & simulated weekly rings'
                            : 'Using phone pedometer + Health Connect / HealthKit',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      value: p.simulatorMode,
                      onChanged: (val) => widget.trackingService.updateProfile(
                        p.copyWith(simulatorMode: val),
                      ),
                    ),
                    const Divider(color: AppColors.divider),
                    const SizedBox(height: 6),
                    Text(
                      'Status: ${widget.trackingService.sensorStatusMessage}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.green,
                          side: const BorderSide(color: AppColors.divider),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: widget.trackingService.isSyncingHealth
                            ? null
                            : widget.trackingService.syncWithSystemHealth,
                        icon: const Icon(
                          Icons.health_and_safety_outlined,
                          size: 18,
                        ),
                        label: const Text('Sync Health Connect / Apple Health'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'AI Personal Trainer (Gemini)',
                  children: [
                    DropdownButtonFormField<TrainerTone>(
                      initialValue: p.trainerTone,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Coach Tone'),
                      items: TrainerTone.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
                          )
                          .toList(),
                      onChanged: (t) {
                        if (t != null) {
                          widget.trackingService.updateProfile(
                            p.copyWith(trainerTone: t),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: p.geminiModel,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Gemini Model'),
                      items: const [
                        DropdownMenuItem(
                          value: 'gemini-2.5-flash',
                          child: Text('gemini-2.5-flash (Fastest)'),
                        ),
                        DropdownMenuItem(
                          value: 'gemini-2.5-pro',
                          child: Text('gemini-2.5-pro (Deep Reasoning)'),
                        ),
                      ],
                      onChanged: (m) {
                        if (m != null) {
                          widget.trackingService.updateProfile(
                            p.copyWith(geminiModel: m),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apiKeyController,
                      obscureText: _obscureKey,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Gemini API Key',
                        hintText: 'AIza...',
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                          icon: Icon(
                            _obscureKey
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _saveEdits,
                        child: const Text(
                          'Save Profile & API Key',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceElevated,
            foregroundColor: AppColors.textPrimary,
          ),
          onPressed: onMinus,
          icon: const Icon(Icons.remove_rounded),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceElevated,
            foregroundColor: AppColors.textPrimary,
          ),
          onPressed: onPlus,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
