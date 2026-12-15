"""Resumable tutorial assignment. Existing video IDs are never searched again."""
import argparse
import json
import os
import random
import time
from pathlib import Path
import httpx

root = Path(__file__).resolve().parents[2]
checkpoint = root / 'video_library/tutorial_assignment_progress.json'
parser = argparse.ArgumentParser()
parser.add_argument('--limit', type=int, default=100, help='Maximum new assignments per run')
parser.add_argument('--status', action='store_true')
args = parser.parse_args()
manifest = json.loads((root / 'video_library/video_manifest.json').read_text(encoding='utf-8'))
names = ['Pushups', 'Bodyweight Squats', 'Chair / Bench Dips', 'Forward Lunges', 'Plank Hold', 'Mountain Climbers', 'Pec Deck Fly']
names += [group['exerciseName'] for group in manifest.get('assets', [])]
names = list(dict.fromkeys(names))
progress = json.loads(checkpoint.read_text(encoding='utf-8')) if checkpoint.exists() else {'completed': {}, 'empty': []}

def save():
    temporary = checkpoint.with_suffix('.tmp')
    temporary.write_text(json.dumps(progress, indent=2, ensure_ascii=False), encoding='utf-8')
    os.replace(temporary, checkpoint)

# Seed from previous successful runs even if metadata cache has expired.
try:
    from pymongo import MongoClient
    with MongoClient(os.getenv('MONGODB_URI', 'mongodb://localhost:27017/neurofit'), serverSelectionTimeoutMS=3000) as mongo:
        database = mongo.get_default_database(default='neurofit')
        for saved in database.tutorial_assignments.find({}, {'exercise': 1, 'selected_video_id': 1}):
            if saved.get('selected_video_id'):
                progress['completed'][saved['exercise'].casefold()] = saved['selected_video_id']
        save()
except Exception:
    print('Existing MongoDB assignments could not be read; using local checkpoint.', flush=True)

pending = [name for name in names if name.casefold() not in progress['completed'] and name.casefold() not in progress['empty']]
print(f'Saved assignments: {len(progress["completed"])} | Remaining searches: {len(pending)}', flush=True)
if args.status:
    raise SystemExit(0)
added = 0
with httpx.Client(timeout=20) as client:
    for name in pending:
        if added >= args.limit:
            print('Run limit reached. Progress saved; rerun for the next batch.')
            break
        for attempt in range(6):
            try:
                response = client.get('http://127.0.0.1:8000/api/guidance/videos', params={'exercise': name})
                response.raise_for_status()
                result = response.json()
            except (httpx.HTTPError, ValueError):
                result = {'status': 'unavailable', 'reason': 'network'}
            status = result.get('status')
            if status == 'ready':
                progress['completed'][name.casefold()] = result['videos'][0]['videoId']
                save()
                added += 1
                print(f'{name}: ready | {added} new this run', flush=True)
                break
            if status == 'empty':
                progress['empty'].append(name.casefold())
                save()
                added += 1
                print(f'{name}: no match; saved for manual review', flush=True)
                break
            reason = result.get('reason')
            if reason in ('quotaExceeded', 'dailyLimitExceeded'):
                raise SystemExit('Daily quota exhausted. Progress saved. Resume after reset or request a quota increase.')
            temporary = status == 'busy' or reason in ('rateLimitExceeded', 'network') or result.get('http_status') == 429
            if not temporary:
                raise SystemExit(result.get('message', 'Restart/configure the backend. Progress is saved.'))
            if attempt == 5:
                raise SystemExit('Rate limit persists. Progress saved. Check Google Cloud YouTube API quotas; resume after quota recovery.')
            delay = (5 if status == 'busy' else min(60 * (2 ** attempt), 900)) + random.uniform(0, 3)
            print(f'{name}: {reason or status}; retrying in {int(delay)} seconds. Progress saved.', flush=True)
            time.sleep(delay)
        time.sleep(6)
print(f'Finished this run. Saved: {len(progress["completed"])}. Unmatched: {len(progress["empty"])}.', flush=True)
