---
name: nanobanana
description: |
  Generate AI images using Nano Banana Pro (Gemini 3 Pro Image) or Nano Banana 2 (Gemini 3.1 Flash Image) API.
  Supports logos, infographics, illustrations, photorealistic images, and more.
  Trigger phrases: "generate image", "create image", "AI drawing", "make an image"
---

# Nano Banana Pro & Nano Banana 2 Image Generation Skill

## When to Use This Skill

Use this skill when the user wants to:
- Generate any type of image (logos, illustrations, photos, etc.)
- Edit or modify existing images
- Create infographics or diagrams
- Generate text-based graphics
- **Batch generate multiple images** (card decks, icon sets, series, etc.)

## Model Selection

Two models are available via the `--model` parameter:

| Flag | Model | Backend | Notes |
|------|-------|---------|-------|
| `--model pro` | Nano Banana Pro | `gemini-3-pro-image-preview` | Highest quality, more expensive |
| `--model nb2` | Nano Banana 2 | `gemini-3.1-flash-image-preview` | Same quality at Flash speed, ~40% cheaper |

**Default:** `nb2` (if `--model` is omitted)

Use `--ab-test` to generate with **both** models side-by-side for comparison (see [A/B Testing](#ab-testing) below).

## Workflow

### 1. MANDATORY: Ask for Requirements First

**NEVER generate immediately. ALWAYS clarify with the user:**

**Step A - Ask for settings** (use AskUserQuestion):
1. **Style**: photorealistic, watercolor, 3D render, illustration, anime, ink brush, etc.
2. **Aspect ratio**: 1:1 (square), 16:9 (landscape), 9:16 (portrait), 4:3
3. **Resolution**: 1K, 2K, or 4K
4. **Model**: Nano Banana Pro (highest quality) or Nano Banana 2 (same quality, ~40% cheaper)?
5. **Reference images**: Any images for editing/style transfer?

**Step B - Propose the final prompt** (MANDATORY):
Based on their input, craft a detailed prompt and SHOW IT to the user for approval:
- Include: subject, composition, action, location, style, lighting
- Ask: "Here's the prompt I'll use: [PROMPT]. Want to adjust anything?"
- Only generate AFTER they approve or modify

**Example flow:**
1. User: "generate a cat eating sushi"
2. You: Ask style/aspect/resolution/model questions
3. User: Answers
4. You: "Here's the final prompt I'll send:
   'A cute cat sitting at a Japanese sushi bar, eating sushi with chopsticks, photorealistic, warm lighting'

   Want me to adjust anything before generating?"
5. User: Approves or suggests changes
6. You: Generate

### 2. Craft an Effective Prompt

Help the user create a good prompt by including:
- **Subject**: Who/what is in the image? Be specific.
- **Composition**: How is the shot framed? (close-up, wide shot, portrait)
- **Action**: What's happening?
- **Location**: Where does the scene take place?
- **Style**: What's the overall aesthetic? (3D, watercolor, photorealistic, etc.)

### 3. Generate the Image

**Basic command (default: NB2 model):**
```bash
~/.claude/plugins/nanobanana/venv/bin/python ~/.claude/plugins/nanobanana/generate_image.py "YOUR_PROMPT_HERE" --resolution 2K --aspect 16:9 --output ./generated_images
```

**Using Nano Banana 2 (cheaper, Flash speed):**
```bash
~/.claude/plugins/nanobanana/venv/bin/python ~/.claude/plugins/nanobanana/generate_image.py "YOUR_PROMPT_HERE" --model nb2 --resolution 2K --aspect 16:9 --output ./generated_images
```

**Explicitly using Pro model:**
```bash
~/.claude/plugins/nanobanana/venv/bin/python ~/.claude/plugins/nanobanana/generate_image.py "YOUR_PROMPT_HERE" --model pro --resolution 2K --aspect 16:9 --output ./generated_images
```

**With reference images (for style consistency):**
```bash
~/.claude/plugins/nanobanana/venv/bin/python ~/.claude/plugins/nanobanana/generate_image.py "YOUR_PROMPT_HERE" --model nb2 --reference ./style_reference.png --resolution 4K --aspect 9:16 --output ./output_dir
```

**Available parameters:**
- `--model`: `pro` (Nano Banana Pro) or `nb2` (Nano Banana 2) (default: nb2)
- `--resolution`: 1K, 2K, 4K (default: 2K)
- `--aspect`: Any ratio like 16:9, 9:16, 1:1, 4:3 (default: 16:9)
- `--output`: Output directory (default: ./generated_images)
- `--reference`: Reference image path (can specify multiple, max 14)
- `--ab-test`: Generate with both models for side-by-side comparison

**IMPORTANT: No --filename parameter exists!**
- Images are saved with timestamp filenames (e.g., `20251130_153045.jpg`)
- To rename: generate first, then use `mv` to rename to desired filename

### 4. Show the Result

After generation:
1. Read the generated image file to display it to the user
2. Ask if they want any modifications (the model is good at iterative edits)

---

## A/B Testing

Use `--ab-test` to generate the same prompt with both Nano Banana Pro and Nano Banana 2, producing two images for side-by-side comparison:

```bash
~/.claude/plugins/nanobanana/venv/bin/python ~/.claude/plugins/nanobanana/generate_image.py "YOUR_PROMPT" --ab-test --resolution 2K
```

This is useful when:
- Deciding which model to use for a batch job
- Comparing quality vs cost tradeoffs
- The user wants to see the difference before committing to a model

Both images will be saved to the output directory. Display them side-by-side to the user and ask which they prefer.

---

## Batch Generation (Card Decks, Icon Sets, Series)

For generating multiple images with consistent style:

### Step 1: Generate a Style Reference First

Generate ONE image that has the exact layout/style you want. This becomes the reference for all others.

### Step 2: Create a Python Script for Batch Processing

Create a Python script with:
1. **Base style description** - Shared across all images
2. **Individual item descriptions** - Unique to each image
3. **Parallel processing** - Use ThreadPoolExecutor for speed

**Template script structure:**

```python
#!/usr/bin/env python3
import subprocess
import os
import re
import shutil
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

# Paths
NANOBANANA_SCRIPT = os.path.expanduser("~/.claude/plugins/nanobanana/venv/bin/python")
GENERATE_SCRIPT = os.path.expanduser("~/.claude/plugins/nanobanana/generate_image.py")
REFERENCE_IMAGE = "./style_reference.jpg"  # Your style reference
OUTPUT_DIR = "./output"
TEMP_DIR = os.path.join(OUTPUT_DIR, "temp")

# Model selection: "pro" or "nb2"
MODEL = "nb2"  # Use nb2 for batch jobs to save ~40% cost

# Shared style description
BASE_STYLE = """Your base style description here..."""

# All items to generate
ITEMS = [
    {"id": "01", "name": "item_one", "description": "Specific description..."},
    {"id": "02", "name": "item_two", "description": "Specific description..."},
    # ... more items
]

def build_prompt(item):
    return f"{BASE_STYLE}\n\n{item['description']}"

def generate_item(item):
    prompt = build_prompt(item)
    target_filename = f"{item['id']}-{item['name']}.jpg"
    target_path = os.path.join(OUTPUT_DIR, target_filename)

    if os.path.exists(target_path):
        return {"status": "skipped", "item": target_filename}

    cmd = [
        NANOBANANA_SCRIPT, GENERATE_SCRIPT, prompt,
        "--model", MODEL,
        "--resolution", "4K",
        "--aspect", "9:16",
        "--reference", REFERENCE_IMAGE,
        "--output", TEMP_DIR
    ]

    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if result.returncode == 0:
            match = re.search(r'Image saved: (.+\.jpg)', result.stdout)
            if match:
                shutil.move(match.group(1), target_path)
                return {"status": "success", "item": target_filename}
        return {"status": "error", "item": target_filename}
    except Exception as e:
        return {"status": "exception", "item": target_filename, "error": str(e)}

def main():
    Path(OUTPUT_DIR).mkdir(parents=True, exist_ok=True)
    Path(TEMP_DIR).mkdir(parents=True, exist_ok=True)

    max_workers = 10
    with ThreadPoolExecutor(max_workers=max_workers) as executor:
        futures = {executor.submit(generate_item, item): item for item in ITEMS}
        for future in as_completed(futures):
            result = future.result()
            print(f"[{result['status'].upper()}] {result['item']}")

    shutil.rmtree(TEMP_DIR, ignore_errors=True)

if __name__ == "__main__":
    main()
```

### Step 3: Run in Background

```bash
python generate_batch.py 2>&1 &
```

---

## Prompting Tips

**Use natural language, not tag soup:**
- Bad: "Cool car, neon, city, night, 8k"
- Good: "A cinematic wide shot of a futuristic sports car speeding through a rainy Tokyo street at night. The neon signs reflect off the wet pavement."

**For edits, be direct:**
- "Change the background to sunset"
- "Remove the tourists from the background"

**For text in images:**
- Put exact text in quotes: "place the headline 'URBAN EXPLORER' at the top in bold white font"

**For consistent style across batch:**
- Always use the same reference image
- Keep the BASE_STYLE description identical
- Only vary the specific content per image

---

## Notes

- This is a paid API - charges apply per generation
- Generated images include SynthID watermark
- Images are saved with timestamp filenames (e.g., 20251130_153045.jpg)
- **No --filename parameter** - rename files after generation
- For batch jobs, use ~10 parallel workers (adjust based on API rate limits)
- Reference images are crucial for style consistency in batch generation
- **Cost optimization**: Use `--model nb2` for batch jobs to save ~40% vs Pro
