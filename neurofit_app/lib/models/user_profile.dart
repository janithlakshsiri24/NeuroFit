class UserProfile {
  final String id;
  final String email;
  final String displayName;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String fitnessGoal;
  final int workoutDaysPerWeek;
  final String activityLevel;
  final String experienceLevel;
  final bool isOnboardingComplete;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.fitnessGoal,
    required this.workoutDaysPerWeek,
    required this.activityLevel,
    required this.experienceLevel,
    required this.isOnboardingComplete,
    required this.createdAt,
  });

  bool get hasCompleteProfile =>
      isOnboardingComplete && age > 0 && heightCm > 0 && weightKg > 0;

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
    int? age,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? fitnessGoal,
    int? workoutDaysPerWeek,
    String? activityLevel,
    String? experienceLevel,
    bool? isOnboardingComplete,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      workoutDaysPerWeek: workoutDaysPerWeek ?? this.workoutDaysPerWeek,
      activityLevel: activityLevel ?? this.activityLevel,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      isOnboardingComplete: isOnboardingComplete ?? this.isOnboardingComplete,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'age': age,
        'gender': gender,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'fitnessGoal': fitnessGoal,
        'workoutDaysPerWeek': workoutDaysPerWeek,
        'activityLevel': activityLevel,
        'experienceLevel': experienceLevel,
        'isOnboardingComplete': isOnboardingComplete,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'],
        email: json['email'],
        displayName: json['displayName'],
        age: json['age'] ?? 0,
        gender: json['gender'] ?? '',
        heightCm: (json['heightCm'] as num?)?.toDouble() ?? 0,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
        fitnessGoal: json['fitnessGoal'] ?? 'general_fitness',
        workoutDaysPerWeek: json['workoutDaysPerWeek'] ?? 3,
        activityLevel: json['activityLevel'] ?? 'moderate',
        experienceLevel: json['experienceLevel'] ?? 'beginner',
        isOnboardingComplete: json['isOnboardingComplete'] ?? false,
        createdAt: DateTime.parse(json['createdAt']),
      );
}
