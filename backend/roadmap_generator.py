from flask import Flask, request, jsonify
from flask_cors import CORS
import logging
from datetime import datetime

# ✨ IMPROVED: Better logging setup
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)  # IMPORTANT for Flutter Web / Chrome

print("=" * 60)
print("🚀 AI Planner/Roadmap Server Starting...")
print(f"⏰ Start time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
print("=" * 60)


# ✨ NEW: Better error handling middleware
@app.before_request
def log_request():
    logger.info(f"📡 {request.method} {request.path}")
    if request.method == "POST":
        logger.info(f"   Content-Type: {request.content_type}")
        logger.info(f"   Body: {request.get_json()}")


@app.after_request
def log_response(response):
    logger.info(f"   Response: {response.status_code}")
    return response


# ✨ NEW: Error handlers
@app.errorhandler(400)
def bad_request(error):
    return jsonify({"error": "Bad request", "details": str(error)}), 400


@app.errorhandler(500)
def server_error(error):
    logger.error(f"Server error: {error}")
    return jsonify({"error": "Internal server error", "details": str(error)}), 500


# -------------------------------
# HEALTH CHECK
# -------------------------------
@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "status": "AI Planner Server Running",
        "timestamp": datetime.now().isoformat(),
        "endpoints": {
            "/health": "GET - Health check",
            "/suggest-careers": "POST - Get career suggestions",
            "/generate-roadmap": "POST - Generate career roadmap",
        }
    })


@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "healthy",
        "message": "AI Planner Server is running",
        "timestamp": datetime.now().isoformat(),
    })


# ✨ IMPROVED: Better career suggestions endpoint
@app.route("/suggest-careers", methods=["POST"])
def suggest_careers():
    try:
        data = request.get_json()
        
        # ✨ BETTER VALIDATION: Accept both old and new formats
        if not data:
            logger.error("❌ No JSON data in request")
            return jsonify({"error": "Request body is missing"}), 400
        
        # ✨ IMPROVED: Log what we received
        logger.info(f"📥 Received data: {list(data.keys())}")
        
        # Accept either 'skills' (from old format) or 'userProfile.skills' (from new format)
        skills = data.get("skills", [])
        if not skills and "userProfile" in data:
            user_profile = data.get("userProfile", {})
            skills = user_profile.get("skills", [])
        
        if not skills:
            logger.warning("⚠️ No skills provided, using empty list")
            skills = []
        
        logger.info(f"🎯 Skills received: {skills}")
        
        # ✨ IMPROVED: Better career suggestions
        careers = [
            {
                "id": 1,
                "title": "Software Developer",
                "description": "Build applications and systems using programming languages. Perfect match for your IT background.",
                "match": 90,
                "growth": "High Growth",
                "averageSalary": "$70,000 - $120,000",
                "reasons": [
                    "Strong alignment with IT education",
                    "High demand in current job market",
                    "Excellent growth opportunities"
                ]
            },
            {
                "id": 2,
                "title": "Full Stack Developer",
                "description": "Build complete web applications using frontend and backend technologies.",
                "match": 88,
                "growth": "High Growth",
                "averageSalary": "$75,000 - $130,000",
                "reasons": [
                    "Combining frontend and backend skills",
                    "High market demand",
                    "Competitive salaries"
                ]
            },
            {
                "id": 3,
                "title": "Data Scientist",
                "description": "Analyze data to extract insights using ML and statistics.",
                "match": 85,
                "growth": "Very High Growth",
                "averageSalary": "$80,000 - $140,000",
                "reasons": [
                    "AI & ML demand increasing rapidly",
                    "Data-driven industries growing",
                    "Premium salaries"
                ]
            },
            {
                "id": 4,
                "title": "UI/UX Designer",
                "description": "Design user-friendly and aesthetic interfaces.",
                "match": 80,
                "growth": "High Growth",
                "averageSalary": "$60,000 - $100,000",
                "reasons": [
                    "Strong demand in startups",
                    "Creative + technical role",
                    "Growing field"
                ]
            },
            {
                "id": 5,
                "title": "Mobile App Developer",
                "description": "Build cross-platform mobile apps using Flutter or native SDKs.",
                "match": 82,
                "growth": "High Growth",
                "averageSalary": "$70,000 - $120,000",
                "reasons": [
                    "Mobile-first world",
                    "Cross-platform development",
                    "High demand"
                ]
            }
        ]
        
        logger.info(f"✅ Returning {len(careers)} career suggestions")
        return jsonify({"careers": careers})
    
    except Exception as e:
        logger.error(f"❌ Error in suggest_careers: {e}")
        return jsonify({"error": str(e)}), 500


