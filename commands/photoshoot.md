---
name: photoshoot
description: |
  Generate influencer-style photo sets (网红照生成器) from user-provided reference images using Gemini 3 Pro or Gemini 3.1 Flash Image (Nano Banana 2).
  User provides reference photo(s) of any person, specifies a location, and gets a set of photos with different poses.
  Supports A/B testing between models for quality comparison.
  Trigger phrases: "photoshoot", "网红照", "generate photos of this person", "influencer photos"
---

# Photoshoot Generator (网红照生成器)

Generate a set of influencer-style photos from user-provided reference images of ANY person.

## When to Use This Skill

Use when the user wants to:
- Generate a set of styled photos of a specific person (from their reference photos)
- Create 网红照/influencer-style photos at a specific location
- Produce multiple poses of the same person in the same setting

**NOT for:**
- General image generation (use `/nanobanana` instead)
- The bot's own selfies (that's the `image_generate` tool in OpenClaw)

## Workflow

### 1. Collect Inputs

**Required:**
- **Reference images**: 1-5 photos of the person (face clearly visible). User provides file paths or you save them from URLs.
- **Location OR Scene images**: Either a text location description OR scene reference photo(s) (or both).

**Optional (ask via AskUserQuestion if not specified):**
- **Inspiration image (抄作业)**: 1 photo to "copy" the style from. Uses a **two-step flow**: first analyzes the inspiration image with Gemini Flash to extract style as TEXT, then generates using only the text description (inspiration image is NOT passed to generation). This prevents face bleed and watermark copying. Great when user says "I want a photo like this one" or "做个同款".
- **Scene images**: 1-3 photos of the desired location/background. When provided, the person is placed in the exact scene from these photos. Can be combined with a text description for additional context.
- **Model**: nb2 (default, Nano Banana 2, faster & cheaper, same quality, uses `gemini-3.1-flash-image-preview`) / pro (highest quality, uses `gemini-3-pro-image-preview`)
- **Style**: natural / influencer (default) / editorial / xiaohongshu (skipped if inspiration images provided)
- **Count**: How many photos? (1-8, default 4)
- **Outfit**: Specific outfit preference
- **Mood**: Vibe/mood (dreamy, confident, playful, etc.)

### 2. Prepare Reference Images

If images are URLs, download first:
```bash
curl -L -o /tmp/photoshoot-ref-1.jpg "IMAGE_URL"
```

### 3. Generate Photos

Use the Gemini REST API directly (no Python deps needed).

**Two-step inspiration flow (抄作业):** If an inspiration image is provided, FIRST analyze it with Gemini Flash to extract style as text, THEN generate using only the text description. The inspiration image is NEVER passed to the generation API — this prevents face bleed and watermark copying.

**Pose library** — pick a DIFFERENT pose for each photo:
1. Standing, one hand touching hair, relaxed smile, weight on one hip
2. Sitting cross-legged, leaning forward, candid laugh
3. Walking mid-stride, looking back over shoulder, playful expression
4. Leaning against wall/railing, arms relaxed, looking off to the side
5. Crouching low, one knee up, direct eye contact, confident
6. Three-quarter turn, hands in pockets, soft natural smile
7. Standing, arms stretched out/up, joyful and carefree
8. Seated on steps/ledge, chin on hand, contemplative

**Style notes to include in prompt (skip if inspiration image provided):**

- **natural**: "STYLE: natural, authentic photography. Shot on iPhone, minimal editing, natural skin texture, real lighting. Candid and relaxed. Should feel like a friend took this photo."
- **influencer** (default): "STYLE: Chinese social media influencer (网红) aesthetic. Shot on iPhone, subtle beauty filter — skin smooth and luminous but not plastic. Warm color grading, slightly lifted shadows, soft contrast (VSCO/Ulike filter). Composition feels intentionally casual (摆拍) — 'effortlessly pretty'. 小红书/抖音 Chinese internet aesthetic."
- **editorial**: "STYLE: editorial/fashion photography. Professional lighting and composition. Fashion magazine quality, cinematic color grading. Dramatic poses and angles. Think Vogue China or ELLE editorial spread."
- **xiaohongshu**: "STYLE: 小红书网感 (Xiaohongshu phone-shot aesthetic). This must look like it was shot on a phone (iPhone/Huawei), NOT a professional camera. Phone-quality image: phone-typical depth of field (not DSLR bokeh), natural phone lighting. Beauty filter on SKIN ONLY: smooth luminous skin, rosy undertone — like 美图/轻颜/Ulike. Do NOT alter face shape, bone structure, or facial proportions — beauty filter applies to skin texture and tone only. Color grading: warm peachy/milky tones, soft glow, slightly lifted shadows — 小红书调色. Framing feels casual but intentional (摆拍 but not stiff) — 随手一拍就很好看. NOT studio lighting, NOT professional composition — this is phone photography that just happens to look amazing. 小红书/抖音 Chinese social media aesthetic."

