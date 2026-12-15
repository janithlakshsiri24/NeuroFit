import '../../models/exercise.dart';
import '../../models/workout_plan.dart';
import '../workout_catalog_service.dart';

/// Muscle & Strength: Increase Strength Category (6 Flagship Programs)
final WorkoutCategoryInfo increaseStrengthCategory = WorkoutCategoryInfo(
  id: 'increase_strength',
  title: 'Increase Strength & Power',
  description: 'Heavy compound powerlifting and strength routines to build raw neurological force & PRs',
  iconName: 'bolt',
  badgeText: 'RAW POWER (6 PROGRAMS)',
  plans: [
    // ── 1. 5x5 Heavy Strength & Power Builder ───────────────────────────────
    WorkoutPlan(
      id: 'str_5x5_heavy',
      name: '5x5 Heavy Strength & Power Builder',
      description: 'The proven linear progression system. 5 sets of 5 reps on the core barbell lifts designed to recruit maximum motor units and accelerate strength PRs.',
      intensity: 'High',
      durationMinutes: 55,
      readinessThresholdMin: 70,
      readinessThresholdMax: 100,
      tags: ['5x5 System', 'Powerlifting', 'Strength', 'Compound'],
      summary: WorkoutSummary(
        mainGoal: 'Increase Maximal Strength',
        workoutType: 'Full Body 5x5 Split',
        trainingLevel: 'Beginner – Intermediate',
        programDuration: '12 Weeks',
        daysPerWeek: 3,
        timePerWorkout: '45-60 Minutes',
        equipmentRequired: 'Barbell, Weight Plates, Squat Rack, Flat Bench',
        targetGender: 'Male & Female',
        recommendedSupps: ['Creatine Monohydrate', 'Whey Protein', 'Pre-Workout', 'Beta-Alanine'],
      ),
      exercises: [
        Exercise(id: 's5_e1', name: 'Barbell Back Squat (5x5)', description: 'Full depth compound squat below parallel.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Knees out over toes', 'Brace core with Valsalva'], category: 'Legs'),
        Exercise(id: 's5_e2', name: 'Barbell Flat Bench Press (5x5)', description: 'Heavy bench press with strict lockout.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Retract scapula', 'Leg drive through heels'], category: 'Chest'),
        Exercise(id: 's5_e3', name: 'Pendlay Barbell Row (5x5)', description: 'Strict dead-stop barbell row from floor.', muscleGroup: 'Back', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Torso parallel to floor', 'No hip cheat'], category: 'Back'),
        Exercise(id: 's5_e4', name: 'Overhead Barbell Press (5x5)', description: 'Standing strict military press.', muscleGroup: 'Shoulders', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Squeeze glutes and abs'], category: 'Shoulders'),
        Exercise(id: 's5_e5', name: 'Conventional Deadlift (1x5 Heavy)', description: 'Max effort working set of deadlifts.', muscleGroup: 'Posterior Chain', difficulty: 'Advanced', sets: 1, reps: 5, durationSeconds: 180, videoTutorialId: '', formTips: ['Drag bar up shins', 'Lock out hips'], category: 'Back'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Workout A (Squat, Bench, Row)',
          focusArea: 'Lower & Upper Horizontal Power 5x5',
          exercises: [
            Exercise(id: 's5_d1e1', name: 'Barbell Back Squat', description: '5 sets of 5 reps progressive load.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Knees out over toes'], category: 'Legs'),
            Exercise(id: 's5_d1e2', name: 'Barbell Bench Press', description: '5 sets of 5 reps heavy press.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Leg drive', 'Firm arch'], category: 'Chest'),
            Exercise(id: 's5_d1e3', name: 'Pendlay Barbell Row', description: 'From the floor each rep.', muscleGroup: 'Back', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Torso flat'], category: 'Back'),
            Exercise(id: 's5_d1e4', name: 'Dips (Weighted/Bodyweight)', description: 'Tricep and chest assistance.', muscleGroup: 'Triceps', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Elbows at 90°'], category: 'Triceps'),
            Exercise(id: 's5_d1e5', name: 'Hanging Leg Raises', description: 'Core stabilization.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['No swinging'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Workout B (Squat, Press, Deadlift)',
          focusArea: 'Vertical Push & Maximal Posterior Pull',
          exercises: [
            Exercise(id: 's5_d2e1', name: 'Barbell Back Squat', description: '5 sets of 5 continuing wave.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Full depth'], category: 'Legs'),
            Exercise(id: 's5_d2e2', name: 'Standing Overhead Military Press', description: '5 sets of 5 strict pressing.', muscleGroup: 'Shoulders', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Head through at top'], category: 'Shoulders'),
            Exercise(id: 's5_d2e3', name: 'Conventional Deadlift', description: 'Heavy top set of 5 reps.', muscleGroup: 'Posterior Chain', difficulty: 'Advanced', sets: 1, reps: 5, durationSeconds: 180, videoTutorialId: '', formTips: ['Set lats tight'], category: 'Back'),
            Exercise(id: 's5_d2e4', name: 'Chin-Ups (Underhand)', description: 'Bicep and lat power assistance.', muscleGroup: 'Lats & Biceps', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Full hang at bottom'], category: 'Back'),
            Exercise(id: 's5_d2e5', name: 'Ab Rollouts', description: 'Anti-extension core strength.', muscleGroup: 'Core', difficulty: 'Advanced', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Do not collapse lower back'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Workout C (Squat, Incline Bench, Weighted Pulls)',
          focusArea: 'Speed Squats, Incline Press & Heavy Pulling',
          exercises: [
            Exercise(id: 's5_d3e1', name: 'Barbell Back Squat', description: '5 sets of 5 end-of-week load.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Maintain chest angle'], category: 'Legs'),
            Exercise(id: 's5_d3e2', name: 'Incline Barbell Bench Press', description: 'Upper chest angle strength.', muscleGroup: 'Upper Chest', difficulty: 'Intermediate', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Lower to clavicles'], category: 'Chest'),
            Exercise(id: 's5_d3e3', name: 'Weighted Pull-Ups', description: 'Overhand pull-up with added plate.', muscleGroup: 'Lats', difficulty: 'Advanced', sets: 5, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Chin clearing bar'], category: 'Back'),
            Exercise(id: 's5_d3e4', name: 'Barbell Bicep Curl', description: 'Strict curling accessory.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 8, durationSeconds: 45, videoTutorialId: '', formTips: ['No hip swing'], category: 'Biceps'),
            Exercise(id: 's5_d3e5', name: 'Heavy Farmer\'s Carry', description: 'Grip and core loaded carry.', muscleGroup: 'Grip & Core', difficulty: 'Intermediate', sets: 3, reps: 40, durationSeconds: 60, videoTutorialId: '', formTips: ['Brace ribs down'], category: 'Full Body'),
          ],
        ),
      ],
    ),

    // ── 2. Powerbuilding 4-Day Split: Strength Meets Hypertrophy ────────────
    WorkoutPlan(
      id: 'str_powerbuilding_4day',
      name: 'Powerbuilding 4-Day Split: Strength Meets Hypertrophy',
      description: 'The best of both worlds. Lift heavy like a powerlifter on primary compound movements, followed by high-volume bodybuilding accessories to pack on dense muscle mass.',
      intensity: 'High',
      durationMinutes: 60,
      readinessThresholdMin: 65,
      readinessThresholdMax: 100,
      tags: ['Powerbuilding', '4-Day Split', 'Heavy & Size', 'Advanced'],
      summary: WorkoutSummary(
        mainGoal: 'Build Powerlifting Strength & Bodybuilder Size',
        workoutType: '4-Day Upper / Lower Powerbuilding Split',
        trainingLevel: 'Intermediate – Advanced',
        programDuration: '10 Weeks',
        daysPerWeek: 4,
        timePerWorkout: '60 Minutes',
        equipmentRequired: 'Full Gym (Barbell, Dumbbells, Squat Rack, Cables)',
        targetGender: 'Male & Female',
        recommendedSupps: ['Whey Protein', 'Creatine Monohydrate', 'Pre-Workout', 'Fish Oil'],
      ),
      exercises: [
        Exercise(id: 'pb_e1', name: 'Heavy Barbell Bench Press', description: 'Work up to heavy 3x3-5 strength sets.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 4, reps: 4, durationSeconds: 150, videoTutorialId: '', formTips: ['Tuck elbows', 'Solid arch'], category: 'Chest'),
        Exercise(id: 'pb_e2', name: 'Incline Dumbbell Press (Hypertrophy)', description: 'Higher rep accessory for pec volume.', muscleGroup: 'Upper Chest', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Deep chest stretch'], category: 'Chest'),
        Exercise(id: 'pb_e3', name: 'Barbell Seal Row / Bent-Over Row', description: 'Strict row pulling to lower ribcage.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 4, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Hold top 1 sec'], category: 'Back'),
        Exercise(id: 'pb_e4', name: 'Dips with Added Weight', description: 'Parallel dips with weight belt.', muscleGroup: 'Triceps & Chest', difficulty: 'Advanced', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Control the descent'], category: 'Chest'),
        Exercise(id: 'pb_e5', name: 'Barbell Skull Crushers', description: 'EZ-bar tricep extension behind head.', muscleGroup: 'Triceps', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Elbows pointed up'], category: 'Triceps'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Heavy Bench & Upper Hypertrophy',
          focusArea: 'Max Bench Strength + Chest/Back Volume',
          exercises: [
            Exercise(id: 'pb_d1e1', name: 'Heavy Barbell Bench Press', description: 'Work up to heavy 3x3-5 strength sets.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 4, reps: 4, durationSeconds: 150, videoTutorialId: '', formTips: ['Tuck elbows', 'Solid arch'], category: 'Chest'),
            Exercise(id: 'pb_d1e2', name: 'Incline Dumbbell Press', description: 'Higher rep accessory for pec volume.', muscleGroup: 'Upper Chest', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Deep chest stretch'], category: 'Chest'),
            Exercise(id: 'pb_d1e3', name: 'Barbell Bent-Over Row', description: 'Strict row pulling to lower ribcage.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 4, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Hold top 1 sec'], category: 'Back'),
            Exercise(id: 'pb_d1e4', name: 'Dips with Added Weight', description: 'Parallel dips with weight belt.', muscleGroup: 'Triceps & Chest', difficulty: 'Advanced', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Control the descent'], category: 'Chest'),
            Exercise(id: 'pb_d1e5', name: 'Barbell Skull Crushers', description: 'EZ-bar tricep extension.', muscleGroup: 'Triceps', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Elbows tucked'], category: 'Triceps'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Heavy Squat & Quad/Glute Hypertrophy',
          focusArea: 'Max Squat Strength + Quad Volume',
          exercises: [
            Exercise(id: 'pb_d2e1', name: 'Barbell Back Squat (Heavy)', description: '4 sets of 4 heavy power reps.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 4, reps: 4, durationSeconds: 180, videoTutorialId: '', formTips: ['Drive through mid-foot'], category: 'Legs'),
            Exercise(id: 'pb_d2e2', name: 'Romanian Deadlift', description: 'Hamstring hypertrophy hinge.', muscleGroup: 'Hamstrings', difficulty: 'Intermediate', sets: 4, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Flat spine'], category: 'Legs'),
            Exercise(id: 'pb_d2e3', name: 'Leg Press', description: 'Quad volume burner.', muscleGroup: 'Quads', difficulty: 'Intermediate', sets: 3, reps: 12, durationSeconds: 60, videoTutorialId: '', formTips: ['Do not lock knees'], category: 'Legs'),
            Exercise(id: 'pb_d2e4', name: 'Leg Extensions', description: 'Quadriceps pump.', muscleGroup: 'Quads', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['Hold peak contraction'], category: 'Legs'),
            Exercise(id: 'pb_d2e5', name: 'Standing Calf Raises', description: 'Heavy calf loading.', muscleGroup: 'Calves', difficulty: 'Beginner', sets: 4, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Full stretch at bottom'], category: 'Calves'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Overhead Press & Shoulder/Back Armor',
          focusArea: 'Standing Press Strength + Lat Width',
          exercises: [
            Exercise(id: 'pb_d3e1', name: 'Standing Overhead Military Press', description: 'Strict 4x4 heavy overhead press.', muscleGroup: 'Shoulders', difficulty: 'Advanced', sets: 4, reps: 4, durationSeconds: 150, videoTutorialId: '', formTips: ['Tight glutes and quads'], category: 'Shoulders'),
            Exercise(id: 'pb_d3e2', name: 'Weighted Pull-Ups', description: 'Overhand pull-ups with weight plate.', muscleGroup: 'Lats', difficulty: 'Advanced', sets: 4, reps: 6, durationSeconds: 90, videoTutorialId: '', formTips: ['Full chin over bar'], category: 'Back'),
            Exercise(id: 'pb_d3e3', name: 'Dumbbell Lateral Raises', description: 'High rep side deltoids.', muscleGroup: 'Side Delts', difficulty: 'Beginner', sets: 4, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['Lead with elbows'], category: 'Shoulders'),
            Exercise(id: 'pb_d3e4', name: 'Face Pulls', description: 'Rear delt and rotator cuff volume.', muscleGroup: 'Rear Delts', difficulty: 'Beginner', sets: 4, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['High elbows'], category: 'Shoulders'),
            Exercise(id: 'pb_d3e5', name: 'Barbell Bicep Curls', description: 'Strict curling for arm mass.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['No swinging'], category: 'Biceps'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 4 — Heavy Deadlift & Posterior Chain',
          focusArea: 'Max Deadlift Strength + Hamstrings/Glutes',
          exercises: [
            Exercise(id: 'pb_d4e1', name: 'Barbell Conventional Deadlift', description: 'Heavy working triples and singles.', muscleGroup: 'Back & Posterior', difficulty: 'Advanced', sets: 4, reps: 3, durationSeconds: 180, videoTutorialId: '', formTips: ['Pack lats, pull slack out of bar'], category: 'Back'),
            Exercise(id: 'pb_d4e2', name: 'Barbell Hip Thrusts', description: 'Heavy glute lockouts.', muscleGroup: 'Glutes', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 90, videoTutorialId: '', formTips: ['Hold top 1 second'], category: 'Glutes'),
            Exercise(id: 'pb_d4e3', name: 'Lying Leg Curls', description: 'Knee flexion hamstring volume.', muscleGroup: 'Hamstrings', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Control the eccentric'], category: 'Legs'),
            Exercise(id: 'pb_d4e4', name: 'Barbell Shrugs', description: 'Heavy upper trap overload.', muscleGroup: 'Traps', difficulty: 'Intermediate', sets: 4, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Pause at top of shrug'], category: 'Shoulders'),
            Exercise(id: 'pb_d4e5', name: 'Hanging Leg Raises', description: 'Abs and grip strength.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['No swing'], category: 'Core'),
          ],
        ),
      ],
    ),

    // ── 3. Greyskull LP Linear Strength Program ──────────────────────────────
    WorkoutPlan(
      id: 'str_greyskull_lp',
      name: 'Greyskull LP Linear Strength Program',
      description: 'Phrak\'s famous variant of Greyskull Linear Progression. Employs 2 sets of 5 reps followed by an AMRAP (As Many Reps As Possible) set to break through sticking points.',
      intensity: 'Moderate',
      durationMinutes: 45,
      readinessThresholdMin: 55,
      readinessThresholdMax: 100,
      tags: ['Greyskull LP', 'AMRAP Sets', '3-Day Split', 'Strength'],
      summary: WorkoutSummary(
        mainGoal: 'Rapid Linear Compound Strength PRs',
        workoutType: 'Full Body A/B Linear Progression',
        trainingLevel: 'Beginner – Intermediate',
        programDuration: '8 Weeks',
        daysPerWeek: 3,
        timePerWorkout: '40-50 Minutes',
        equipmentRequired: 'Barbell, Power Rack, Plates',
        targetGender: 'Male & Female',
        recommendedSupps: ['Whey Protein', 'Creatine Monohydrate', 'Multivitamin'],
      ),
      exercises: [
        Exercise(id: 'gslp_e1', name: 'Barbell Overhead Press (2x5 + AMRAP)', description: '2 sets of 5 reps, 3rd set max effort reps.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Push 3rd set to technical failure'], category: 'Shoulders'),
        Exercise(id: 'gslp_e2', name: 'Barbell Back Squat (2x5 + AMRAP)', description: 'Squats with final AMRAP set.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Deep parallel depth'], category: 'Legs'),
        Exercise(id: 'gslp_e3', name: 'Barbell Bicep Curl', description: 'Assistance curling for arm development.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Strict form'], category: 'Biceps'),
        Exercise(id: 'gslp_e4', name: 'Barbell Pendlay Row', description: 'Strict dead-stop row.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 90, videoTutorialId: '', formTips: ['Explode to chest'], category: 'Back'),
        Exercise(id: 'gslp_e5', name: 'Plank Hold', description: 'Core stabilization.', muscleGroup: 'Core', difficulty: 'Beginner', sets: 3, reps: 45, durationSeconds: 45, videoTutorialId: '', formTips: ['Tight abs and glutes'], category: 'Core'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Overhead Press, Squat & Curls',
          focusArea: 'Vertical Push, Squats & Arm Accessories',
          exercises: [
            Exercise(id: 'gslp_d1e1', name: 'Barbell Overhead Press', description: '2x5 + 1xAMRAP set.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Lock out overhead'], category: 'Shoulders'),
            Exercise(id: 'gslp_d1e2', name: 'Barbell Back Squat', description: '2x5 + 1xAMRAP set.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Knees out'], category: 'Legs'),
            Exercise(id: 'gslp_d1e3', name: 'Barbell Bicep Curl', description: '3 sets of 10 reps.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['No swinging'], category: 'Biceps'),
            Exercise(id: 'gslp_d1e4', name: 'Plank Hold', description: 'Core endurance.', muscleGroup: 'Core', difficulty: 'Beginner', sets: 3, reps: 45, durationSeconds: 45, videoTutorialId: '', formTips: ['Straight spine'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Bench Press, Deadlift & Chins',
          focusArea: 'Horizontal Press & Maximal Deadlift Pull',
          exercises: [
            Exercise(id: 'gslp_d2e1', name: 'Barbell Bench Press', description: '2x5 + 1xAMRAP set.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Touch chest, explode up'], category: 'Chest'),
            Exercise(id: 'gslp_d2e2', name: 'Barbell Deadlift', description: '1x5+ heavy AMRAP set.', muscleGroup: 'Back', difficulty: 'Advanced', sets: 1, reps: 5, durationSeconds: 180, videoTutorialId: '', formTips: ['Pull slack out of bar'], category: 'Back'),
            Exercise(id: 'gslp_d2e3', name: 'Bodyweight Chin-Ups', description: 'Underhand chins to collarbone.', muscleGroup: 'Back & Biceps', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Full hang at bottom'], category: 'Back'),
            Exercise(id: 'gslp_d2e4', name: 'Tricep Rope Pushdowns', description: 'Cable tricep work.', muscleGroup: 'Triceps', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Pencil elbows to torso'], category: 'Triceps'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Overhead Press, Squat & Rows',
          focusArea: 'End-of-Week Squat & Rowing Progression',
          exercises: [
            Exercise(id: 'gslp_d3e1', name: 'Barbell Overhead Press', description: '2x5 + 1xAMRAP set.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Brace core throughout'], category: 'Shoulders'),
            Exercise(id: 'gslp_d3e2', name: 'Barbell Back Squat', description: '2x5 + 1xAMRAP heavy set.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Drive through midfoot'], category: 'Legs'),
            Exercise(id: 'gslp_d3e3', name: 'Pendlay Barbell Row', description: '2x5 + 1xAMRAP from floor.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 3, reps: 5, durationSeconds: 90, videoTutorialId: '', formTips: ['Torso parallel to ground'], category: 'Back'),
            Exercise(id: 'gslp_d3e4', name: 'Dumbbell Hammer Curls', description: 'Accessory forearm and arm curls.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Elbows stationary'], category: 'Biceps'),
          ],
        ),
      ],
    ),

    // ── 4. 4-Day Westside Inspired Conjugate System ──────────────────────────
    WorkoutPlan(
      id: 'str_westside_conjugate',
      name: '4-Day Westside Inspired Conjugate System',
      description: 'Built on Louie Simmons\' legendary Westside Barbell principles: Max Effort (ME) days to develop absolute strength, paired with Dynamic Effort (DE) speed days for explosive rate of force development.',
      intensity: 'High',
      durationMinutes: 65,
      readinessThresholdMin: 75,
      readinessThresholdMax: 100,
      tags: ['Conjugate Method', 'Westside', 'Max & Dynamic Effort', 'Elite'],
      summary: WorkoutSummary(
        mainGoal: 'Maximal Strength & Explosive Rate of Force',
        workoutType: 'Conjugate (ME Upper, ME Lower, DE Upper, DE Lower)',
        trainingLevel: 'Advanced',
        programDuration: '12 Weeks',
        daysPerWeek: 4,
        timePerWorkout: '60-70 Minutes',
        equipmentRequired: 'Barbell, Bands/Chains, Squat Box, Specialty Bars',
        targetGender: 'Male & Female',
        recommendedSupps: ['Whey Protein', 'Creatine', 'Electrolytes', 'Omega-3'],
      ),
      exercises: [
        Exercise(id: 'ws_e1', name: 'Board Press / Close Grip Bench (Max Effort)', description: 'Work up to a heavy 1-3 rep max.', muscleGroup: 'Chest & Triceps', difficulty: 'Advanced', sets: 5, reps: 3, durationSeconds: 180, videoTutorialId: '', formTips: ['Maximum pressing tightness'], category: 'Chest'),
        Exercise(id: 'ws_e2', name: 'Dumbbell Flat Press (High Volume)', description: 'Accessory chest density.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 4, reps: 12, durationSeconds: 60, videoTutorialId: '', formTips: ['Full chest stretch'], category: 'Chest'),
        Exercise(id: 'ws_e3', name: 'Chest-Supported T-Bar Row', description: 'Upper back stability for bench pressing.', muscleGroup: 'Upper Back', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Pinch scapulae'], category: 'Back'),
        Exercise(id: 'ws_e4', name: 'JM Press / Tricep Extension', description: 'Tricep strength builder for bench lockout.', muscleGroup: 'Triceps', difficulty: 'Advanced', sets: 4, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Lower bar to upper chest/throat'], category: 'Triceps'),
        Exercise(id: 'ws_e5', name: 'Face Pulls with Band', description: 'Rear deltoid and rotator cuff integrity.', muscleGroup: 'Rear Delts', difficulty: 'Beginner', sets: 4, reps: 20, durationSeconds: 30, videoTutorialId: '', formTips: ['High elbows, pull to forehead'], category: 'Shoulders'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Max Effort Upper (ME Upper)',
          focusArea: 'Work to 1-3 Rep Max on Bench Variation + Triceps',
          exercises: [
            Exercise(id: 'ws_d1e1', name: 'Close Grip Bench Press', description: 'Work up to heavy 3-rep max.', muscleGroup: 'Chest & Triceps', difficulty: 'Advanced', sets: 5, reps: 3, durationSeconds: 180, videoTutorialId: '', formTips: ['Tuck elbows to ribs'], category: 'Chest'),
            Exercise(id: 'ws_d1e2', name: 'Dumbbell Flat Press', description: 'Accessory chest volume.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 4, reps: 12, durationSeconds: 60, videoTutorialId: '', formTips: ['Full stretch at bottom'], category: 'Chest'),
            Exercise(id: 'ws_d1e3', name: 'Chest-Supported Row', description: 'Upper back stability.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Pinch scapulae'], category: 'Back'),
            Exercise(id: 'ws_d1e4', name: 'Barbell JM Press', description: 'Heavy tricep lockout strength.', muscleGroup: 'Triceps', difficulty: 'Advanced', sets: 4, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Control descent'], category: 'Triceps'),
            Exercise(id: 'ws_d1e5', name: 'Band Face Pulls', description: 'Shoulder stability.', muscleGroup: 'Rear Delts', difficulty: 'Beginner', sets: 4, reps: 20, durationSeconds: 30, videoTutorialId: '', formTips: ['High elbows'], category: 'Shoulders'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Max Effort Lower (ME Lower)',
          focusArea: 'Work to 1-3 Rep Max on Squat/Deadlift Variation',
          exercises: [
            Exercise(id: 'ws_d2e1', name: 'Deficit Deadlift / Box Squat', description: 'Work up to heavy 3-rep max.', muscleGroup: 'Posterior Chain', difficulty: 'Advanced', sets: 5, reps: 3, durationSeconds: 180, videoTutorialId: '', formTips: ['Maintain neutral spine'], category: 'Back'),
            Exercise(id: 'ws_d2e2', name: 'Good Mornings (Barbell)', description: 'Posterior chain builder for hip hinge.', muscleGroup: 'Hamstrings & Lower Back', difficulty: 'Advanced', sets: 4, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Hips back, slight knee bend'], category: 'Legs'),
            Exercise(id: 'ws_d2e3', name: 'Glute Ham Raise / Nordic Curls', description: 'Hamstring eccentric overload.', muscleGroup: 'Hamstrings', difficulty: 'Advanced', sets: 4, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Do not bend at hips'], category: 'Legs'),
            Exercise(id: 'ws_d2e4', name: 'Reverse Hyper / Back Extensions', description: 'Decompress lumbar spine.', muscleGroup: 'Lower Back & Glutes', difficulty: 'Intermediate', sets: 3, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['Controlled cadence'], category: 'Legs'),
            Exercise(id: 'ws_d2e5', name: 'Standing Cable Abs', description: 'Heavy abdominal bracing.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 4, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['Crunch down with abs'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Dynamic Effort Upper (DE Upper)',
          focusArea: 'Speed Bench Press (9x3 @ 50% 1RM) + Lats',
          exercises: [
            Exercise(id: 'ws_d3e1', name: 'Speed Bench Press (9x3)', description: '9 sets of 3 explosive reps with 50% 1RM.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 9, reps: 3, durationSeconds: 45, videoTutorialId: '', formTips: ['Maximum bar speed on press'], category: 'Chest'),
            Exercise(id: 'ws_d3e2', name: 'Overhead Barbell Military Press', description: 'Vertical shoulder power.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 4, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Strict lock overhead'], category: 'Shoulders'),
            Exercise(id: 'ws_d3e3', name: 'Lat Pulldowns (Neutral Grip)', description: 'Lat accessory for bench shelf.', muscleGroup: 'Lats', difficulty: 'Beginner', sets: 4, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Squeeze lats at bottom'], category: 'Back'),
            Exercise(id: 'ws_d3e4', name: 'Dumbbell Rolling Tricep Extensions', description: 'Heavy dumbbell tricep work.', muscleGroup: 'Triceps', difficulty: 'Intermediate', sets: 4, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Roll dumbbells onto chest'], category: 'Triceps'),
            Exercise(id: 'ws_d3e5', name: 'Dumbbell Hammer Curls', description: 'Forearm and bicep stability.', muscleGroup: 'Biceps', difficulty: 'Beginner', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Strict form'], category: 'Biceps'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 4 — Dynamic Effort Lower (DE Lower)',
          focusArea: 'Speed Box Squats (10x2 @ 50%) + Speed Deadlifts',
          exercises: [
            Exercise(id: 'ws_d4e1', name: 'Speed Box Squat (10x2)', description: '10 sets of 2 explosive reps off box.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 10, reps: 2, durationSeconds: 45, videoTutorialId: '', formTips: ['Sit back, explode up'], category: 'Legs'),
            Exercise(id: 'ws_d4e2', name: 'Speed Deadlifts (8x1)', description: '8 singles focused on explosive bar speed.', muscleGroup: 'Back & Posterior', difficulty: 'Advanced', sets: 8, reps: 1, durationSeconds: 45, videoTutorialId: '', formTips: ['Violent hip extension'], category: 'Back'),
            Exercise(id: 'ws_d4e3', name: 'Barbell Romanian Deadlift', description: 'Hamstring volume.', muscleGroup: 'Hamstrings', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Deep hamstring stretch'], category: 'Legs'),
            Exercise(id: 'ws_d4e4', name: 'Seated Calf Raises', description: 'Calf loading.', muscleGroup: 'Calves', difficulty: 'Beginner', sets: 4, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Pause at top and bottom'], category: 'Calves'),
            Exercise(id: 'ws_d4e5', name: 'Hanging Leg Raises', description: 'Abdominal bracing.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['No swinging momentum'], category: 'Core'),
          ],
        ),
      ],
    ),

    // ── 5. Russian 6-Week Squat & Strength Peaking Cycle ─────────────────────
    WorkoutPlan(
      id: 'str_russian_squat',
      name: 'Russian 6-Week Squat & Strength Peaking Cycle',
      description: 'The famous Russian Squat Routine. A rigorous 6-week periodized cycle that systematically increases intensity from 6x2 up to a guaranteed new 1-Rep Max personal record.',
      intensity: 'High',
      durationMinutes: 50,
      readinessThresholdMin: 75,
      readinessThresholdMax: 100,
      tags: ['Russian Peaking', 'Squat Focus', 'Strength PR', 'Advanced'],
      summary: WorkoutSummary(
        mainGoal: 'Peak Squat & Compound 1-Rep Max',
        workoutType: '3-Day Wave Periodization',
        trainingLevel: 'Advanced',
        programDuration: '6 Weeks',
        daysPerWeek: 3,
        timePerWorkout: '50-60 Minutes',
        equipmentRequired: 'Barbell, Squat Rack, Weight Plates',
        targetGender: 'Male & Female',
        recommendedSupps: ['Creatine Monohydrate', 'Whey Isolate', 'Glucosamine', 'Electrolytes'],
      ),
      exercises: [
        Exercise(id: 'rs_e1', name: 'Barbell Back Squat (Peaking Wave)', description: 'Periodized squat sets according to weekly wave.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 6, reps: 3, durationSeconds: 150, videoTutorialId: '', formTips: ['Drive through heels', 'Chest upright'], category: 'Legs'),
        Exercise(id: 'rs_e2', name: 'Barbell Flat Bench Press', description: 'Accessory bench press volume.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 4, reps: 6, durationSeconds: 90, videoTutorialId: '', formTips: ['Solid shoulder blade pinch'], category: 'Chest'),
        Exercise(id: 'rs_e3', name: 'Romanian Deadlift', description: 'Hamstring support work.', muscleGroup: 'Hamstrings', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Push hips back'], category: 'Legs'),
        Exercise(id: 'rs_e4', name: 'Overhead Barbell Military Press', description: 'Shoulder stability press.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Brace core tight'], category: 'Shoulders'),
        Exercise(id: 'rs_e5', name: 'Ab Wheel Rollouts', description: 'Core bracing for squat stability.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Squeeze abs, flat back'], category: 'Core'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Heavy Wave Squats & Bench',
          focusArea: 'Periodized Squat Cycle + Chest Press',
          exercises: [
            Exercise(id: 'rs_d1e1', name: 'Barbell Back Squat', description: '6 sets of 3 heavy reps.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 6, reps: 3, durationSeconds: 150, videoTutorialId: '', formTips: ['Chest upright'], category: 'Legs'),
            Exercise(id: 'rs_d1e2', name: 'Barbell Bench Press', description: '4 sets of 6 reps.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 4, reps: 6, durationSeconds: 90, videoTutorialId: '', formTips: ['Leg drive'], category: 'Chest'),
            Exercise(id: 'rs_d1e3', name: 'Romanian Deadlift', description: '3 sets of 8 reps.', muscleGroup: 'Hamstrings', difficulty: 'Intermediate', sets: 3, reps: 8, durationSeconds: 90, videoTutorialId: '', formTips: ['Push hips back'], category: 'Legs'),
            Exercise(id: 'rs_d1e4', name: 'Ab Wheel Rollouts', description: 'Core stability.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Do not sag spine'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Recovery Wave Squats & Overhead Press',
          focusArea: 'Technique Squats (6x2 @ 80%) + Overhead Press',
          exercises: [
            Exercise(id: 'rs_d2e1', name: 'Barbell Back Squat (Speed/Recovery)', description: '6 sets of 2 crisp, fast reps.', muscleGroup: 'Quads & Glutes', difficulty: 'Intermediate', sets: 6, reps: 2, durationSeconds: 90, videoTutorialId: '', formTips: ['Speed and precision'], category: 'Legs'),
            Exercise(id: 'rs_d2e2', name: 'Overhead Barbell Military Press', description: '4 sets of 6 reps.', muscleGroup: 'Shoulders', difficulty: 'Intermediate', sets: 4, reps: 6, durationSeconds: 90, videoTutorialId: '', formTips: ['Strict lockout'], category: 'Shoulders'),
            Exercise(id: 'rs_d2e3', name: 'Barbell Bent-Over Row', description: '4 sets of 8 reps.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 4, reps: 8, durationSeconds: 60, videoTutorialId: '', formTips: ['Pull to ribs'], category: 'Back'),
            Exercise(id: 'rs_d2e4', name: 'Hanging Leg Raises', description: 'Abdominal hypertrophy.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 12, durationSeconds: 30, videoTutorialId: '', formTips: ['No swing'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Heavy Wave Squats & Pulls',
          focusArea: 'Peak Intensity Squats + Posterior Chain',
          exercises: [
            Exercise(id: 'rs_d3e1', name: 'Barbell Back Squat (Peak Wave)', description: 'Heavy peaking working sets.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 6, reps: 3, durationSeconds: 150, videoTutorialId: '', formTips: ['Violent drive out of hole'], category: 'Legs'),
            Exercise(id: 'rs_d3e2', name: 'Conventional Deadlift', description: '3 sets of 5 reps.', muscleGroup: 'Back', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Pack lats tight'], category: 'Back'),
            Exercise(id: 'rs_d3e3', name: 'Dips (Weighted/Bodyweight)', description: 'Upper body assistance.', muscleGroup: 'Triceps & Chest', difficulty: 'Intermediate', sets: 3, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Controlled descent'], category: 'Chest'),
            Exercise(id: 'rs_d3e4', name: 'Standing Calf Raises', description: 'Calf overload.', muscleGroup: 'Calves', difficulty: 'Beginner', sets: 4, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['2 sec pause at top'], category: 'Calves'),
          ],
        ),
      ],
    ),

    // ── 6. 5/3/1 Wave Periodization Program ──────────────────────────────────
    WorkoutPlan(
      id: 'str_531_wendler',
      name: '5/3/1 Wave Periodization Program',
      description: 'Jim Wendler\'s world-famous 5/3/1 philosophy. Calculates weekly percentage waves based on 90% of true 1RM for slow, steady, injury-free strength PRs for life.',
      intensity: 'Moderate',
      durationMinutes: 50,
      readinessThresholdMin: 60,
      readinessThresholdMax: 100,
      tags: ['5/3/1 System', 'Monthly Waves', 'Long-Term Strength', 'All Levels'],
      summary: WorkoutSummary(
        mainGoal: 'Long-Term Sustainable Strength PRs',
        workoutType: '4-Day Wave Periodization Split',
        trainingLevel: 'Intermediate – Advanced',
        programDuration: '12 Weeks',
        daysPerWeek: 4,
        timePerWorkout: '45-55 Minutes',
        equipmentRequired: 'Barbell, Power Rack, Weight Plates, Bench',
        targetGender: 'Male & Female',
        recommendedSupps: ['Whey Protein', 'Creatine', 'Fish Oil', 'Zinc & Magnesium'],
      ),
      exercises: [
        Exercise(id: 'w531_e1', name: 'Military Overhead Press (5/3/1)', description: 'Core 5/3/1 wave sets ending with AMRAP + set.', muscleGroup: 'Shoulders', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Strict form, max reps on final set'], category: 'Shoulders'),
        Exercise(id: 'w531_e2', name: 'Barbell Back Squat (5/3/1)', description: 'Core 5/3/1 wave squats.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Full depth, drive through heels'], category: 'Legs'),
        Exercise(id: 'w531_e3', name: 'Barbell Bench Press (5/3/1)', description: 'Core 5/3/1 bench wave.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Solid arch, controlled bar path'], category: 'Chest'),
        Exercise(id: 'w531_e4', name: 'Conventional Deadlift (5/3/1)', description: 'Core 5/3/1 deadlift wave.', muscleGroup: 'Back & Posterior', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 180, videoTutorialId: '', formTips: ['Lock hips forward at top'], category: 'Back'),
        Exercise(id: 'w531_e5', name: 'Dumbbell Rows (Boring But Big 5x10)', description: '5 sets of 10 hypertrophy assistance.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Pull to hip'], category: 'Back'),
      ],
      programDays: [
        ProgramDay(
          dayTitle: 'Day 1 — Military Press 5/3/1 & Shoulders',
          focusArea: 'Overhead Press Wave + Dips & Chin-Ups',
          exercises: [
            Exercise(id: 'w531_d1e1', name: 'Military Overhead Press', description: '5/3/1 weekly wave with AMRAP.', muscleGroup: 'Shoulders', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Max reps on last set'], category: 'Shoulders'),
            Exercise(id: 'w531_d1e2', name: 'Parallel Bar Dips', description: '5 sets of 10 assistance reps.', muscleGroup: 'Triceps & Chest', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Lower to 90 degrees'], category: 'Chest'),
            Exercise(id: 'w531_d1e3', name: 'Bodyweight Chin-Ups', description: '5 sets of 10 assistance reps.', muscleGroup: 'Back & Biceps', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Full hang at bottom'], category: 'Back'),
            Exercise(id: 'w531_d1e4', name: 'Hanging Knee Raises', description: 'Core conditioning.', muscleGroup: 'Core', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Controlled tempo'], category: 'Core'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 2 — Deadlift 5/3/1 & Posterior Chain',
          focusArea: 'Deadlift Wave + Good Mornings & Abs',
          exercises: [
            Exercise(id: 'w531_d2e1', name: 'Conventional Deadlift', description: '5/3/1 weekly wave with AMRAP.', muscleGroup: 'Back & Posterior', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 180, videoTutorialId: '', formTips: ['Lock out glutes'], category: 'Back'),
            Exercise(id: 'w531_d2e2', name: 'Barbell Good Mornings', description: '5 sets of 10 assistance reps.', muscleGroup: 'Hamstrings', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Hips back, flat spine'], category: 'Legs'),
            Exercise(id: 'w531_d2e3', name: 'Hanging Leg Raises', description: '5 sets of 12 core reps.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 5, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['No swinging'], category: 'Core'),
            Exercise(id: 'w531_d2e4', name: 'Standing Calf Raises', description: 'Calf assistance.', muscleGroup: 'Calves', difficulty: 'Beginner', sets: 4, reps: 15, durationSeconds: 45, videoTutorialId: '', formTips: ['Deep stretch'], category: 'Calves'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 3 — Bench Press 5/3/1 & Chest',
          focusArea: 'Bench Press Wave + Dumbbell Press & Rows',
          exercises: [
            Exercise(id: 'w531_d3e1', name: 'Barbell Bench Press', description: '5/3/1 weekly wave with AMRAP.', muscleGroup: 'Chest', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 120, videoTutorialId: '', formTips: ['Tuck elbows slightly'], category: 'Chest'),
            Exercise(id: 'w531_d3e2', name: 'Flat Dumbbell Bench Press', description: '5 sets of 10 assistance reps.', muscleGroup: 'Chest', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Deep stretch at bottom'], category: 'Chest'),
            Exercise(id: 'w531_d3e3', name: 'Dumbbell Row', description: '5 sets of 10 assistance reps.', muscleGroup: 'Back', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Pull to hip'], category: 'Back'),
            Exercise(id: 'w531_d3e4', name: 'Cable Tricep Pushdowns', description: 'Tricep pump.', muscleGroup: 'Triceps', difficulty: 'Beginner', sets: 3, reps: 15, durationSeconds: 30, videoTutorialId: '', formTips: ['Lockout at bottom'], category: 'Triceps'),
          ],
        ),
        ProgramDay(
          dayTitle: 'Day 4 — Squat 5/3/1 & Lower Body',
          focusArea: 'Squat Wave + Leg Press & Hamstring Curls',
          exercises: [
            Exercise(id: 'w531_d4e1', name: 'Barbell Back Squat', description: '5/3/1 weekly wave with AMRAP.', muscleGroup: 'Quads & Glutes', difficulty: 'Advanced', sets: 3, reps: 5, durationSeconds: 150, videoTutorialId: '', formTips: ['Full parallel depth'], category: 'Legs'),
            Exercise(id: 'w531_d4e2', name: 'Leg Press Machine', description: '5 sets of 10 assistance reps.', muscleGroup: 'Quads', difficulty: 'Intermediate', sets: 5, reps: 10, durationSeconds: 60, videoTutorialId: '', formTips: ['Do not lock knees'], category: 'Legs'),
            Exercise(id: 'w531_d4e3', name: 'Lying Leg Curls', description: '5 sets of 10 assistance reps.', muscleGroup: 'Hamstrings', difficulty: 'Beginner', sets: 5, reps: 10, durationSeconds: 45, videoTutorialId: '', formTips: ['Squeeze hamstrings'], category: 'Legs'),
            Exercise(id: 'w531_d4e4', name: 'Ab Rollouts', description: 'Core stabilization.', muscleGroup: 'Core', difficulty: 'Intermediate', sets: 3, reps: 12, durationSeconds: 45, videoTutorialId: '', formTips: ['Tight abdominal brace'], category: 'Core'),
          ],
        ),
      ],
    ),
  ],
);