# ✨ IMPROVED: Better roadmap generation
@app.route("/generate-roadmap", methods=["POST"])
def generate_roadmap():
    try:
        data = request.get_json()
        
        # ✨ BETTER VALIDATION: Accept multiple field names
        if not data:
            logger.error("❌ No JSON data in request")
            return jsonify({"error": "Request body is missing"}), 400
        
        logger.info(f"📥 Received roadmap request with fields: {list(data.keys())}")
        
        # ✨ IMPROVED: Accept both 'career' and 'careerPath' field names
        career = data.get("career") or data.get("careerPath")
        
        if not career:
            logger.error("❌ No career or careerPath field found")
            return jsonify({"error": "career or careerPath field is required"}), 400
        
        logger.info(f"🎯 Generating roadmap for: {career}")
        
        # ✨ IMPROVED: Better roadmap structure
        roadmap = {
            "title": career,
            "description": f"Step by step guide to becoming a {career.lower()}",
            "phases": [
                {
                    "id": "phase_1",
                    "title": "Foundations",
                    "description": f"Core basics required for {career}",
                    "topics": [
                        {
                            "id": "foundation_1",
                            "title": "Introduction",
                            "description": "Understand the career path and industry landscape",
                            "type": "core",
                            "estimatedTime": "1 week",
                            "resources": [
                                {
                                    "title": "Career Overview",
                                    "type": "article",
                                    "url": "https://www.geeksforgeeks.org/",
                                    "isFree": True,
                                },
                                {
                                    "title": "Industry Guide",
                                    "type": "video",
                                    "url": "https://www.youtube.com/",
                                    "isFree": True,
                                }
                            ]
                        },
                        {
                            "id": "foundation_2",
                            "title": "Basic Concepts",
                            "description": "Learn fundamental concepts in the field",
                            "type": "core",
                            "estimatedTime": "2 weeks",
                            "resources": [
                                {
                                    "title": "Fundamentals Roadmap",
                                    "type": "roadmap",
                                    "url": "https://roadmap.sh/",
                                    "isFree": True,
                                }
                            ]
                        }
                    ]
                },
                {
                    "id": "phase_2",
                    "title": "Core Skills",
                    "description": f"Essential skills for becoming a {career}",
                    "topics": [
                        {
                            "id": "skills_1",
                            "title": "Problem Solving",
                            "description": "Develop strong problem-solving abilities",
                            "type": "core",
                            "estimatedTime": "3 weeks",
                            "resources": [
                                {
                                    "title": "LeetCode Problems",
                                    "type": "article",
                                    "url": "https://leetcode.com/",
                                    "isFree": False,
                                },
                                {
                                    "title": "GeeksforGeeks",
                                    "type": "article",
                                    "url": "https://www.geeksforgeeks.org/",
                                    "isFree": True,
                                }
                            ]
                        },
                        {
                            "id": "skills_2",
                            "title": "Tools & Frameworks",
                            "description": "Master industry-standard tools",
                            "type": "core",
                            "estimatedTime": "4 weeks",
                            "resources": [
                                {
                                    "title": "Official Documentation",
                                    "type": "article",
                                    "url": "https://www.freecodecamp.org/",
                                    "isFree": True,
                                }
                            ]
                        }
                    ]
                },
                {
                    "id": "phase_3",
                    "title": "Advanced Level",
                    "description": "Advanced concepts and real-world projects",
                    "topics": [
                        {
                            "id": "advanced_1",
                            "title": "System Design",
                            "description": "Learn to design scalable systems",
                            "type": "core",
                            "estimatedTime": "4 weeks",
                            "resources": [
                                {
                                    "title": "System Design Guide",
                                    "type": "article",
                                    "url": "https://github.com/",
                                    "isFree": True,
                                }
                            ]
                        }
                    ]
                },
                {
                    "id": "phase_4",
                    "title": "Projects & Career Prep",
                    "description": "Portfolio, GitHub, resume & interview prep",
                    "topics": [
                        {
                            "id": "career_1",
                            "title": "Capstone Project",
                            "description": "Build a comprehensive project for your portfolio",
                            "type": "core",
                            "estimatedTime": "4-6 weeks",
                            "resources": [
                                {
                                    "title": "GitHub Guide",
                                    "type": "article",
                                    "url": "https://github.com/",
                                    "isFree": True,
                                }
                            ]
                        }
                    ]
                }
            ]
        }
        
        logger.info(f"✅ Roadmap generated with {len(roadmap['phases'])} phases")
        return jsonify({"roadmap": roadmap})
    
    except Exception as e:
        logger.error(f"❌ Error in generate_roadmap: {e}")
        return jsonify({"error": str(e)}), 500


if __name__ == "__main__":
    print("\n" + "=" * 60)
    print("✅ Server is ready!")
    print("📍 Running on: http://localhost:5001")
    print("🔗 Test endpoints:")
    print("   - Health: http://localhost:5001/health")
    print("   - Home: http://localhost:5001/")
    print("=" * 60)
    print("\n🔧 Make sure:")
    print("   1. Port 5001 is not blocked by firewall")
    print("   2. CORS is enabled for Flask")
    print("   3. You have Flask installed: pip install flask flask-cors")
    print("\n" + "=" * 60 + "\n")
    
    app.run(host="0.0.0.0", port=5001, debug=True)