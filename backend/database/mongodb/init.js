db = db.getSiblingDB('neurofit');
db.workout_sessions.createIndex({ userId: 1, startTime: -1 });
db.readiness_scores.createIndex({ user_id: 1, date: -1 }, { unique: true });
