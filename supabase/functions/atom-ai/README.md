Atom AI Edge Function
=====================

This function keeps the OpenAI API key off the client app.

Set secrets in Supabase:

1. `OPENAI_API_KEY`
2. Optional: `OPENAI_MODEL` (defaults to `gpt-4.1-mini`)

Suggested commands:

```bash
supabase secrets set OPENAI_API_KEY=your_new_openai_key
supabase secrets set OPENAI_MODEL=gpt-4.1-mini
supabase functions deploy atom-ai
```

Important:

- Do not put the OpenAI key in Flutter code.
- Because the key was pasted into chat, it is safest to rotate/revoke that key and create a new one before using it in production.
