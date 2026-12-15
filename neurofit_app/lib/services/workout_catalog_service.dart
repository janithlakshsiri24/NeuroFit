import '../models/exercise.dart';
import '../models/user_profile.dart';
import '../models/workout_plan.dart';
import 'catalog/muscle_building_data.dart';
import 'catalog/fat_loss_data.dart';
import 'catalog/strength_data.dart';
import 'catalog/men_workout_data.dart';
import 'catalog/women_workout_data.dart';
import 'catalog/home_workout_data.dart';

class WorkoutCategoryInfo {
  final String id;
  final String title;
  final String description;
  final String iconName;
  final String badgeText;
  final List<WorkoutPlan> plans;

  WorkoutCategoryInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.badgeText,
    required this.plans,
  });
}

class DayWorkoutPlan {
  final String dayName; // e.g. "Monday", "Tuesday"...
  final String dateString;
  final bool isRestDay;
  final String focusArea;
  final WorkoutPlan? plan;

  DayWorkoutPlan({
    required this.dayName,
    required this.dateString,
    required this.isRestDay,
    required this.focusArea,
    this.plan,
  });
}

class WorkoutCatalogService {
  // ── 6 Core Muscle & Strength Workout Categories ───────────────────────────
  static List<WorkoutCategoryInfo> get categories => [
        muscleBuildingCategory,
        fatLossCategory,
        increaseStrengthCategory,
        workoutsForMenCategory,
        workoutsForWomenCategory,
        atHomeWorkoutsCategory,
      ];

  // ── EXERCISE LISTS FOR NON-HOME (GYM) PPL & HOME ──────────────────────────

