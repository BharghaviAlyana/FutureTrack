Firebase Cloud Function: AI proxy

This folder contains a small Express app wrapped as a Firebase Cloud Function which:

- Verifies the incoming Firebase ID token from the Authorization header (Bearer <idToken>)
  -- Calls a configured model provider (a self-hosted Ollama/local LLM or a server-side proxy) with a strict prompt asking for JSON
- Returns the parsed JSON roadmap

Setup & deployment (recommended)

1. Install the Firebase CLI (if not installed):

   npm install -g firebase-tools

2. Log in and initialize the project (if not already initialized):

   firebase login

   # From project root (the Flutter app folder or workspace root), initialize functions if needed

   firebase init functions

3. Configure a model provider server-side (recommended):

   # Ollama/local LLM - store the full endpoint URL in functions config

   firebase functions:config:set ollama.url="http://your-ollama-host:11434/api/generate"

4. Deploy the function:

   cd functions
   npm install
   cd ..
   firebase deploy --only functions:api

5. In Secure mode (recommended) pass an ID token from your signed-in user when calling the function from the client.

Calling from the Flutter client

- The function is exposed as https://<REGION>-<PROJECT_ID>.cloudfunctions.net/api/generateRoadmap (or similar). The Flutter client should call that URL with:
  - Authorization: Bearer <Firebase ID Token>
  - JSON body: { "profile": { ... } }

The Flutter client in this repo expects the proxy URL to be set via --dart-define=AI_PROXY_URL="https://.../api/generateRoadmap" or you can change `AIService` to point to the deployed URL.

Security note

- Do NOT embed model provider API keys in client code for production.
- Keep sensitive keys or endpoints in server-side config (firebase functions config or environment variables).

---
