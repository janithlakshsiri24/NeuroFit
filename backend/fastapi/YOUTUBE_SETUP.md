# YouTube guidance

Enable YouTube Data API v3 in Google Cloud Console for your project.
Under APIs & Services > Credentials create an API key and restrict its API access to YouTube Data API v3.
Keep the key on the backend; do not put it in Flutter assets or source control.
In the same CMD window used for the backend:

```cmd
set "YOUTUBE_API_KEY=YOUR_KEY_HERE"
python -m uvicorn main:app --host 0.0.0.0 --port 8000
```

Keep your POSTGRES_DSN setting in that window too.
GET /api/guidance/videos?exercise=Pushups returns up to three tutorial search results.
Results are cached for six hours in memory, bounded to 256 queries. Uncached calls are throttled globally to one every five seconds.
App: Form Guide > YouTube guidance video > select result. Playback opens in YouTube/browser.
Missing key, network failures, empty results and quota errors offer public search instead.
Search results are not reviewed or approved tutorials. Runtime verification awaits an API key.
Docs: https://developers.google.com/youtube/v3/docs/search/list