  // Gym Mon & Thu: Push (Chest, Shoulders & Triceps) — 6 Exercises, 30s Rest
  static final List<Exercise> _gymPushExercisesMon = [
    Exercise(id: 'gp1', name: 'Dumbbell Pullover', description: 'Lie across bench and lower dumbbell overhead in arc.', muscleGroup: 'Chest & Lats', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Keep core tight', 'Controlled stretch'], category: 'Chest'),
    Exercise(id: 'gp2', name: 'Dumbbell Bench Press', description: 'Press dumbbells vertically squeezing chest at top.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Retract scapula', 'Feet flat'], category: 'Chest'),
    Exercise(id: 'gp3', name: 'Arnold Press', description: 'Seated press rotating palms from facing body to forward.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Smooth rotation', 'Control weight'], category: 'Shoulders'),
    Exercise(id: 'gp4', name: 'Dumbbell Bicep Curl', description: 'Alternate curling dumbbells to shoulders with strict form.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Elbows pinned to sides'], category: 'Biceps'),
    Exercise(id: 'gp5', name: 'Overhead Tricep Extension', description: 'Extend dumbbell overhead focusing on tricep stretch.', muscleGroup: 'Triceps', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Keep elbows close'], category: 'Triceps'),
    Exercise(id: 'gp6', name: 'Lying Leg Raise', description: 'Raise legs to vertical keeping lower back flat.', muscleGroup: 'Lower Core', difficulty: 'Beginner', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Exhale on lift'], category: 'Core'),
  ];

  // Gym Tue & Fri: Pull (Back & Biceps) — 6 Exercises, 30s Rest
  static final List<Exercise> _gymPullExercisesTue = [
    Exercise(id: 'gl1', name: 'Lat Pulldowns', description: 'Pull bar to upper chest engaging latissimus dorsi.', muscleGroup: 'Back & Lats', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Slight backward tilt'], category: 'Back'),
    Exercise(id: 'gl2', name: 'Dumbbell Bent-Over Row', description: 'Pull dumbbell to hip keeping back flat.', muscleGroup: 'Upper Back', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Brace core tight'], category: 'Back'),
    Exercise(id: 'gl3', name: 'Incline Dumbbell Curl', description: 'Curl dumbbells seated on incline bench for deep stretch.', muscleGroup: 'Biceps', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Full extension'], category: 'Biceps'),
    Exercise(id: 'gl4', name: 'Hammer Curls', description: 'Neutral grip curl targeting brachialis and forearms.', muscleGroup: 'Forearms & Biceps', difficulty: 'Beginner', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['No swinging'], category: 'Biceps'),
    Exercise(id: 'gl5', name: 'Face Pulls', description: 'Pull rope attachment to forehead separating handles.', muscleGroup: 'Rear Delts', difficulty: 'Beginner', sets: 2, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['High elbows'], category: 'Shoulders'),
    Exercise(id: 'gl6', name: 'Decline Crunch', description: 'Crunch on decline bench engaging upper abdominals.', muscleGroup: 'Core', difficulty: 'Beginner', sets: 2, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Squeeze abs at top'], category: 'Core'),
  ];

  // Gym Wed & Sat: Legs (Quads, Hamstrings & Calves) — 6 Exercises, 30s Rest
  static final List<Exercise> _gymLegsExercisesWed = [
    Exercise(id: 'gk1', name: 'Barbell Back Squat', description: 'Squat below parallel driving through heels.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Knee tracking over toes'], category: 'Legs'),
    Exercise(id: 'gk2', name: 'Romanian Deadlift', description: 'Hinge hips back with slight knee bend for hamstrings.', muscleGroup: 'Hamstrings & Glutes', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Flat back posture'], category: 'Legs'),
    Exercise(id: 'gk3', name: 'Leg Press Machine', description: 'Press platform away extending knees safely.', muscleGroup: 'Quads', difficulty: 'Beginner', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Do not lock knees'], category: 'Legs'),
    Exercise(id: 'gk4', name: 'Dumbbell Walking Lunges', description: 'Step forward dropping back knee near floor.', muscleGroup: 'Quads & Glutes', difficulty: 'Intermediate', sets: 2, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Upright torso'], category: 'Legs'),
    Exercise(id: 'gk5', name: 'Standing Calf Raises', description: 'Elevate heels fully squeezing gastrocnemius.', muscleGroup: 'Calves', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Pause at peak contraction'], category: 'Calves'),
    Exercise(id: 'gk6', name: 'Hanging Knee Raises', description: 'Raise knees to chest hanging from pullup bar.', muscleGroup: 'Abs & Core', difficulty: 'Intermediate', sets: 2, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['Avoid swinging'], category: 'Core'),
  ];

  // Home Mon: Full Body Resistance (5-6 Exercises, 30 min, 30s Rest)
  static final List<Exercise> _homeMonExercises = [
    Exercise(id: 'hm1', name: 'Pushups', description: 'Lower chest to floor and push up with solid plank core.', muscleGroup: 'Chest & Triceps', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['Elbows at 45 degrees'], category: 'Chest'),
    Exercise(id: 'hm2', name: 'Bodyweight Squats', description: 'Deep squat keeping heels flat and chest upright.', muscleGroup: 'Quads & Glutes', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Knees out'], category: 'Legs'),
    Exercise(id: 'hm3', name: 'Chair / Bench Dips', description: 'Lower hips off edge of chair flexing elbows.', muscleGroup: 'Triceps', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['Back close to chair'], category: 'Triceps'),
    Exercise(id: 'hm4', name: 'Forward Lunges', description: 'Alternating forward lunges to 90 degree knees.', muscleGroup: 'Quads', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['Torso vertical'], category: 'Legs'),
    Exercise(id: 'hm5', name: 'Plank Hold', description: 'Forearm plank maintaining straight line spine.', muscleGroup: 'Core', difficulty: 'Beginner', sets: 3, reps: 30, durationSeconds: 30, videoTutorialId: '', formTips: ['Squeeze glutes'], category: 'Core'),
    Exercise(id: 'hm6', name: 'Mountain Climbers', description: 'Rapid knee drives toward chest in plank position.', muscleGroup: 'Cardio & Core', difficulty: 'Intermediate', sets: 3, reps: 20, durationSeconds: 30, videoTutorialId: '', formTips: ['Brace core'], category: 'Core'),
  ];

  // Home Tue & Thu: HIIT Fat Burn & Tone
  static final List<Exercise> _homeFatLossMon = [
    Exercise(id: 'hf1', name: 'Jumping Jacks', description: 'Explosive star jump with arm reach overhead.', muscleGroup: 'Full Body', difficulty: 'Beginner', sets: 3, reps: 25, durationSeconds: 30, videoTutorialId: '', formTips: ['Rhythmic breathing'], category: 'Cardio'),
    Exercise(id: 'hf2', name: 'Burpees', description: 'Squat, pushup, jump up with hands overhead.', muscleGroup: 'Full Body', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 30, videoTutorialId: '', formTips: ['Soft landing'], category: 'Full Body'),
    Exercise(id: 'hf3', name: 'High Knees Sprint', description: 'Sprint in place driving knees to hip height.', muscleGroup: 'Cardio & Legs', difficulty: 'Intermediate', sets: 3, reps: 30, durationSeconds: 30, videoTutorialId: '', formTips: ['Quick feet'], category: 'Cardio'),
    Exercise(id: 'hf4', name: 'Glute Bridges', description: 'Lie on back driving hips up to ceiling.', muscleGroup: 'Glutes', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Squeeze at top'], category: 'Glutes'),
    Exercise(id: 'hf5', name: 'Bicycle Crunches', description: 'Alternate elbow to opposite knee twist crunch.', muscleGroup: 'Obliques & Core', difficulty: 'Beginner', sets: 3, reps: 20, durationSeconds: 30, videoTutorialId: '', formTips: ['Controlled tempo'], category: 'Core'),
    Exercise(id: 'hf6', name: 'Superman Back Extension', description: 'Lie prone lifting arms and legs simultaneously.', muscleGroup: 'Lower Back', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['Pause 1 sec at top'], category: 'Back'),
  ];

  // ── 7-Day Plan Generator (Home vs Non-Home / Gym) ──────────────────────────
  static List<DayWorkoutPlan> generate7DayPlanCustom({
    required UserProfile? profile,
    required bool isHomeWorkout,
  }) {
    final now = DateTime.now();
    final int currentWeekday = now.weekday; // 1 = Mon, 7 = Sun
    final DateTime mondayDate = now.subtract(Duration(days: currentWeekday - 1));

    final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final List<DayWorkoutPlan> weekPlan = [];

    for (int i = 0; i < 7; i++) {
      final dayNum = i + 1; // 1 to 7
      final date = mondayDate.add(Duration(days: i));
      final dateStr = '${date.day}/${date.month}';
      final name = dayNames[i];

      if (dayNum == 7) {
        // Sunday is ALWAYS Rest Day
        weekPlan.add(
          DayWorkoutPlan(
            dayName: name,
            dateString: dateStr,
            isRestDay: true,
            focusArea: 'SUNDAY REST & RECOVERY',
            plan: null,
          ),
        );
      } else {
        // Monday - Saturday Workouts
        if (isHomeWorkout) {
          // Home Workouts (30 min, 5-6 exercises, 30s rest)
          final String title;
          final List<Exercise> exList;

          switch (dayNum) {
            case 1:
              title = 'Monday — Full Body Resistance (Home)';
              exList = _homeMonExercises;
              break;
            case 2:
              title = 'Tuesday — HIIT Fat Burn & Core (Home)';
              exList = _homeFatLossMon;
              break;
            case 3:
              title = 'Wednesday — Lower Body & Glutes (Home)';
              exList = _homeMonExercises;
              break;
            case 4:
              title = 'Thursday — Upper Body & Arms (Home)';
              exList = _homeMonExercises;
              break;
            case 5:
              title = 'Friday — Core Shred & Cardio (Home)';
              exList = _homeFatLossMon;
              break;
            case 6:
            default:
              title = 'Saturday — Full Body Conditioning (Home)';
              exList = _homeMonExercises;
              break;
          }

          final plan = WorkoutPlan(
            id: 'home_day_$dayNum',
            name: title,
            description: '30-minute home workout with 5–6 exercises and 30 sec rest interval.',
            intensity: 'Moderate',
            durationMinutes: 30,
            readinessThresholdMin: 40,
            readinessThresholdMax: 100,
            tags: ['Home', '30 Min', 'Bodyweight'],
            exercises: exList,
          );

          weekPlan.add(
            DayWorkoutPlan(
              dayName: name,
              dateString: dateStr,
              isRestDay: false,
              focusArea: title,
              plan: plan,
            ),
          );
        } else {
          // Non-Home Workouts (Gym PPL Split: Push-Pull-Legs-Push-Pull-Legs)
          final String title;
          final List<Exercise> exList;

          switch (dayNum) {
            case 1:
              title = 'Push — Chest, Shoulders & Triceps';
              exList = _gymPushExercisesMon;
              break;
            case 2:
              title = 'Pull — Back & Biceps';
              exList = _gymPullExercisesTue;
              break;
            case 3:
              title = 'Legs — Quads, Hamstrings & Calves';
              exList = _gymLegsExercisesWed;
              break;
            case 4:
              title = 'Push — Chest, Shoulders & Triceps';
              exList = _gymPushExercisesMon;
              break;
            case 5:
              title = 'Pull — Back & Biceps';
              exList = _gymPullExercisesTue;
              break;
            case 6:
            default:
              title = 'Legs — Quads, Hamstrings & Calves';
              exList = _gymLegsExercisesWed;
              break;
          }

          final plan = WorkoutPlan(
            id: 'gym_day_$dayNum',
            name: '$name — $title',
            description: 'Gym PPL Routine: 5–6 compound exercises with 30 sec rest between sets.',
            intensity: 'High',
            durationMinutes: 45,
            readinessThresholdMin: 60,
            readinessThresholdMax: 100,
            tags: ['Gym', 'PPL Split', '5-6 Workouts'],
            exercises: exList,
          );

          weekPlan.add(
            DayWorkoutPlan(
              dayName: name,
              dateString: dateStr,
              isRestDay: false,
              focusArea: title,
              plan: plan,
            ),
          );
        }
      }
    }

    return weekPlan;
  }
}
