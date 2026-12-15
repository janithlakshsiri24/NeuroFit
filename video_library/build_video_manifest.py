"""Build a conservative video-production manifest from NeuroFit's bundled sources.
No videos are generated and no remote account is contacted.
"""
import json,re,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'video_library'
CATALOG=json.loads((ROOT/'neurofit_app/assets/data/exercises.json').read_text(encoding='utf-8'))

def key(name):
    text=name.casefold().replace('×','x').replace('–','-').replace('’',"'")
    # Camera-only variants can share a demonstration, pending editorial review.
    text=re.sub(r'\s*\((?:back|side|front) pov\)\s*$', '', text)
    text=re.sub(r'[-_]', ' ', text)
    return re.sub(r'\s+',' ',text).strip()

def slug(name):
    return re.sub(r'[^a-z0-9]+','-',name.lower()).strip('-')[:90]

records=[]
for exercise in CATALOG:
    records.append({'source':'bundled_catalog','id':str(exercise['id']), 'name':exercise['name'],
        'target':exercise.get('target'),'equipment':exercise.get('equipment'),
        'instructions':exercise.get('instructions',{}).get('en','')})
for path in sorted((ROOT/'neurofit_app/lib/services/catalog').glob('*.dart')):
    source=path.read_text(encoding='utf-8',errors='replace')
    for match in re.finditer(r'\bExercise\s*\(',source):
        chunk=source[match.end():match.end()+1500]
        fields={}
        for field in ['id','name','description','muscleGroup']:
            value=re.search(r'\b'+field+r"\s*:\s*'((?:\\.|[^'\\])*)'",chunk)
            if value:fields[field]=value[1].replace("\\'","'").replace('\\n',' ')
        if fields.get('id') and fields.get('name'):
            records.append({'source':str(path.relative_to(ROOT)).replace('\\','/'),'id':fields['id'],'name':fields['name'],'target':fields.get('muscleGroup'),'equipment':None,'instructions':fields.get('description','')})
# Include names previously extracted from other application sources.
for line in (ROOT/'workout_lists/All_Exercise_Names.txt').read_text(encoding='utf-8').splitlines():
    match=re.match(r'\d+\. (.+)',line)
    if match and not any(r['name'].casefold()==match[1].casefold() for r in records):
        records.append({'source':'additional_source_name','id':None,'name':match[1],'target':None,'equipment':None,'instructions':''})

groups={}
for record in records:
    groups.setdefault(key(record['name']),[]).append(record)
assets=[]
for normalized,items in sorted(groups.items()):
    primary=next((r for r in items if r['source']=='bundled_catalog'),items[0])
    asset_id='exercise-'+slug(normalized)+'-'+hashlib.sha256(normalized.encode()).hexdigest()[:8]
    unique={(r['source'],r['id'],r['name']):r for r in items}
    names=sorted({r['name'] for r in items},key=str.casefold)
    instructions=primary['instructions']
    if isinstance(instructions,list):instructions='; '.join(str(v) for v in instructions)
    asset={'assetId':asset_id,'exerciseName':primary['name'],'aliases':names,'filename':asset_id+'.mp4',
        'status':'not_generated','reviewStatus':'pending','groupingRule':'case/spacing/hyphen normalization; camera POV suffix only',
        'groupNeedsReview':len(names)>1,'targetLabelUnreviewed':primary['target'],'equipmentLabelUnreviewed':primary['equipment'],
        'sourceInstructionsUnreviewed':instructions,'sourceExercises':list(unique.values()),
        'durationSeconds':10,'aspectRatio':'9:16','voiceIncluded':False}
    asset['prompt']=f'''Create an original 10-second 3D exercise demonstration of {asset['exerciseName']} for NeuroFit.
Use a consistent grey anatomical adult model, a dark charcoal studio and realistic equipment appropriate to this exact exercise. Keep the entire body and equipment in frame, with a fixed front three-quarter camera unless a side angle is needed to clearly show the movement.
Show one or two slow, controlled repetitions. Preserve body proportions, hand placement, contact points and machine geometry throughout. Start and end in the same position if possible for looping.
After confirming the correct target muscles, use subtle bright green highlighting on those muscles only. Do not invent muscles or equipment. Do not substitute another variation.
No camera cuts, introduction, text, logos, narration or music. Vertical 9:16.
Exercise description supplied for reference (unreviewed; do not treat it as verified technique): {instructions or 'No description available. Establish the correct setup and technique before production.'}
This is a visual draft for human review, not approved exercise instruction.'''
    assets.append(asset)

selection=['barbell full squat','barbell bench press','barbell deadlift','dumbbell seated shoulder press','barbell bent over row','assisted pull-up','dumbbell biceps curl','cable pushdown','push-up','bodyweight squat']
first=[]
for name in selection:
    match=next((a for a in assets if key(a['exerciseName'])==key(name)),None)
    if match:first.append(match)
if len(first)<10:
    for name in ['plank','dumbbell lunge','cable seated row','lever seated fly']:
        match=next((a for a in assets if key(a['exerciseName'])==key(name)),None)
        if match and match not in first:first.append(match)
        if len(first)==10:break
for i,asset in enumerate(first,1):asset['firstBatchOrder']=i
manifest={'format':'neurofit-video-production','version':1,'exerciseNames':len({r['name'].casefold() for r in records}),
    'sourceEntries':len(records),'videoGroups':len(assets),'approvedVideos':0,'assets':assets}
OUT.mkdir(exist_ok=True)
(OUT/'video_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8')
(OUT/'first_10_prompts.md').write_text('# NeuroFit: first video batch\n\nGenerate each prompt separately. These are drafts; approve movement and anatomy before use.\n\n'+'\n\n'.join(f"## {i}. {a['exerciseName']}\n\nFilename: `{a['filename']}`\n\n```text\n{a['prompt']}\n```" for i,a in enumerate(first,1)),encoding='utf-8')
(OUT/'all_video_prompts.txt').write_text('\n\n'.join(f"{i}. {a['exerciseName']}\nFilename: {a['filename']}\n{a['prompt']}\n" for i,a in enumerate(assets,1)),encoding='utf-8')
(OUT/'grouped_exercise_names.txt').write_text('Conservative video groups; all proposed groupings need review before sharing clips.\n\n'+'\n'.join(f"{i}. {a['exerciseName']} | filename: {a['filename']} | aliases: {'; '.join(a['aliases'])}" for i,a in enumerate(assets,1)),encoding='utf-8')
(OUT/'grouping_review.json').write_text(json.dumps([{'assetId':a['assetId'],'names':a['aliases']} for a in assets if a['groupNeedsReview']],ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps({'names':manifest['exerciseNames'],'groups':len(assets),'multi_name_groups':sum(a['groupNeedsReview'] for a in assets),'first_batch':[a['exerciseName'] for a in first]}))
