from flask import Flask, request, jsonify
from flask_cors import CORS
import subprocess
import pdfplumber
import requests
import tempfile
import os

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes

@app.route("/health", methods=["GET"])
def health_check():
    return jsonify({"status": "healthy", "message": "Backend server is running"})

def call_ollama(prompt):
    try:
        print(f"🤖 Calling Ollama with prompt length: {len(prompt)}")
        result = subprocess.run(
            ["ollama", "run", "phi3"],  # only model name here
            input=prompt,               # pass the prompt through stdin
            capture_output=True,
            text=True,
            timeout=60  # Add timeout to prevent hanging
        )
        print(f"✅ Ollama response length: {len(result.stdout)}")
        return result.stdout.strip()
    except subprocess.TimeoutExpired:
        print("❌ Ollama call timed out")
        return None
    except Exception as e:
        print(f"❌ Ollama error: {e}")
        return None


@app.route("/analyze", methods=["POST"])
def analyze():
    try:
        print("📡 Received analyze request")
        data = request.json
        resume_link = data["resumeLink"]
        career_path = data.get("careerPath", "Software Developer")  # Default career path
        
        print(f"🎯 Career path: {career_path}")
        print(f"📄 Resume link: {resume_link}")

        # Handle test case or invalid resume link
        if not resume_link or not resume_link.startswith(('http://', 'https://')):
            # For testing purposes, use a sample resume text
            resume_text = f"Sample resume for testing {career_path} roadmap generation."
            print("🧪 Using test resume text")
        else:
            # Convert Google Drive link
            if "drive.google.com" in resume_link:
                file_id = resume_link.split("/d/")[1].split("/")[0]
                resume_link = f"https://drive.google.com/uc?export=download&id={file_id}"

            response = requests.get(resume_link)
            if response.status_code != 200:
                return jsonify({"error": "Failed to download resume"}), 400

            temp_pdf = tempfile.NamedTemporaryFile(delete=False, suffix=".pdf")
            temp_pdf.write(response.content)
            temp_pdf.close()

            resume_text = ""
            with pdfplumber.open(temp_pdf.name) as pdf:
                for page in pdf.pages:
                    if page.extract_text():
                        resume_text += page.extract_text()

            os.unlink(temp_pdf.name)

            if len(resume_text.strip()) < 100:
                return jsonify({"error": "Resume text too small or unreadable"}), 400

        prompt = f"""
Create a comprehensive learning roadmap for a {career_path} career based on the resume below.
Return ONLY valid JSON with no explanations or markdown.

Required JSON format:
{{
  "careerPath": "{career_path}",
  "overview": "Brief description of the career path and its scope",
  "modules": [
    {{
      "title": "Module Name (e.g., Foundation Concepts)",
      "duration": "Estimated time (e.g., 2-3 weeks)",
      "description": "What this module covers",
      "topics": [
        {{
          "title": "Specific Topic Name",
          "description": "Brief description of the topic",
          "resources": [
            {{ "type": "documentation", "title": "Resource Title", "url": "https://example.com" }},
            {{ "type": "tutorial", "title": "Tutorial Name", "url": "https://youtube.com/..." }},
            {{ "type": "course", "title": "Course Name", "url": "https://coursera.org/..." }},
            {{ "type": "book", "title": "Book Title", "url": "https://amazon.com/..." }}
          ]
        }}
      ],
      "projects": [
        {{
          "title": "Project Name",
          "description": "Detailed project description with specific requirements",
          "difficulty": "Beginner/Intermediate/Advanced",
          "technologies": ["tech1", "tech2", "tech3"]
        }}
      ]
    }}
  ]
}}

Instructions:
1. Create 4-6 progressive modules from beginner to advanced
2. Each module should have 3-5 specific topics
3. Provide real, working URLs for resources (documentation sites, popular tutorials, courses)
4. Include hands-on projects that build practical skills
5. Tailor the roadmap based on the current skill level shown in the resume
6. Focus on industry-relevant technologies and best practices for {career_path}

Resume Content:
{resume_text}
"""

        ai_output = call_ollama(prompt)

        if not ai_output:
            return jsonify({"error": "AI returned empty response"}), 500

        print("✅ Roadmap generated successfully")
        return jsonify({"result": ai_output})
    
    except Exception as e:
        print(f"❌ Error in analyze endpoint: {e}")
        return jsonify({"error": f"Internal server error: {str(e)}"}), 500

