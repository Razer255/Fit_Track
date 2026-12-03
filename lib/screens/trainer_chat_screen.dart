import 'package:flutter/material.dart';

import '../config/ai_config.dart';
import '../models/chat_message.dart';
import '../models/daily_activity.dart';
import '../services/activity_tracking_service.dart';
import '../services/exercise_repository.dart';
import '../services/storage_service.dart';
import '../services/trainer_llm_service.dart';
import '../theme/app_theme.dart';

class TrainerChatScreen extends StatefulWidget {
  const TrainerChatScreen({
    super.key,
    required this.trackingService,
    required this.exerciseRepository,
    required this.storageService,
    required this.llmService,
    this.pendingPrompt,
    required this.onPendingPromptConsumed,
    required this.onOpenProfileTab,
  });

  final ActivityTrackingService trackingService;
  final ExerciseRepository exerciseRepository;
  final StorageService storageService;
  final TrainerLlmService llmService;
  final String? pendingPrompt;
  final VoidCallback onPendingPromptConsumed;
  final VoidCallback onOpenProfileTab;

  @override
  State<TrainerChatScreen> createState() => _TrainerChatScreenState();
}

class _TrainerChatScreenState extends State<TrainerChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late List<ChatMessage> _messages;
  bool _isSending = false;

  static const _starterPrompts = [
    'How close am I to closing my Move ring today?',
    'Build a 30-min dumbbell chest & triceps workout',
    'Give me a beginner back & biceps routine',
    'Suggest a quick cardio finisher for fat loss',
  ];

  String get _todayKey => DailyActivity.formatDateKey(DateTime.now());

  int get _usedToday => widget.storageService.getDailyTrainerUsage(_todayKey);

  int get _remainingToday =>
      (AiConfig.freeDailyMessageLimit - _usedToday).clamp(0, 99);

  bool get _isLimitReached => _remainingToday <= 0;

  @override
  void initState() {
    super.initState();
    _messages = widget.storageService.loadChatHistory();
    if (_messages.isEmpty) {
      final p = widget.trackingService.profile;
      _messages = [
        ChatMessage(
          id: 'welcome',
          role: ChatRole.assistant,
          timestamp: DateTime.now(),
          text:
              'Hey ${p.name}! I am your .CoreArc AI Personal Trainer. Your daily auto-target is ${p.dailyCalorieGoal} KCAL (${p.goal.label}) — hit 80% (${p.greenThresholdKcal} KCAL) to turn your ring Green. Ask me for meal ideas, workouts, or form cues.',
        ),
      ];
    }
    _consumePendingPromptIfAny();
  }

  @override
  void didUpdateWidget(covariant TrainerChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _consumePendingPromptIfAny();
  }

  void _consumePendingPromptIfAny() {
    final prompt = widget.pendingPrompt;
    if (prompt != null && prompt.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onPendingPromptConsumed();
        _send(prompt);
      });
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isSending) return;

    if (_isLimitReached) {
      _showUpgradeNotice();
      return;
    }

    _inputController.clear();
    final userMsg = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      role: ChatRole.user,
      text: text,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final weekHistory = widget.trackingService.currentWeekDays
          .map(widget.trackingService.activityForDate)
          .toList(growable: false);

      final reply = await widget.llmService.sendMessage(
        userMessage: text,
        deviceId: widget.storageService.getOrCreateDeviceId(),
        history: _messages,
        profile: widget.trackingService.profile,
        todayActivity: widget.trackingService.todayActivity,
        weekHistory: weekHistory,
        exercises: widget.exerciseRepository,
      );

      await widget.storageService.incrementDailyTrainerUsage(_todayKey);

      final botMsg = ChatMessage(
        id: '${DateTime.now().microsecondsSinceEpoch}_bot',
        role: ChatRole.assistant,
        text: reply.text,
        timestamp: DateTime.now(),
        suggestedExerciseNames: reply.suggestedExerciseNames,
      );

      if (!mounted) return;
      setState(() {
        _messages.add(botMsg);
        _isSending = false;
      });
      await widget.storageService.saveChatHistory(_messages);
      _scrollToBottom();
    } on DailyLimitReachedException {
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            id: '${DateTime.now().microsecondsSinceEpoch}_limit',
            role: ChatRole.assistant,
            text:
                'Daily free limit reached (${AiConfig.freeDailyMessageLimit}/${AiConfig.freeDailyMessageLimit} today). Pro Plan with unlimited coaching is coming soon!',
            timestamp: DateTime.now(),
          ),
        );
        _isSending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            id: '${DateTime.now().microsecondsSinceEpoch}_err',
            role: ChatRole.assistant,
            text: 'Could not reach AI Coach: $e',
            timestamp: DateTime.now(),
            isError: true,
          ),
        );
        _isSending = false;
      });
      _scrollToBottom();
    }
  }

  void _showUpgradeNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Daily free limit reached (${AiConfig.freeDailyMessageLimit}/${AiConfig.freeDailyMessageLimit}). Pro Plan upgrade coming soon!',
        ),
        backgroundColor: AppColors.surfaceElevated,
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.trackingService,
      builder: (context, _) {
        final profile = widget.trackingService.profile;
        final today = widget.trackingService.todayActivity;
        final hasLiveBackend = AiConfig.proxyUrl.trim().isNotEmpty ||
            AiConfig.devGeminiApiKey.trim().isNotEmpty;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.lime.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.lime,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'AI Personal Trainer',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${hasLiveBackend ? 'Live Coach' : 'Offline Coach'} · $_remainingToday/${AiConfig.freeDailyMessageLimit} free left today',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _isLimitReached
                                    ? AppColors.amber
                                    : AppColors.lime,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Clear chat history',
                        onPressed: () async {
                          await widget.storageService.clearChatHistory();
                          setState(() {
                            _messages = [
                              ChatMessage(
                                id: 'reset',
                                role: ChatRole.assistant,
                                timestamp: DateTime.now(),
                                text:
                                    'Fresh session ready, ${profile.name}. What are we training today?',
                              ),
                            ];
                          });
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      'Live Context: ${today.intakeCalories}/${profile.dailyCalorieGoal} KCAL (${(today.progressFor(profile.dailyCalorieGoal) * 100).round()}%) · ${today.steps} steps · ${profile.goal.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                    itemCount: _messages.length + (_isSending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isSending && index == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Coach is thinking...',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        );
                      }
                      final msg = _messages[index];
                      return _ChatBubble(message: msg);
                    },
                  ),
                ),
                if (_isLimitReached)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.green.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Free Limit Reached (${AiConfig.freeDailyMessageLimit}/${AiConfig.freeDailyMessageLimit})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Pro Plan for unlimited AI coaching — coming soon.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.black,
                            ),
                            onPressed: _showUpgradeNotice,
                            child: const Text(
                              'Pro Soon',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      scrollDirection: Axis.horizontal,
                      itemCount: _starterPrompts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        return ActionChip(
                          label: Text(_starterPrompts[i]),
                          onPressed: () => _send(_starterPrompts[i]),
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.divider),
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _send,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(
                              hintText: 'Ask your trainer anything...',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: AppColors.green,
                              shape: const CircleBorder(),
                            ),
                            onPressed: _isSending
                                ? null
                                : () => _send(_inputController.text),
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.green.withValues(alpha: 0.16)
              : message.isError
                  ? const Color(0xFF2B1215)
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isUser
                ? AppColors.green.withValues(alpha: 0.5)
                : message.isError
                    ? AppColors.crimson
                    : AppColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textPrimary,
              ),
            ),
            if (message.suggestedExerciseNames.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: message.suggestedExerciseNames
                    .map(
                      (name) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.lime,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