**Step 3a. Analyze inspiration image (if provided):**

```bash
python3 -c "
import json, base64, urllib.request, os

API_KEY = os.environ.get('GEMINI_API_KEY', '')
assert API_KEY, 'GEMINI_API_KEY not set'

INSPIRATION_PATH = '/tmp/photoshoot-inspo-1.jpg'

with open(INSPIRATION_PATH, 'rb') as f:
    data = base64.b64encode(f.read()).decode()
mime = 'image/jpeg' if INSPIRATION_PATH.lower().endswith(('.jpg','.jpeg')) else 'image/png'

prompt = '''Analyze this photo and describe the following elements in detail for recreation.
Do NOT describe the person's face or identity — only describe the style elements:

1. COMPOSITION & FRAMING: Camera angle, distance, crop style, subject placement
2. LIGHTING: Direction, quality, color temperature, shadows, highlights
3. COLOR GRADING: Overall palette, warm/cool tones, contrast level, saturation
4. POSE STYLE: Body language energy, hand placement, weight distribution
5. ATMOSPHERE & MOOD: Overall vibe, feeling, aesthetic
6. SCENE/ENVIRONMENT: Location, setting, architectural elements, props
7. OUTFIT STYLE: Clothing category, color, fit, style
8. PHOTOGRAPHY STYLE: Phone vs professional, filter style, editing approach

Output as a structured description for recreating this aesthetic with a different person.'''

body = json.dumps({
    'contents': [{'parts': [
        {'text': prompt},
        {'inlineData': {'mimeType': mime, 'data': data}}
    ]}],
    'generationConfig': {'responseModalities': ['TEXT']}
}).encode()

# Analysis model: gemini-2.0-flash (default, text-only analysis) or gemini-3.1-flash (alternative, also works for text-only analysis)
ANALYSIS_MODEL = 'gemini-2.0-flash'
url = f'https://generativelanguage.googleapis.com/v1beta/models/{ANALYSIS_MODEL}:generateContent?key={API_KEY}'
req = urllib.request.Request(url, data=body, headers={'Content-Type': 'application/json'})
resp = urllib.request.urlopen(req, timeout=60)
result = json.loads(resp.read())

text = result['candidates'][0]['content']['parts'][0]['text']
print(text)
"
```

Save the output text — this becomes the STYLE_DESC for generation.

**Step 3b. Generate photos (run once per photo):**

