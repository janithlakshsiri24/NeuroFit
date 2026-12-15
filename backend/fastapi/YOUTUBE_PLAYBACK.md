# Embedded exercise guidance

Flutter uses youtube_player_iframe 5.2.2, wrapping the official YouTube iframe player. Videos are not downloaded or rehosted. Native YouTube controls remain visible, including seeking and fullscreen. Additional controls provide play/pause, 10-second skip, volume/mute and available playback rates.

Android system PiP is requested explicitly and offered only when the device reports support. iOS PiP is not implemented. YouTube/WebView restrictions may prevent playback or PiP on particular devices/videos. Closing the player disposes it; ordinary backgrounding pauses it. Workout timers pause when another route covers the exercise, preserving remaining time.

Search covers any exercise name. Results are not trainer-approved. The first search result is stored as an unreviewed provisional assignment in MongoDB tutorial_assignments; metadata expires after six hours. User video selections are saved locally by exercise name and shown first. No claim is made that all catalog videos have been reviewed or assigned.

Restart backend with POSTGRES_DSN and YOUTUBE_API_KEY set. Run the bulk assignment job in another CMD:

```cmd
cd /d C:\Users\user\Desktop\NeuroFit\backend\fastapi
python assign_tutorials.py
```

The job uses video_library/video_manifest.json, prioritizes Monday's exercises and Pec Deck Fly, and spaces calls six seconds apart. It imports existing MongoDB assignments and saves a local checkpoint at video_library/tutorial_assignment_progress.json after each result. Reruns skip completed assignments even after metadata expires. Empty results are queued for manual review. Temporary rate/network failures retry with exponential backoff; persistent failures or exhausted daily quota stop with progress preserved.

The default batch is 100 new results. Use `python assign_tutorials.py --status` to see saved and pending counts without YouTube searches, or `python assign_tutorials.py --limit 20` for a smaller batch. Run only one assignment job at a time. Google's current default search quota is 100 search.list calls per day; retries and searches elsewhere in the project also consume that quota. Large catalogs require multiple quota windows or an approved quota increase. Rerun the same command after quota becomes available. Rebuild the Flutter app because native dependencies changed.

Dart static analysis: no errors/warnings in changed player, lookup, guidance and timer files. Android build, real playback, PiP, fullscreen and lifecycle behavior remain unverified in an emulator/device.

References:
https://developers.google.com/youtube/iframe_api_reference
https://developer.android.com/develop/ui/views/picture-in-picture
https://developers.google.com/youtube/v3/docs/search/list
