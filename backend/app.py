from flask import Flask, request, jsonify
import subprocess

app = Flask(__name__)

def generate_roadmap(career):
    prompt = f"""
    Create a clear step-by-step learning roadmap for becoming a {career}.
    Include:
    - Skills
    - Tools
    - Beginner to Advanced levels
    """

    result = subprocess.run(
        ["ollama", "run", "phi3", prompt],
        capture_output=True,
        text=True
    )

    return result.stdout.strip()

@app.route("/generate-roadmap", methods=["POST"])
def roadmap():
    data = request.json
    career = data.get("career")

    roadmap_text = generate_roadmap(career)

    return jsonify({
        "career": career,
        "roadmap": roadmap_text
    })

if __name__ == "__main__":
    app.run(debug=True)