```bash
python3 -c "
import json, base64, urllib.request, sys, os, glob

API_KEY = os.environ.get('GEMINI_API_KEY', '')
assert API_KEY, 'GEMINI_API_KEY not set'

# Generation model selection
# 'gemini-3.1-flash-image-preview'   — Nano Banana 2 (nb2): faster & cheaper, same quality (default)
# 'gemini-3-pro-image-preview'       — Pro: highest quality
MODEL = 'gemini-3.1-flash-image-preview'

# --- EDIT THESE PER PHOTO ---
REF_PATHS = ['/tmp/photoshoot-ref-1.jpg']
SCENE_PATHS = []  # Optional: scene/location reference photos
POSE = 'standing with one hand lightly touching hair, relaxed smile, weight on one hip'
LOCATION = 'cherry blossom garden in Kyoto at golden hour'
STYLE_DESC = ''  # If inspiration was analyzed, paste the full text description here. Otherwise use a STYLE_NOTE.
STYLE_NOTE = 'STYLE: Chinese social media influencer (网红) aesthetic. Shot on iPhone, subtle beauty filter — skin smooth and luminous but not plastic. Warm color grading, slightly lifted shadows, soft contrast (VSCO/Ulike filter). Composition feels intentionally casual (摆拍). 小红书/抖音 aesthetic.'
OUTFIT = ''
MOOD = ''
OUTPUT_PATH = '/tmp/photoshoot-output/photo-01.png'
# --- END EDIT ---

os.makedirs(os.path.dirname(OUTPUT_PATH), exist_ok=True)

ref_parts = []
for p in REF_PATHS:
    with open(p, 'rb') as f:
        data = base64.b64encode(f.read()).decode()
    mime = 'image/jpeg' if p.lower().endswith(('.jpg','.jpeg')) else 'image/png'
    ref_parts.append({'inlineData': {'mimeType': mime, 'data': data}})

scene_parts = []
for p in SCENE_PATHS:
    with open(p, 'rb') as f:
        data = base64.b64encode(f.read()).decode()
    mime = 'image/jpeg' if p.lower().endswith(('.jpg','.jpeg')) else 'image/png'
    scene_parts.append({'inlineData': {'mimeType': mime, 'data': data}})

n = len(REF_PATHS)
outfit_line = f'Outfit: {OUTFIT}' if OUTFIT else 'Outfit: stylish, flattering, appropriate for the location and style.'
mood_line = f'Mood/vibe: {MOOD}' if MOOD else 'Mood/vibe: confident, natural, photogenic.'

# Use inspiration text description if available, otherwise use style note
style_section = f'STYLE RECREATION (analyzed from inspiration reference):\n{STYLE_DESC}' if STYLE_DESC else STYLE_NOTE

# Scene section
if SCENE_PATHS:
    scene_text = 'Scene: Use the uploaded scene reference photo(s) as the exact background and environment.\nPlace this person naturally in that scene.\nMatch the lighting, color temperature, and atmosphere of the scene photo.'
    if LOCATION:
        scene_text += f'\nAdditional scene context: {LOCATION}'
else:
    scene_text = f'Location/scene: {LOCATION}'

prompt = f'''IMAGE ORDER: The first {n} image(s) after this text are PERSON REFERENCE photos.

These {n} person reference photo(s) show the ONLY person to generate — preserve their exact facial features,
eyes, nose, lips, face shape, skin tone, and hair.
Skin quality should look well-maintained and clear from consistent skincare: natural texture is fine,
but avoid obvious acne clusters, inflamed red breakouts, or prominent irritation patches on the face.

BODY: match the person's body type, build, and proportions as visible in the reference photos.
Do NOT idealize, exaggerate, or change their body shape. Keep it realistic to the reference.

{style_section}

{scene_text}
Pose: {POSE}
{outfit_line}
{mood_line}

IMPORTANT: Generate ONE photorealistic image of this person in this exact scene.
The photo should look like a real photograph, not AI art.
Do NOT include any watermarks, logos, text overlays, or social media handles in the generated image.

IDENTITY LOCK (HIGHEST PRIORITY):
The generated face MUST match the first {n} reference photo(s) EXACTLY.
Same eyes, same nose, same lips, same face shape, same skin tone.
Do NOT blend, average, or mix facial features from ANY other source.
If there is ANY conflict between style and identity, ALWAYS prioritize identity.'''

parts = [{'text': prompt}] + ref_parts + scene_parts
body = json.dumps({
    'contents': [{'parts': parts}],
    'generationConfig': {'responseModalities': ['IMAGE', 'TEXT']}
}).encode()

url = f'https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent?key={API_KEY}'
req = urllib.request.Request(url, data=body, headers={'Content-Type': 'application/json'})
resp = urllib.request.urlopen(req, timeout=120)
data = json.loads(resp.read())

for part in data.get('candidates', [{}])[0].get('content', {}).get('parts', []):
    if 'inlineData' in part:
        img_bytes = base64.b64decode(part['inlineData']['data'])
        with open(OUTPUT_PATH, 'wb') as f:
            f.write(img_bytes)
        print(f'Saved: {OUTPUT_PATH} ({len(img_bytes)//1024} KB)')
        sys.exit(0)

print('ERROR: no image in response', file=sys.stderr)
reason = data.get('candidates', [{}])[0].get('finishReason', 'unknown')
print(f'Reason: {reason}', file=sys.stderr)
sys.exit(1)
"
```

