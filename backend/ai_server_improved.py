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
        else:
            # Download and extract text from PDF
            try:
                response = requests.get(resume_link)
                response.raise_for_status()
                
                # Save to temporary file
                with tempfile.NamedTemporaryFile(delete=False, suffix='.pdf') as temp_file:
                    temp_file.write(response.content)
                    temp_path = temp_file.name
                
                # Extract text from PDF
                with pdfplumber.open(temp_path) as pdf:
                    resume_text = ''
                    for page in pdf.pages:
                        resume_text += page.extract_text() or ''
                
                # Clean up temporary file
                os.unlink(temp_path)
                
                print(f"✅ Extracted {len(resume_text)} characters from PDF")
            except Exception as e:
                print(f"❌ Error processing PDF: {e}")
                resume_text = "Error extracting resume content. Using fallback analysis."

        # Create a prompt for the Ollama model
        prompt = f"""
Analyze this resume and create a comprehensive learning roadmap for a {career_path} career.

Resume Content:
{resume_text[:2000]}  # Limit resume text to prevent token overflow

Create a personalized roadmap based on the resume content and target career path.
Return ONLY valid JSON with no explanations or markdown.

Required JSON format:
{{
  "careerPath": "{career_path}",
  "overview": "Brief description tailored to the user's background",
  "currentSkillsAssessment": "Analysis of skills from resume",
  "modules": [
    {{
      "title": "Module Name",
      "duration": "Time estimate",
      "description": "Module overview",
      "topics": [
        {{
          "title": "Topic Name",
          "description": "Topic description",
          "resources": [
            {{"type": "course", "title": "Resource Title", "url": "https://example.com"}}
          ]
        }}
      ]
    }}
  ]
}}

Create 3-4 modules from current skills to {career_path} proficiency.
"""

        # Call Ollama
        ai_output = call_ollama(prompt)

        if not ai_output:
            return jsonify({"error": "AI returned empty response"}), 500

        print("✅ Analysis completed successfully")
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
        
        # Extract profile information with better error handling
        name = f"{user_profile.get('firstName', '')} {user_profile.get('lastName', '')}".strip()
        education = user_profile.get('education', {})
        skills = user_profile.get('skills', [])
        job_info = user_profile.get('job', {})
        
        # Extract education details safely
        college_info = education.get('college', {})
        college_branch = college_info.get('branchOrStudy', 'N/A')
        college_degree = college_info.get('boardOrDegree', 'N/A')
        college_name = college_info.get('instituteName', 'N/A')
        college_cgpa = college_info.get('percentageOrCGPA', 'N/A')
        
        intermediate_info = education.get('intermediate', {})
        intermediate_branch = intermediate_info.get('branchOrStudy', 'N/A')
        
        print(f"🎯 Analyzing profile for: {name}")
        print(f"📚 Education: {college_degree} in {college_branch}")
        print(f"💻 Skills: {', '.join(skills) if skills else 'No skills specified'}")

        # Create a comprehensive prompt for career analysis
        prompt = f"""
You are an expert career counselor. Analyze this user's profile and suggest 3-5 career paths that STRONGLY align with their educational background, technical skills, and experience.

CRITICAL: Base suggestions primarily on:
1. Their college degree/branch of study
2. Their technical skills
3. Their work experience (if any)
4. Their academic performance

User Profile Analysis:
===================
EDUCATION:
- College Degree: {college_degree}
- Branch/Study: {college_branch}
- Institution: {college_name}
- Academic Performance: {college_cgpa} CGPA/Percentage
- Intermediate: {intermediate_branch}

TECHNICAL SKILLS: {', '.join(skills) if skills else 'No technical skills specified'}

WORK EXPERIENCE:
- Company: {job_info.get('company', 'No work experience')}
- Role: {job_info.get('role', 'N/A')}
- Experience: {job_info.get('experience', 'N/A')}

PERSONAL INFO:
- Name: {name}
- Age: {user_profile.get('age', 'N/A')}

TASK: Suggest careers that are DIRECTLY RELEVANT to their education and skills. Focus on:
- If Computer Science/IT: Software engineering, data analysis, web development, cybersecurity
- If Business/Management: Business analyst, project manager, consultant, product manager  
- If Engineering: Technical roles in their specialization
- If Arts/Science: Education, research, specialized industry roles

Return ONLY valid JSON (no markdown formatting):

{{
  "analysis": "Brief analysis focusing on how their education and skills align with career opportunities",
  "careers": [
    {{
      "title": "Specific career title that matches their field of study",
      "description": "Explain how their college degree/branch and technical skills make them suitable for this role",
      "match": 88,
      "growth": "High Growth",
      "reasons": [
        "Direct alignment with their {college_branch} background",
        "Their skills in {', '.join(skills[:3]) if skills else 'technical areas'} are highly relevant"
      ],
      "requiredSkills": ["Skill based on their education", "Skill they already have", "Skill to develop"],
      "averageSalary": "$65,000 - $110,000"
    }}
  ]
}}

IMPORTANT RULES:
1. Match percentages should be 75-95% for truly aligned careers
2. Focus heavily on their college degree/branch of study  
3. Prioritize careers that use their stated technical skills
4. Provide specific salary ranges for entry-level to mid-level positions
5. Explain WHY each career matches their specific background
6. If they have CS/IT education, suggest software engineering, data analysis, etc.
7. If they have business education, suggest business analyst, project management, etc.
8. If skills are limited, suggest entry-level positions in their field of study
9. Consider their intermediate education background as well
10. Match careers to their actual education level and experience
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