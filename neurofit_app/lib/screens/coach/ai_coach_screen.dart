import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/health_provider.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? category;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.category,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Thrown when no signed-in account exists, so the chat goes straight to the
/// on-device coaching fallback instead of an unauthenticated network call.
class _CoachOffline implements Exception {
  const _CoachOffline();
}

class AICoachScreen extends StatefulWidget {
  const AICoachScreen({super.key});

  @override
  State<AICoachScreen> createState() => _AICoachScreenState();
}

class _AICoachScreenState extends State<AICoachScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  static const List<String> _quickPrompts = [
    'How should I train with my readiness score today?',
    'Give me a squat form checklist to protect my knees',
    'Post-workout meal & protein recommendations',
    'How do I break through a bench press plateau?',
    'Should I deload if my HRV dropped?',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialGreeting();
  }

  void _loadInitialGreeting() {
    final health = context.read<HealthProvider>();
    final auth = context.read<AuthProvider>();
    final name = auth.user?.displayName.split(' ').first ?? 'Athlete';
    final readiness = health.readinessScore?.score;

    String greeting =
        'Hello $name! I am your NeuroFit AI Coach, specialized in biomechanical form, recovery science, and progressive overload.';

    if (readiness != null) {
      if (readiness >= 80) {
        greeting +=
            '\n\n⚡ Your readiness is **$readiness/100 (Prime State)**. Your nervous system is primed for high-intensity compound lifts today.';
      } else if (readiness >= 60) {
        greeting +=
            '\n\n⚡ Your readiness is **$readiness/100 (Moderate)**. Standard volume is recommended with strict adherence to form.';
      } else {
        greeting +=
            '\n\n⚠️ Your readiness is **$readiness/100 (Sub-optimal)**. Elevated autonomic fatigue detected. I advise active recovery, mobility, or a technical deload.';
      }
    }

    _messages.add(ChatMessage(
      text: greeting,
      isUser: false,
      category: 'welcome',
    ));
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isTyping) return;

    _textCtrl.clear();
    setState(() {
      _messages.add(ChatMessage(text: trimmed, isUser: true));
      _isTyping = true;
    });
    _scrollToBottom();

    final health = context.read<HealthProvider>();
    final auth = context.read<AuthProvider>();
    final readiness = health.readinessScore?.score ?? 75;
    final goal = auth.user?.fitnessGoal ?? 'general_fitness';

    String responseText;
    try {
      // 1. Try the remote FastAPI coach chat endpoint. The endpoint requires a
      // Firebase ID token and enforces a per-user quota, so demo/offline users
      // skip the network call entirely.
      final token =
          await firebase_auth.FirebaseAuth.instance.currentUser?.getIdToken();
      if (token == null) throw const _CoachOffline();
      final url = Uri.parse('${AppConstants.apiBaseUrl}/training/coach/chat');
      final res = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'message': trimmed,
              'readiness_score': readiness,
              'fitness_goal': goal,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        responseText = data['reply'] ??
            data['message'] ??
            _generateLocalCoaching(trimmed, readiness, goal);
      } else {
        responseText = _generateLocalCoaching(trimmed, readiness, goal);
      }
    } catch (_) {
      // 2. Offline / local fallback prescriptive intelligence
      await Future.delayed(
          const Duration(milliseconds: 600)); // Natural typing rhythm
      responseText = _generateLocalCoaching(trimmed, readiness, goal);
    }

    if (!mounted) return;
    setState(() {
      _isTyping = false;
      _messages.add(ChatMessage(text: responseText, isUser: false));
    });
    _scrollToBottom();
  }

  String _generateLocalCoaching(String prompt, int readiness, String goal) {
    final p = prompt.toLowerCase();

    if (p.contains('readiness') ||
        p.contains('score') ||
        p.contains('today') ||
        p.contains('tired')) {
      if (readiness >= 80) {
        return 'Based on your readiness score of **$readiness/100**, your parasympathetic recovery is optimal.\n\n'
            '• **Intensity Recommendation:** 85-92% 1RM for primary compound lifts.\n'
            '• **Volume:** 4-5 working sets with 2-3 minutes rest.\n'
            '• **Focus:** Perfect form on high neural-drive lifts like Squats or Bench Press.';
      } else if (readiness >= 60) {
        return 'Your recovery score is **$readiness/100 (Moderate)**.\n\n'
            '• **Intensity Recommendation:** 70-80% 1RM (RPE 7-8).\n'
            '• **Strategy:** Maintain target reps but avoid training to absolute muscular failure.\n'
            '• **Focus:** Hypertrophy accessory work with strict movement tempo (3s eccentric).';
      } else {
        return 'Your current readiness is **$readiness/100 (Compromised Recovery)**.\n\n'
            '• **Prescription:** Pivot away from heavy spinal loading.\n'
            '• **Substitute:** Perform zone-2 cardio (120-130 BPM) for 25 mins or hip/thoracic mobility drills.\n'
            '• **Objective:** Facilitate blood flow without creating further central nervous system fatigue.';
      }
    }

    if (p.contains('squat') || p.contains('knee') || p.contains('leg')) {
      return 'Here is your **Biomechanical Squat Checklist**:\n\n'
          '1. **Foot Placement:** Shoulder-width apart, toes flared 15-30° outward.\n'
          '2. **Knee Tracking:** Drive your knees out in line with your 2nd toe — prevent knee valgus (inward caving).\n'
          '3. **Depth:** Crease of the hip below the top of the knee (parallel or below).\n'
          '4. **Torso & Brace:** 360° diaphragmatic breath into the belt/abdomen before descending; keep chest upright.\n'
          '5. **Bar Path:** Keep the barbell directly over mid-foot throughout the entire ascent.';
    }

    if (p.contains('bench') || p.contains('plateau') || p.contains('chest')) {
      return 'To break through your **Strength Plateau**:\n\n'
          '• **Address Sticking Points:** If you fail off the chest, add 2-second paused reps. If you fail at lockout, strengthen triceps with close-grip bench and pin presses.\n'
          '• **Micro-Loading:** Progress in 1.25kg increments rather than 2.5kg jumps.\n'
          '• **Scapular Retraction:** Pinch shoulder blades down and back into the bench for a stable pressing platform.\n'
          '• **Leg Drive:** Push heels into the floor to transfer ground force through the kinetic chain.';
    }

    if (p.contains('meal') ||
        p.contains('protein') ||
        p.contains('nutrition') ||
        p.contains('eat') ||
        p.contains('diet')) {
      return 'Here is your **Prescriptive Post-Workout Nutrition Protocol**:\n\n'
          '• **Protein Target:** 0.3-0.4g per kg of bodyweight (typically 25-40g high-quality protein) within 2 hours post-training.\n'
          '• **Carbohydrate Replenishment:** 0.5-0.8g/kg fast-to-moderate digesting carbs (rice, oats, sweet potatoes, fruit) to replenish glycogen stores.\n'
          '• **Leucine Threshold:** Ensure at least 2.5-3.0g of leucine per meal to maximally trigger muscle protein synthesis (mTOR).\n'
          '• **Hydration:** Replenish 1.25x the fluid lost during the session.';
    }

    if (p.contains('deload') || p.contains('hrv') || p.contains('rest')) {
      return 'When your HRV drops consecutively for 48-72 hours, an active deload is indicated.\n\n'
          '• Reduce working volume by **40-50%** (cut sets from 4 to 2).\n'
          '• Keep the load moderate (**65-70% 1RM**).\n'
          '• Do not test 1RM or train to failure this week. This clears accumulated systemic fatigue while preserving neuromuscular skill.';
    }

    // Default intelligent athletic response
    return 'Great question regarding your training strategy.\n\n'
        'As an athletic system, NeuroFit balances **progressive overload** with **physiological recovery**:\n\n'
        '1. Consistently track your RPE (Rate of Perceived Exertion) on working sets.\n'
        '2. Match high-volume training days to high readiness scores (80+).\n'
        '3. Use our **Vision Coach** camera mode during sets to ensure your joint angles remain within safe biomechanical thresholds.\n\n'
        'Would you like a specific workout adjustment or form drill breakdown?';
  }

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final readiness = health.readinessScore?.score;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: NF.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NF.accent.withValues(alpha: 0.4)),
              ),
              child: const Icon(Icons.psychology_outlined,
                  color: NF.accent, size: 22),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NEUROFIT AI COACH',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                          color: NF.accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    const Text('Active • Sports Science Engine',
                        style: TextStyle(color: NF.textMuted, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (readiness != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: NF.surface2,
                    borderRadius: BorderRadius.circular(NF.radiusPill),
                    border: Border.all(color: NF.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, color: NF.accent, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        '$readiness',
                        style: const TextStyle(
                          color: NF.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Message List
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length && _isTyping) {
                    return _buildTypingIndicator();
                  }
                  final msg = _messages[index];
                  return _buildMessageBubble(msg);
                },
              ),
            ),

            // Quick Prompt Chips
            Container(
              height: 42,
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final prompt = _quickPrompts[i];
                  return ActionChip(
                    backgroundColor: NF.surface,
                    side: const BorderSide(color: NF.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(NF.radiusPill),
                    ),
                    label: Text(
                      prompt,
                      style: const TextStyle(
                          fontSize: 12, color: NF.textSecondary),
                    ),
                    onPressed: () => _sendMessage(prompt),
                  );
                },
              ),
            ),

            // Input Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              decoration: const BoxDecoration(
                color: NF.bg,
                border: Border(top: BorderSide(color: NF.border, width: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: NF.surface,
                        borderRadius: BorderRadius.circular(NF.radiusPill),
                        border: Border.all(color: NF.border),
                      ),
                      child: TextField(
                        controller: _textCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _sendMessage,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          hintText:
                              'Ask Coach about form, recovery, or diet...',
                          hintStyle:
                              TextStyle(color: NF.textMuted, fontSize: 13),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 18, vertical: 12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: NF.action,
                      shape: BoxShape.circle,
                      boxShadow: NF.voltGlow,
                    ),
                    child: IconButton(
                      onPressed: () => _sendMessage(_textCtrl.text),
                      icon: const Icon(Icons.arrow_upward_rounded,
                          color: NF.bg, size: 24),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: NF.surface2,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(NF.radiusLg),
              topRight: Radius.circular(NF.radiusLg),
              bottomLeft: Radius.circular(NF.radiusLg),
              bottomRight: const Radius.circular(4),
            ),
            border: Border.all(color: NF.accent.withValues(alpha: 0.3)),
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
                fontSize: 14, height: 1.4, color: NF.textPrimary),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, right: 36),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: NF.surface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(NF.radiusLg),
            topRight: Radius.circular(NF.radiusLg),
            bottomRight: Radius.circular(NF.radiusLg),
            bottomLeft: const Radius.circular(4),
          ),
          border: Border.all(color: NF.border),
          boxShadow: NF.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: NF.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'AI COACH',
                    style: TextStyle(
                      color: NF.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              msg.text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: NF.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: NF.surface,
          borderRadius: BorderRadius.circular(NF.radiusLg),
          border: Border.all(color: NF.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: NF.accent,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Coach is analyzing physiological context...',
              style: TextStyle(fontSize: 12, color: NF.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
