class BiometricData {
  final DateTime timestamp;
  final double? heartRate;
  final double? restingHeartRate;
  final double? hrv;
  final int? steps;
  final double? caloriesBurned;
  final double? bloodOxygen;
  final int? respiratoryRate;
  final double? skinTemperature;
  final int? sleepMinutes;
  final int? stressScore;

  BiometricData({
    required this.timestamp,
    this.heartRate,
    this.restingHeartRate,
    this.hrv,
    this.steps,
    this.caloriesBurned,
    this.bloodOxygen,
    this.respiratoryRate,
    this.skinTemperature,
    this.sleepMinutes,
    this.stressScore,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'heartRate': heartRate,
        'restingHeartRate': restingHeartRate,
        'hrv': hrv,
        'steps': steps,
        'caloriesBurned': caloriesBurned,
        'bloodOxygen': bloodOxygen,
        'respiratoryRate': respiratoryRate,
        'skinTemperature': skinTemperature,
        'sleepMinutes': sleepMinutes,
        'stressScore': stressScore,
      };

  factory BiometricData.fromJson(Map<String, dynamic> json) => BiometricData(
        timestamp: DateTime.parse(json['timestamp']),
        heartRate: (json['heartRate'] as num?)?.toDouble(),
        restingHeartRate: (json['restingHeartRate'] as num?)?.toDouble(),
        hrv: (json['hrv'] as num?)?.toDouble(),
        steps: json['steps'],
        caloriesBurned: (json['caloriesBurned'] as num?)?.toDouble(),
        bloodOxygen: (json['bloodOxygen'] as num?)?.toDouble(),
        respiratoryRate: json['respiratoryRate'],
        skinTemperature: (json['skinTemperature'] as num?)?.toDouble(),
        sleepMinutes: json['sleepMinutes'],
        stressScore: json['stressScore'],
      );
}
