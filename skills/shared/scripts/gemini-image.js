#!/usr/bin/env node
/**
 * Gemini 3.1 Flash Image Generator
 * Shared utility for XHS skills that need AI image generation.
 *
 * Usage:
 *   node gemini-image.js "prompt text" output.png [--width 1080] [--height 1440]
 *
 * Environment:
 *   GEMINI_API_KEY - Required
 *
 * Output: PNG file at the specified path. Exits 0 on success, 1 on failure.
 */

import { writeFileSync } from 'node:fs'
import { resolve } from 'node:path'

const MODEL = 'gemini-2.0-flash-preview-image-generation'
const API_BASE = 'https://generativelanguage.googleapis.com/v1beta/models'

function parseArgs(args) {
  const positional = []
  const flags = { width: 1080, height: 1440 }

  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--width' && args[i + 1]) {
      flags.width = parseInt(args[++i], 10)
    } else if (args[i] === '--height' && args[i + 1]) {
      flags.height = parseInt(args[++i], 10)
    } else {
      positional.push(args[i])
    }
  }

  return { prompt: positional[0], outputPath: positional[1], ...flags }
}

async function generateImage(prompt, outputPath, width, height) {
  const apiKey = process.env.GEMINI_API_KEY
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY environment variable is required')
  }

  const url = `${API_BASE}/${MODEL}:generateContent?key=${apiKey}`
  const enhancedPrompt = [
    prompt,
    `Image dimensions: ${width}x${height}px, ${width / Math.gcd(width, height)}:${height / Math.gcd(width, height)} aspect ratio.`,
    'Style: vibrant, high-quality, suitable for social media.'
  ].join('\n')

  const response = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts: [{ text: enhancedPrompt }] }],
      generationConfig: {
        responseModalities: ['TEXT', 'IMAGE']
      }
    })
  })

  if (!response.ok) {
    const err = await response.text()
    throw new Error(`Gemini API error (${response.status}): ${err}`)
  }

  const data = await response.json()

  if (!data.candidates?.[0]?.content?.parts) {
    throw new Error('No content in Gemini response')
  }

  const imagePart = data.candidates[0].content.parts.find(p => p.inlineData?.mimeType?.startsWith('image/'))
  if (!imagePart) {
    const textParts = data.candidates[0].content.parts.filter(p => p.text).map(p => p.text).join('\n')
    throw new Error(`No image in response. Text response: ${textParts.slice(0, 200)}`)
  }

  const buffer = Buffer.from(imagePart.inlineData.data, 'base64')
  const absPath = resolve(outputPath)
  writeFileSync(absPath, buffer)

  console.log(JSON.stringify({
    ok: true,
    path: absPath,
    size: buffer.length,
    mimeType: imagePart.inlineData.mimeType
  }))

  return absPath
}

// GCD helper for aspect ratio display
Math.gcd = (a, b) => b === 0 ? a : Math.gcd(b, a % b)

// Main
const { prompt, outputPath, width, height } = parseArgs(process.argv.slice(2))

if (!prompt || !outputPath) {
  console.error('Usage: gemini-image.js "prompt" output.png [--width N] [--height N]')
  process.exit(1)
}

generateImage(prompt, outputPath, width, height).catch(err => {
  console.error(JSON.stringify({ ok: false, error: err.message }))
  process.exit(1)
})
