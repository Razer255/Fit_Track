import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/activity_tracking_service.dart';
import '../theme/app_theme.dart';
import '../widgets/core_arc_logo.dart';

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
  late BiologicalSex _sex;
  late int _age;
  late double _heightCm;
  late double _weightKg;
  late FitnessGoal _goal;
  late TrainerTone _tone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.trackingService.profile;
    _nameController = TextEditingController(
      text: p.name == 'Athlete' ? '' : p.name,
    );
    _sex = p.sex;
    _age = p.age;
    _heightCm = p.heightCm;
    _weightKg = p.weightKg;
    _goal = p.goal;
    _tone = p.trainerTone;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  UserProfile get _previewProfile {
    final name = _nameController.text.trim().isEmpty
        ? 'Athlete'
        : _nameController.text.trim();
    final stepGoal = switch (_goal) {
      FitnessGoal.fatLoss => 10000,
      FitnessGoal.endurance => 11000,
      FitnessGoal.muscleGain => 8000,
      FitnessGoal.generalHealth => 8500,
    };
    return widget.trackingService.profile.copyWith(
      name: name,
      sex: _sex,
      age: _age,
      heightCm: _heightCm,
      weightKg: _weightKg,
      goal: _goal,
      dailyStepGoal: stepGoal,
      trainerTone: _tone,
      onboardingComplete: true,
    );
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.trackingService.updateProfile(_previewProfile);
    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewProfile;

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
                    border: Border.all(color: AppColors.green, width: 5),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CoreArcLogo(fontSize: 26),
                      SizedBox(height: 3),
                      Text(
                        'Personalize your profile & auto KCAL ring',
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
            const SizedBox(height: 24),
            const Text(
              'Your Name',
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
            const SizedBox(height: 20),
            const _SectionLabel(title: 'Biological Sex (for BMR calculation)'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BiologicalSex.values.map((s) {
                final selected = s == _sex;
                return ChoiceChip(
                  label: Text(s.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _sex = s),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.green.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: selected ? AppColors.green : AppColors.divider,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _SliderTile(
              title: 'Age',
              valueLabel: '$_age yrs',
              value: _age.toDouble(),
              min: 14,
              max: 80,
              divisions: 66,
              accent: Colors.white,
              onChanged: (v) => setState(() => _age = v.round()),
            ),
            _SliderTile(
              title: 'Height',
              valueLabel: '${_heightCm.round()} cm',
              value: _heightCm,
              min: 130,
              max: 220,
              divisions: 90,
              accent: Colors.white,
              onChanged: (v) => setState(() => _heightCm = v.roundToDouble()),
            ),
            _SliderTile(
              title: 'Weight',
              valueLabel: '${_weightKg.round()} kg',
              value: _weightKg,
              min: 40,
              max: 160,
              divisions: 120,
              accent: Colors.white,
              onChanged: (v) => setState(() => _weightKg = v.roundToDouble()),
            ),
            const SizedBox(height: 14),
            _SectionLabel(
              title: 'Goal Type',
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
                  selectedColor: AppColors.green.withValues(alpha: 0.22),
                  side: BorderSide(
                    color: selected ? AppColors.green : AppColors.divider,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.green.withValues(alpha: 0.5)),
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
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${preview.dailyCalorieGoal}',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'KCAL / day',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_goal.subtitle} · Ring turns Green at 80% (${preview.greenThresholdKcal} KCAL)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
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
                        color: selected ? AppColors.green : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected ? AppColors.green : AppColors.textMuted,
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
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.black,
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
                          color: Colors.black,
                        ),
                      )
                    : const Text(
                        'Launch .CoreArc',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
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
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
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
    this.accent = AppColors.green,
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
      padding: const EdgeInsets.only(bottom: 6),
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
              activeTrackColor: AppColors.green,
              inactiveTrackColor: AppColors.surfaceElevated,
              thumbColor: Colors.white,
              overlayColor: AppColors.green.withValues(alpha: 0.18),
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
