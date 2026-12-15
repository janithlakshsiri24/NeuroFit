import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/habit_provider.dart';

class HabitStreakCard extends StatelessWidget {
  const HabitStreakCard({super.key});

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final now = DateTime.now();
    final currentWeekday = now.weekday; // 1 = Mon .. 7 = Sun

    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NF.surface,
        borderRadius: BorderRadius.circular(NF.radiusXl),
        border: Border.all(color: NF.border),
        boxShadow: NF.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Streak Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: NF.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: NF.accent.withValues(alpha: 0.4)),
                ),
                child: const Center(
                  child: Text('🔥', style: TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${habits.currentStreak}-DAY STREAK',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: NF.accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: Color(0xFF080D09),
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Personal Best: ${habits.bestStreak} days • Gold Tier',
                      style: const TextStyle(color: NF.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 2. Weekly Day Tracker (M T W T F S S)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final dayNum = index + 1;
              final isToday = dayNum == currentWeekday;
              final isCompleted = habits.activeWeekdays.contains(dayNum);

              return Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? NF.accent
                          : (isToday ? NF.surface2 : Colors.transparent),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCompleted
                            ? NF.accent
                            : (isToday ? NF.accent : NF.border),
                        width: isToday ? 2 : 1,
                      ),
                      boxShadow: isCompleted ? NF.voltGlow : null,
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(Icons.check, color: Color(0xFF080D09), size: 18)
                          : Text(
                              weekdays[index],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                                color: isToday ? NF.accent : NF.textMuted,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    weekdays[index],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isToday ? NF.accent : NF.textMuted,
                    ),
                  ),
                ],
              );
            }),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: NF.border, height: 1),
          ),

          // 3. Daily Habit 1: Hydration Tracker (+250ml)
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.cyan.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.water_drop_outlined, color: Colors.cyanAccent, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hydration Goal',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(
                          '${habits.waterMl} / ${habits.waterGoalMl} ml',
                          style: const TextStyle(
                              fontSize: 12, color: NF.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: habits.waterProgress,
                        backgroundColor: NF.surface2,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => habits.addWater(250),
                  borderRadius: BorderRadius.circular(NF.radiusPill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: NF.surface2,
                      borderRadius: BorderRadius.circular(NF.radiusPill),
                      border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
                    ),
                    child: const Text(
                      '+250ml',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.cyanAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 4. Daily Habit 2: Mobility & Recovery Check-in
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: NF.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.self_improvement_rounded, color: NF.accent, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('10-Min Mobility & Stretch',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      habits.mobilityDone
                          ? 'Completed for today • Recovery boosted'
                          : 'Daily tissue recovery & foam rolling',
                      style: TextStyle(
                        fontSize: 11,
                        color: habits.mobilityDone ? NF.accent : NF.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => habits.toggleMobility(),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: habits.mobilityDone ? NF.accent : NF.surface2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: habits.mobilityDone ? NF.accent : NF.border,
                    ),
                  ),
                  child: habits.mobilityDone
                      ? const Icon(Icons.check, color: Color(0xFF080D09), size: 20)
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