**IMPORTANT — PARALLEL GENERATION**: Launch ALL photo generation commands **simultaneously in background** using `&`:

```bash
# Run all photos in parallel (change POSE and OUTPUT_PATH for each)
pids=()
python3 -c "..." & pids+=("$!")   # photo-01
python3 -c "..." & pids+=("$!")   # photo-02
python3 -c "..." & pids+=("$!")   # photo-03
python3 -c "..." & pids+=("$!")   # photo-04
failed=0
for pid in "${pids[@]}"; do
  if wait "$pid"; then
    :
  else
    failed=$((failed + 1))
    printf 'Photo worker %s failed\n' "$pid" >&2
  fi
done
if [ "$failed" -ne 0 ]; then
  printf '%s photo workers failed; inspect outputs before retrying\n' "$failed" >&2
  exit 1
fi
echo "All photos complete"
```

Keep every child PID and inspect each exit status. Bare `wait` waits for all
children but returns zero, so it cannot establish batch success. Preserve
successful outputs and report failed or missing items; inspect the expected
images before declaring the requested set complete.

Each call takes ~30-60s. Running 4 in parallel completes in ~60s total instead of ~4 minutes.

### 4. Show Results

After generating all photos:
1. **Read each generated image** to display it to the user
2. Ask if they want adjustments (different pose, outfit, lighting, etc.)
3. Offer to regenerate any that didn't come out well

## Quick Reference

| Style | Look | Use When |
|-------|------|----------|
| `influencer` | Polished influencer aesthetic, warm tones, composed | Social media content (DEFAULT) |
| `xiaohongshu` | 小红书网感 phone-shot, beauty filter, casual but pretty | 小红书/抖音 phone-shot vibe |
| `natural` | Authentic, minimal editing, friend took the photo | Casual, real feel |
| `editorial` | Fashion magazine, cinematic, dramatic | High-end, professional look |

## Tips

- **More reference images = better face consistency** (3-5 is ideal)
- Reference images should show the face clearly, ideally from different angles
- Be specific about location: "rooftop bar in Shanghai at sunset with city lights" > "rooftop"
- Gemini has safety filters — keep descriptions tasteful
- Each photo takes ~30-60 seconds; run ALL in parallel for ~60s total
- If a photo is blocked by safety filters, try a tamer pose/description
- Uses `GEMINI_API_KEY` env var (same as nanobanana)
- Output goes to `/tmp/photoshoot-output/` by default

## A/B Testing (Pro vs Nano Banana 2)

To compare generation quality between models, run the same prompt with both MODEL values:

1. **Generate with Pro**: Set `MODEL = 'gemini-3-pro-image-preview'` and `OUTPUT_PATH = '/tmp/photoshoot-output/photo-01-pro.png'`
2. **Generate with NB2**: Set `MODEL = 'gemini-3.1-flash-image-preview'` and `OUTPUT_PATH = '/tmp/photoshoot-output/photo-01-nb2.png'`
3. **Run both in parallel** (same prompt, same references, same pose):

```bash
# A/B test: same prompt, two models
pids=()
python3 -c "MODEL='gemini-3-pro-image-preview'; OUTPUT_PATH='/tmp/photoshoot-output/photo-01-pro.png'; ..." & pids+=("$!")
python3 -c "MODEL='gemini-3.1-flash-image-preview'; OUTPUT_PATH='/tmp/photoshoot-output/photo-01-nb2.png'; ..." & pids+=("$!")
failed=0
for pid in "${pids[@]}"; do
  if wait "$pid"; then
    :
  else
    failed=$((failed + 1))
    printf 'A/B worker %s failed\n' "$pid" >&2
  fi
done
if [ "$failed" -ne 0 ]; then
  printf '%s A/B workers failed; comparison is incomplete\n' "$failed" >&2
  exit 1
fi
echo "A/B test complete"
```

4. **Compare side-by-side**: Read both output images to display them to the user for comparison.

NB2 is significantly faster and cheaper. If quality is comparable for the user's use case, switch to NB2 for remaining photos.
