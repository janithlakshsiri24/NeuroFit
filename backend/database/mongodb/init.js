// Index names and options must match app/database/mongodb.py exactly. MongoDB
// rejects a same-name index whose options differ, and that rejection used to
// abort API startup against a freshly created volume.
db = db.getSiblingDB('neurofit');
db.workout_sessions.createIndex({ userId: 1, startTime: -1 }, { name: 'userId_1_startTime_-1' });
db.workout_sessions.createIndex({ id: 1, userId: 1 }, { name: 'id_1_userId_1', unique: true });
db.readiness_scores.createIndex({ user_id: 1, day: -1 }, { name: 'user_id_1_day_-1', unique: true });
db.readiness_scores.createIndex({ user_id: 1, date: -1 }, { name: 'user_id_1_date_-1' });
