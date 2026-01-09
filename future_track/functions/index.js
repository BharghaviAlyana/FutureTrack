const functions = require('firebase-functions');
const admin = require('firebase-admin');
const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const fetch = require('node-fetch');

admin.initializeApp();

const app = express();
app.use(cors({ origin: true }));
app.use(bodyParser.json({ limit: '1mb' }));

const OLLAMA_URL = process.env.OLLAMA_URL || (functions.config().ollama && functions.config().ollama.url) || '';
if (!OLLAMA_URL) {
  console.warn('WARNING: No model provider configured for functions. Set OLLAMA_URL (or set functions config).');
}

function buildPrompt(profile) {
  const profileJson = JSON.stringify(profile);
  return `Given the user profile (JSON):\n${profileJson}\n\nProduce a learning roadmap as strict JSON only (no explanation). The JSON schema must be:\n{\n  "id": "string",\n  "title": "string",\n  "generatedAt": "iso8601",\n  "modules": [\n    {\n      "id": "string",\n      "title": "string",\n      "topics": [\n        {"id":"string","title":"string","resources":[{"type":"string","title":"string","url":"string"}]}\n      ],\n      "miniProject":"string",\n      "projectInstructions":"string"\n    }\n  ]\n}\n\nReturn only valid JSON parsable by standard JSON parsers. Keep modules concise (4-8 modules) and each module 3-6 topics. For resources, include a mixture of: official docs, MDN or equivalent, one or two high-quality tutorials, and a relevant YouTube search URL. Use short titles for resources.`;
}

async function callModel(prompt) {
  // Forward to an Ollama/local LLM endpoint if configured
  if (OLLAMA_URL) {
    // Expect OLLAMA_URL to be a full endpoint that accepts a JSON body like { model, prompt }
    const payload = { model: process.env.OLLAMA_MODEL || (functions.config().ollama && functions.config().ollama.model) || 'llama2', prompt };
    const res = await fetch(OLLAMA_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    });

    if (!res.ok) {
      const txt = await res.text();
      throw new Error(`Ollama/local LLM error ${res.status}: ${txt}`);
    }

    // Try parsing a few common shapes
    const body = await res.json();
    if (body.text) return body.text;
    if (body.choices && body.choices[0] && body.choices[0].message) return body.choices[0].message.content;
    // Fallback: stringify
    return JSON.stringify(body);
  }

  throw new Error('No model provider configured (OLLAMA_URL)');
}

function extractJson(content) {
  // Try to find JSON (object or array) in the response and parse it.
  const startBrace = content.indexOf('{');
  const startBracket = content.indexOf('[');
  const start = (startBrace === -1)
    ? startBracket
    : (startBracket === -1 ? startBrace : (startBrace < startBracket ? startBrace : startBracket));
  if (start === -1) throw new Error('No JSON found in AI response');
  let jsonStr = content.substring(start);
  // try to decode progressively to handle trailing text
  for (let i = jsonStr.length; i > 0; i--) {
    try {
      const sub = jsonStr.substring(0, i);
      const parsed = JSON.parse(sub);
      // If the AI returned an array at top level, wrap it into an object with modules
      if (Array.isArray(parsed)) return { modules: parsed };
      return parsed;
    } catch (e) {
      // continue shrinking
    }
  }
  // If we reach here, give a helpful error with a trimmed preview of the response
  const preview = content.substring(0, Math.min(1000, content.length));
  console.error('Failed to parse JSON from AI response. Preview:', preview);
  throw new Error('Failed to parse JSON from AI response');
}

app.post('/generateRoadmap', async (req, res) => {
  try {
    const authHeader = req.get('Authorization') || '';
    if (!authHeader.startsWith('Bearer ')) return res.status(401).json({ error: 'Missing Authorization Bearer token' });
    const idToken = authHeader.split(' ')[1];
    const decoded = await admin.auth().verifyIdToken(idToken);
    if (!decoded || !decoded.uid) return res.status(403).json({ error: 'Invalid token' });

    const profile = req.body.profile || {};
  const prompt = buildPrompt(profile);
  const raw = await callModel(prompt);
    const parsed = extractJson(raw);

    // ensure small normalization: add generatedAt if missing
    if (!parsed.generatedAt) parsed.generatedAt = new Date().toISOString();

    return res.json({ roadmap: parsed });
  } catch (err) {
    console.error('generateRoadmap error', err);
    return res.status(500).json({ error: err.message || String(err) });
  }
});

// Export as a single function for Firebase
exports.api = functions.https.onRequest(app);
