import os
import subprocess
import requests
from flask import Flask, request, jsonify
from flask_cors import CORS
from dotenv import load_dotenv

# --------------------------------------------------
# ENV SETUP
# --------------------------------------------------
load_dotenv()

RAPIDAPI_KEY = os.getenv("RAPIDAPI_KEY")
RAPIDAPI_HOST = os.getenv("RAPIDAPI_HOST", "jsearch.p.rapidapi.com")

app = Flask(__name__)
CORS(app)

print("=" * 60)
print("🚀 Future Track Backend Server Starting...")
print("🌐 Ollama Model: phi3")
print("📍 Server Port: 5002")
print("=" * 60)


def _normalize_job_item(
    title,
    company,
    location,
    employment_type,
    description,
    posted_at,
    apply_link,
):
    if not apply_link:
        return None
    return {
        "title": title or "Untitled Role",
        "company": company or "Unknown Company",
        "location": location or "Remote",
        "employment_type": employment_type or "Full-time",
        "description": description or "",
        "posted_at": posted_at,
        "apply_link": apply_link,
    }


def _fetch_jobs_from_rapidapi(query, location):
    if not RAPIDAPI_KEY:
        raise Exception("RapidAPI key not configured")

    url = "https://jsearch.p.rapidapi.com/search"
    headers = {
        "X-RapidAPI-Key": RAPIDAPI_KEY,
        "X-RapidAPI-Host": RAPIDAPI_HOST,
    }
    search_query = f"{query} in {location}" if location else query
    params = {"query": search_query, "page": "1", "num_pages": "1"}

    res = requests.get(url, headers=headers, params=params, timeout=8)
    if res.status_code != 200:
        raise Exception(f"RapidAPI status {res.status_code}")

    jobs = []
    for j in res.json().get("data", []):
        item = _normalize_job_item(
            title=j.get("job_title"),
            company=j.get("employer_name"),
            location=(
                j.get("job_location")
                or j.get("job_city")
                or j.get("job_country")
                or location
                or "Remote"
            ),
            employment_type=j.get("job_employment_type"),
            description=j.get("job_description"),
            posted_at=j.get("job_posted_at_datetime_utc"),
            apply_link=j.get("job_apply_link"),
        )
        if item:
            jobs.append(item)
    return jobs


def _fetch_jobs_from_remotive(query, location):
    # Public live jobs API without key.
    endpoint = "https://remotive.com/api/remote-jobs"
    search_value = f"{query} {location}".strip()
    params = {"search": search_value} if search_value else {}

    res = requests.get(endpoint, params=params, timeout=8)
    if res.status_code != 200:
        raise Exception(f"Remotive status {res.status_code}")

    jobs = []
    for j in res.json().get("jobs", []):
        item = _normalize_job_item(
            title=j.get("title"),
            company=j.get("company_name"),
            location=j.get("candidate_required_location") or location or "Remote",
            employment_type=j.get("job_type") or "Full-time",
            description=j.get("description"),
            posted_at=j.get("publication_date"),
            apply_link=j.get("url"),
        )
        if item:
            jobs.append(item)
    return jobs


# --------------------------------------------------
# SAFE FALLBACK ROADMAP (CRITICAL)
# --------------------------------------------------
def fallback_roadmap(career):
    return {
        "title": career,
        "description": f"Structured learning roadmap for {career}",
        "phases": [
            {
                "id": "phase_1",
                "title": "Foundations",
                "topics": [
                    {"title": "Core Concepts", "duration": "2 weeks"},
                    {"title": "Problem Solving", "duration": "2 weeks"}
                ]
            },
            {
                "id": "phase_2",
                "title": "Intermediate Skills",
                "topics": [
                    {"title": "Frameworks & Tools", "duration": "3 weeks"},
                    {"title": "Mini Projects", "duration": "2 weeks"}
                ]
            },
            {
                "id": "phase_3",
                "title": "Advanced & Projects",
                "topics": [
                    {"title": "System Design", "duration": "2 weeks"},
                    {"title": "Capstone Project", "duration": "3 weeks"}
                ]
            }
        ]
    }


