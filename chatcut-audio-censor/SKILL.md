---
name: chatcut-audio-censor
description: Precisely mask sensitive or regrettable spoken phrases in a video with silence and a subtle censor beep using ChatCut while preserving the surrounding speech and picture. Use when a user asks to 给声音打码, 声音马赛克, 消音, 哔掉某句话, 遮掉敏感词, or censor speech, and supplies an exact phrase, a rough time range, a nearby landmark phrase, or a semantic description such as "把我说别人不好的地方遮掉". Supports local video import or relink, transcription-based phrase location, variable timestamps, editable timeline changes, verification, and optional export.
---

# ChatCut Audio Censor

Mask only the intended spoken words. Treat user-provided seconds as a search range, never as a hard-coded cut boundary. Derive final boundaries from the current video's word-level transcript.

## Required companion skills

Load and follow these ChatCut skills as applicable:

- Always: `chatcut:chatcut-plugin-basics`
- Local or newly attached media: `chatcut:asset-import`
- Transcript readiness and lookup: `chatcut:transcription`
- Speech-led editorial judgment: `chatcut:talking-head-guide`
- Result checks: `chatcut:verification`
- Final standalone delivery: `chatcut:export`
- Repeated or confusing ChatCut failures: `chatcut:known-errors`

Use the current ChatCut MCP tool schemas as the runtime contract. Do not guess hidden IDs or stale item IDs.

## Interpret the request

Resolve the target in this order:

1. Exact quoted phrase to censor.
2. Exact phrase plus a nearby landmark, such as “the part just before ‘他们其实不懂 AI’.”
3. Semantic description inside a rough time range, such as “42–47 秒里说别人不好的地方.”
4. Rough time range alone.

When a landmark is given, keep the landmark unless the user also asks to censor it. Search the surrounding transcript and choose the smallest phrase that satisfies the user's intent.

If several materially different phrases match and context cannot disambiguate them, ask one concise question before mutating. Otherwise proceed directly.

## Workflow

### 1. Establish the correct project and source

- Continue the explicitly named/current project when the request is a follow-up.
- For a newly attached video with no intended project, create a fresh project instead of reusing a plausible-looking old project.
- Open the returned `browserHandoff.url` exactly and keep that editor tab open.
- Call `browse_assets` before importing when the source may already exist.
- For local media, follow `chatcut:asset-import`. Preserve the existing asset ID when relinking.
- Match the timeline composition to the source aspect ratio before placement when the new project default differs.

Never substitute a different video merely because its thumbnail or speaker looks similar.

### 2. Make the transcript ready

- Check transcription with `track_progress` using `target:"transcription"` and the asset ID.
- Follow the returned `checkBackAfterSeconds`; do not busy-poll.
- Once ready, inspect a bounded transcript around the user's rough time range with `preview_timeline`.
- Use `find_transcript` with `includeWordTimestamps:true` for the exact target and any landmark phrase.
- Use fuzzy matching only when ASR variation requires it.

The exact phrase boundary wins over the rough user-stated seconds. Explain any small timing offset in plain language.

### 3. Choose the minimum censor span

- Censor only the negative, sensitive, identifying, profane, or otherwise requested words.
- Preserve connectors, neutral setup, and the landmark sentence.
- Do not delete or reorder speech for a masking request.
- If the user's wording differs from ASR word order, follow what is actually spoken after confirming the semantic match.

Examples:

- “把‘行业老登’马赛克掉” -> censor only “行业老登”.
- “把‘掌握真正资源的人’也遮掉” -> censor that complete phrase, not the following “他们其实不懂 AI”.
- “把 42–47 秒说别人不好的地方遮掉” -> inspect the transcript in that range and mask the smallest disparaging phrase or phrases.

### 4. Apply an editable audio mask

Refresh the affected range with `preview_timeline` immediately before editing.

For each target interval:

1. Use `split_item` at the transcript-derived start and exclusive end frames. Splitting is for isolating the audio-treatment range; do not delete the middle piece.
2. Set the isolated video piece to `decibelAdjustment:-60` (or `muted:true`).
3. Apply a short audio fade at both boundaries, normally `0.03` seconds, and add matching fade-out/fade-in to the adjacent audible pieces when needed to prevent clicks.
4. Add the ChatCut Library sound `library:sound:censor-beep` on an audio track, aligned exactly to the muted interval.
5. Default to a subtle beep at `decibelAdjustment:-8` with `audioFadeIn:0.03` and `audioFadeOut:0.03`.
6. Trim the beep to the target length. If the phrase is longer than the library sound, tile sequential beep items and trim the last one so coverage ends exactly with the muted phrase.

If the user asks for silence instead of a beep, mute the source interval and omit the sound item. If the user requests stronger or softer masking, adjust beep level rather than expanding the censor span.

Splitting replaces item IDs. Use the returned IDs, and refresh the timeline before processing another target that lies inside a newly created piece. Process multiple targets chronologically unless batching is demonstrably safe.

### 5. Verify before reporting success

Use structural evidence for audio-only changes:

- `preview_timeline` shows the isolated spoken phrase and beep coverage on identical frame ranges.
- `inspect_item` confirms the source interval is at `-60 dB` or muted.
- `inspect_item` confirms beep level, fades, start, and exclusive end.
- Confirm there are no gaps, overlaps, or spill into the landmark phrase.
- Confirm earlier approved masks remain intact.

Visual frame inspection is necessary only when the request also changes visible picture composition or overlays. Do not claim that an audio mix was auditioned unless it was actually played or rendered and listened to.

### 6. Export only when authorized

- Export when the user asks for a final file, asks to download, or the current follow-up clearly continues an already authorized final-export workflow.
- Use the active timeline, H.264 MP4, timeline FPS, and the intended resolution unless the user specifies otherwise.
- Give updated exports distinct descriptive filenames. State that any earlier export is stale after a new mask is added.
- For browser-local export, keep the editor tab open and report that completion/download is pending until the file actually appears.
- If the editor loses the local source, relink the same source file to the same asset ID through `chatcut:asset-import`; never replace it with a new asset silently.
- If relink or export remains blocked, report the exact blocker. Do not flatten locally as a hidden fallback for a ChatCut task.

## User-facing completion report

State:

- The phrases masked, in natural language.
- Their approximate user-facing time ranges.
- Whether the landmark phrase was preserved.
- Whether the editable timeline is updated.
- Export status separately: completed, rendering, not requested, or blocked.

Never describe the result only with internal frame numbers, segment IDs, track IDs, or item IDs.
