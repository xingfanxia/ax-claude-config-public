---
name: transcribe
description: |
  Transcribe audio files using Google Gemini 3 Flash.
  Supports speaker diarization, multiple languages, and files up to 500MB / 8.4 hours.
  Trigger phrases: "transcribe audio", "transcribe meeting", "transcribe recording"
---

# Audio Transcription with Gemini 3 Flash

## When to Use This Skill

Use this skill when the user wants to:
- Transcribe audio or video files (MP3, WAV, M4A, MP4, OGG, FLAC, WebM, AAC)
- Get speaker-identified transcripts from meetings or interviews
- Transcribe content in any language (Chinese, English, Japanese, Korean, etc.)

## Workflow

### 1. Ask for Requirements

**Clarify with the user using AskUserQuestion:**

1. **Audio file path**: Which file to transcribe?
2. **Speaker diarization**: Multiple speakers? (enables `--diarize`)
3. **Language**: Auto-detect or specify? (e.g., `zh`, `en`, `ja`)
4. **Output**: Where to save the transcript?

### 2. Run Transcription

**Basic transcription:**
```bash
~/.claude/plugins/transcribe/venv/bin/python ~/.claude/plugins/transcribe/transcribe_any.py "AUDIO_FILE" --out_txt transcript.txt
```

**With speaker diarization:**
```bash
~/.claude/plugins/transcribe/venv/bin/python ~/.claude/plugins/transcribe/transcribe_any.py "AUDIO_FILE" --diarize --out_txt transcript.txt
```

**With language hint:**
```bash
~/.claude/plugins/transcribe/venv/bin/python ~/.claude/plugins/transcribe/transcribe_any.py "AUDIO_FILE" --diarize --language zh --out_txt transcript.txt
```

**Save JSON response too:**
```bash
~/.claude/plugins/transcribe/venv/bin/python ~/.claude/plugins/transcribe/transcribe_any.py "AUDIO_FILE" --diarize --out_txt transcript.txt --out_json response.json
```

**Available parameters:**
- `--diarize`: Enable speaker identification (SPEAKER_0, SPEAKER_1, etc.)
- `--language`: ISO-639-1 code (zh, en, ja, ko, es, fr, de). Auto-detect if omitted.
- `--out_txt`: Save transcript to text file
- `--out_json`: Save full API response to JSON
- `--model`: Gemini model (default: gemini-3-flash-preview)

### 3. Show the Result

After transcription:
1. Read the output file and display it to the user
2. Offer to summarize, translate, or extract action items from the transcript

## Output Format

**Without diarization:** Natural paragraphs with punctuation.

**With diarization:**
```
[00:00:20 - 00:00:45] SPEAKER_0: Content here.
[00:00:45 - 00:01:05] SPEAKER_1: Content here.
```

## Notes

- Requires `GEMINI_API_KEY` (checks `~/.claude/plugins/transcribe/.env` and `~/.claude/plugins/nanobanana/.env`)
- Max file size: 500MB (~8.4 hours of audio)
- Files are uploaded to Gemini Files API, transcribed, then cleaned up
- Prompts are optimized for natural sentence boundaries (not mid-sentence splits)
- This is a paid API — charges apply per transcription
