# NeuroFit exercise-video production

## Start here

1. Open first_10_prompts.md.
2. Copy one prompt into Gemini's video generator. Do not submit all prompts together.
3. Download the generated clip and name it exactly as shown beneath that exercise.
4. Review the setup, full movement, joint/hand consistency, equipment operation, highlighted muscles and start/end positions. A convincing appearance is not proof of correct technique.
5. Regenerate faulty clips. Have a trainer review technique before using the clip as guidance.
6. Add reviewed setup text and 2–3 cues separately in NeuroFit. Keep optional narration consistent with those cues.
7. Upload the first result to this chat before producing a large batch.

## Files

- first_10_prompts.md: first production batch.
- all_video_prompts.txt: individual prompts for every proposed video asset.
- video_manifest.json: asset filenames, original exercise IDs, aliases, source descriptions and review status.
- grouped_exercise_names.txt: complete readable list.
- grouping_review.json: proposed multi-name groups requiring editorial review.
- build_video_manifest.py: regenerates these files from the bundled catalog/source names.

## Grouping limits

1,663 distinct source names form 1,654 conservative groups. Some groups share case/spacing/hyphen normalized names; explicit front/back/side POV suffixes share a candidate asset. Different equipment, grips, assistance, seated/standing positions and numbered variations remain separate. No anatomical synonym merges were guessed. This is a proposed production mapping, not a finalized clinical/technique taxonomy.

App instructions and target/equipment labels are copied from existing sources and marked unreviewed. Missing equipment data must be established before generating that exercise. Do not assume every entry is an appropriate beginner exercise.

## Status

No videos have been generated or approved. Prompts do not access Gemini or spend credits. A Gemini subscription does not guarantee unlimited generations. Generated videos are not automatically connected to the app; use the existing exercise detail attachment feature for approved local clips until library integration is completed.

Use only reference assets you have permission to upload. Creating an original style does not grant rights to reuse someone else's video.