# --------------------------------------------------
# OLLAMA ROADMAP GENERATOR
# --------------------------------------------------
def generate_ai_roadmap(career):
    prompt = f"""
Generate a JSON roadmap for {career}.

Rules:
- Beginner, Intermediate, Advanced phases
- Each phase must have 3–5 topics
- Include duration
- Output ONLY valid JSON

Format:
{{
  "phases": [
    {{
      "title": "",
      "topics": [
        {{ "title": "", "duration": "" }}
      ]
    }}
  ]
}}
"""

    try:
        result = subprocess.run(
            ["ollama", "run", "phi3", prompt],
            capture_output=True,
            text=True,
            timeout=35
        )

        raw = result.stdout.strip()

        # Try parsing JSON safely
        import json
        roadmap_json = json.loads(raw)

        return {
            "title": career,
            "description": f"AI-generated roadmap for {career}",
            "phases": roadmap_json.get("phases", [])
        }

    except Exception as e:
        print(f"❌ AI roadmap failed: {e}")
        return fallback_roadmap(career)


# --------------------------------------------------
# ROADMAP API (FIXED)
# --------------------------------------------------
@app.route("/generate-roadmap", methods=["POST"])
def generate_roadmap():
    data = request.json or {}

    # ✅ Accept BOTH keys
    career = data.get("career") or data.get("careerPath")

    if not career:
        return jsonify({"error": "Career is required"}), 400

    print(f"🧠 Generating roadmap for: {career}")

    roadmap = generate_ai_roadmap(career)

    return jsonify({"roadmap": roadmap})


# --------------------------------------------------
# JOB SEARCH API (UNCHANGED, STABLE)
# --------------------------------------------------
@app.route("/jobs", methods=["GET"])
def get_jobs():
    query = (request.args.get("query") or "software developer").strip()
    location = (request.args.get("location") or "").strip()

    provider_errors = []
    try:
        jobs = _fetch_jobs_from_rapidapi(query, location)
        if jobs:
            return jsonify({"jobs": jobs, "provider": "rapidapi"})
    except Exception as e:
        provider_errors.append(f"RapidAPI: {e}")
        print(f"⚠️ RapidAPI jobs failed: {e}")

    try:
        jobs = _fetch_jobs_from_remotive(query, location)
        if jobs:
            return jsonify({"jobs": jobs, "provider": "remotive"})
    except Exception as e:
        provider_errors.append(f"Remotive: {e}")
        print(f"⚠️ Remotive jobs failed: {e}")

    try:
        # Last attempt with broader query from remotive.
        jobs = _fetch_jobs_from_remotive(query, "")
        if jobs:
            return jsonify({"jobs": jobs, "provider": "remotive-broad"})
    except Exception as e:
        provider_errors.append(f"Remotive broad: {e}")
        print(f"⚠️ Remotive broad jobs failed: {e}")

    return jsonify(
        {
            "jobs": [],
            "fallback": True,
            "error": "Live jobs provider unavailable",
            "details": provider_errors,
        }
    )


# --------------------------------------------------
# HEALTH CHECK
# --------------------------------------------------
@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "healthy",
        "server": "Future Track Backend",
        "port": 5002
    })
@app.route("/suggest-careers", methods=["POST"])
def suggest_careers():
    data = request.json
    resume = data.get("resume", "")
    skills = data.get("skills", [])

    if not resume and not skills:
        return jsonify({"error": "Resume or skills required"}), 400

    # Static + AI-friendly career suggestions
    careers = [
        {
            "title": "Software Developer",
            "description": "Build applications and systems using programming languages.",
            "match": 90,
            "growth": "High Growth",
            "averageSalary": "$70,000 - $120,000",
            "reasons": [
                "Strong alignment with IT background",
                "High demand in job market",
                "Excellent long-term growth"
            ]
        },
        {
            "title": "Full Stack Developer",
            "description": "Work on frontend, backend, and databases.",
            "match": 85,
            "growth": "High Growth",
            "averageSalary": "$80,000 - $130,000",
            "reasons": [
                "Uses both frontend and backend skills",
                "High startup demand",
                "Wide project exposure"
            ]
        },
        {
            "title": "AI / ML Engineer",
            "description": "Build intelligent systems using data and ML models.",
            "match": 78,
            "growth": "Very High Growth",
            "averageSalary": "$90,000 - $150,000",
            "reasons": [
                "AI industry boom",
                "Future-proof career",
                "Strong research & industry demand"
            ]
        }
    ]

    return jsonify({
        "matchedCareers": careers
    })


# --------------------------------------------------
# MAIN
# --------------------------------------------------
if __name__ == "__main__":
    print("✅ Server running at http://localhost:5002")
    app.run(host="0.0.0.0", port=5002, debug=True)
