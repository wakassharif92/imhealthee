Atom AI Edge Function
=====================

This function keeps AI provider API keys off the client app.

Set secrets in Supabase:

Provider switches:

1. `QWEN_FLASH_ENABLED` - set `true` to try Qwen first.
2. `OPENAI_ENABLED` - set `true` to enable OpenAI fallback or OpenAI-only mode. Defaults to `true`.

Qwen secrets:

1. `QWEN_API_KEY` or `DASHSCOPE_API_KEY`
2. Optional: `QWEN_MODEL` (defaults to `qwen3.7-flash`)
3. Optional: `QWEN_BASE_URL` (defaults to `https://dashscope-intl.aliyuncs.com/compatible-mode/v1`)

OpenAI secrets:

1. `OPENAI_API_KEY`
2. Optional: `OPENAI_MODEL` (defaults to `gpt-4.1-mini`)

Provider behavior:

- Qwen only: `QWEN_FLASH_ENABLED=true`, `OPENAI_ENABLED=false`
- OpenAI only: `QWEN_FLASH_ENABLED=false`, `OPENAI_ENABLED=true`
- Qwen first, OpenAI fallback: `QWEN_FLASH_ENABLED=true`, `OPENAI_ENABLED=true`

Suggested commands:

```bash
supabase secrets set QWEN_FLASH_ENABLED=true
supabase secrets set QWEN_API_KEY=your_qwen_key
supabase secrets set QWEN_MODEL=qwen3.7-flash
supabase secrets set OPENAI_ENABLED=true
supabase secrets set OPENAI_API_KEY=your_new_openai_key
supabase secrets set OPENAI_MODEL=gpt-4.1-mini
supabase functions deploy atom-ai
```

Important:

- Do not put provider keys in Flutter code.
- If any provider key was pasted into chat, rotate/revoke that key and create a new one before using it in production.
