import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.trackingService,
    required this.onComplete,
  });

  final ActivityTrackingService trackingService;
  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final TextEditingController _nameController;
  late int _age;
  late double _heightCm;
  late double _weightKg;
  late FitnessGoal _goal;
  late int _calorieGoal;
  late int _stepGoal;
  late TrainerTone _tone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.trackingService.profile;
    _nameController = TextEditingController(
      text: p.name == 'Athlete' ? '' : p.name,
    );
    _age = p.age;
    _heightCm = p.heightCm;
    _weightKg = p.weightKg;
    _goal = p.goal;
    _calorieGoal = p.dailyCalorieGoal;
    _stepGoal = p.dailyStepGoal;
    _tone = p.trainerTone;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final name = _nameController.text.trim().isEmpty
        ? 'Athlete'
        : _nameController.text.trim();
    final updated = widget.trackingService.profile.copyWith(
      name: name,
      age: _age,
      heightCm: _heightCm,
      weightKg: _weightKg,
      goal: _goal,
      dailyCalorieGoal: _calorieGoal,
      dailyStepGoal: _stepGoal,
      trainerTone: _tone,
      onboardingComplete: true,
    );
    await widget.trackingService.updateProfile(updated);
    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.crimson, width: 5),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FitRing AI',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Personalize your Move ring & AI coach',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text(
              'What should your coach call you?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Your first name (e.g., Alex)',
              ),
            ),
            const SizedBox(height: 24),
            _SectionLabel(
              title: 'Primary Goal',
              trailing: _goal.label,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FitnessGoal.values.map((goal) {
                final selected = goal == _goal;
                return ChoiceChip(
                  label: Text(goal.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _goal = goal),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.crimson.withValues(alpha: 0.22),
                  side: BorderSide(
                    color: selected ? AppColors.crimson : AppColors.divider,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            _SliderTile(
              title: 'Age',
              valueLabel: '$_age yrs',
              value: _age.toDouble(),
              min: 14,
              max: 80,
              divisions: 66,
              onChanged: (v) => setState(() => _age = v.round()),
            ),
            _SliderTile(
              title: 'Height',
              valueLabel: '${_heightCm.round()} cm',
              value: _heightCm,
              min: 130,
              max: 220,
              divisions: 90,
              onChanged: (v) => setState(() => _heightCm = v.roundToDouble()),
            ),
            _SliderTile(
              title: 'Weight',
              valueLabel: '${_weightKg.round()} kg',
              value: _weightKg,
              min: 40,
              max: 160,
              divisions: 120,
              onChanged: (v) => setState(() => _weightKg = v.roundToDouble()),
            ),
            const SizedBox(height: 12),
            _SliderTile(
              title: 'Daily Move Ring Goal',
              valueLabel: '$_calorieGoal KCAL',
              value: _calorieGoal.toDouble(),
              min: 120,
              max: 1200,
              divisions: 54,
              accent: AppColors.crimson,
              onChanged: (v) =>
                  setState(() => _calorieGoal = ((v / 20).round() * 20)),
            ),
            _SliderTile(
              title: 'Daily Step Target',
              valueLabel: '$_stepGoal steps',
              value: _stepGoal.toDouble(),
              min: 3000,
              max: 20000,
              divisions: 34,
              accent: AppColors.lime,
              onChanged: (v) =>
                  setState(() => _stepGoal = ((v / 500).round() * 500)),
            ),
            const SizedBox(height: 16),
            const _SectionLabel(title: 'AI Trainer Tone'),
            const SizedBox(height: 8),
            ...TrainerTone.values.map((tone) {
              final selected = tone == _tone;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _tone = tone),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.lime : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected ? AppColors.lime : AppColors.textMuted,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tone.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                tone.description,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.crimson,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _saving ? null : _finish,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Start Closing Rings',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.crimson,
            ),
          ),
      ],
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.accent = AppColors.textPrimary,
  });

  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                valueLabel,
                style: TextStyle(
                  fontSize: 15,
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              inactiveTrackColor: AppColors.surfaceElevated,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.15),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