@app.route("/suggest-careers", methods=["POST"])
def suggest_careers():
    """Analyze user profile and suggest personalized career paths"""
    try:
        print("👤 Received career suggestion request")
        data = request.json
        user_profile = data.get("userProfile", {})
        
        # Extract profile information
        name = f"{user_profile.get('firstName', '')} {user_profile.get('lastName', '')}"
        education = user_profile.get('education', {})
        skills = user_profile.get('skills', [])
        
        print(f"🎯 Analyzing profile for: {name}")

        # Create a comprehensive prompt for career analysis
        prompt = f"""
Analyze this user profile and suggest 3-5 personalized career paths that best match their background, skills, and education.

User Profile:
- Name: {name}
- Age: {user_profile.get('age', 'N/A')}
- Education:
  * School: {education.get('schooling', {}).get('boardOrDegree', 'N/A')}
  * Intermediate: {education.get('intermediate', {}).get('branchOrStudy', 'N/A')}
  * College: {education.get('college', {}).get('branchOrStudy', 'N/A')} from {education.get('college', {}).get('instituteName', 'N/A')}
  * Degree: {education.get('college', {}).get('boardOrDegree', 'N/A')}
  * CGPA: {education.get('college', {}).get('percentageOrCGPA', 'N/A')}
- Work Experience: {user_profile.get('job', {}).get('company', 'N/A')} as {user_profile.get('job', {}).get('role', 'N/A')} ({user_profile.get('job', {}).get('experience', 'N/A')})
- Technical Skills: {', '.join(skills) if skills else 'Not specified'}

Return ONLY valid JSON with no explanations or markdown.

Required JSON format:
{{
  "analysis": "Brief analysis of the user's strengths and career potential based on their education and skills",
  "careers": [
    {{
      "title": "Career Title (e.g., Software Engineer)",
      "description": "Why this career fits the user's profile, education, and skills. Be specific about how their background aligns.",
      "match": 85,
      "growth": "High Growth",
      "reasons": [
        "Specific reason why this career matches their education/skills",
        "Another reason based on their background"
      ],
      "requiredSkills": ["Skill 1", "Skill 2", "Skill 3"],
      "averageSalary": "$70,000 - $120,000"
    }}
  ]
}}

Instructions:
1. Suggest 3-5 careers that truly match their educational background and skills
2. Calculate realistic match percentages based on alignment (70-95%)
3. Include growth prospects (High Growth, Moderate Growth, Stable)
4. Provide specific reasons why each career fits their education/experience
5. Consider their college branch/degree and technical skills heavily
6. Include realistic salary ranges for their location
7. Focus on careers that build upon their existing education and skills
"""

        ai_output = call_ollama(prompt)

        if not ai_output:
            return jsonify({"error": "AI returned empty response"}), 500

        print("✅ Career suggestions generated successfully")
        return jsonify({"result": ai_output})
    
    except Exception as e:
        print(f"❌ Error in career suggestion endpoint: {e}")
        return jsonify({"error": f"Internal server error: {str(e)}"}), 500

@app.route("/test-roadmap", methods=["POST"])
def test_roadmap():
    """Simple endpoint to test roadmap generation without resume"""
    data = request.json
    career_path = data.get("careerPath", "Software Developer")
    
    # Use a generic prompt for testing
    prompt = f"""
Create a comprehensive learning roadmap for a {career_path} career.
Return ONLY valid JSON with no explanations or markdown.

Required JSON format:
{{
  "careerPath": "{career_path}",
  "overview": "Brief description of the career path and its scope",
  "modules": [
    {{
      "title": "Module Name (e.g., Foundation Concepts)",
      "duration": "Estimated time (e.g., 2-3 weeks)",
      "description": "What this module covers",
      "topics": [
        {{
          "title": "Specific Topic Name",
          "description": "Brief description of the topic",
          "resources": [
            {{ "type": "documentation", "title": "Resource Title", "url": "https://example.com" }},
            {{ "type": "tutorial", "title": "Tutorial Name", "url": "https://youtube.com/..." }}
          ]
        }}
      ],
      "projects": [
        {{
          "title": "Project Name",
          "description": "Detailed project description with specific requirements",
          "difficulty": "Beginner",
          "technologies": ["tech1", "tech2"]
        }}
      ]
    }}
  ]
}}

Create 3-4 progressive modules from beginner to advanced for {career_path}.
"""
    
    ai_output = call_ollama(prompt)
    
    if not ai_output:
        return jsonify({"error": "AI returned empty response"}), 500
        
    return jsonify({"result": ai_output})

if __name__ == "__main__":
    app.run(host='127.0.0.1', port=5001, debug=True)
