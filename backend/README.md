# FutureTrack Backend

This is the backend server for the FutureTrack Flutter application.

## Setup

1. Create virtual environment:

```bash
python3 -m venv venv
source venv/bin/activate  # On macOS/Linux
```

2. Install dependencies:

```bash
pip install -r requirements.txt
```

3. Run the server:

```bash
python app.py
# or
python ai_server.py
```

## API Endpoints

- `POST /analyze` - Analyze resume/career path
- `POST /generate-roadmap` - Generate learning roadmap

## Requirements

- Python 3.8+
- Ollama with phi3 model installed
- Flask and dependencies (see requirements.txt)
