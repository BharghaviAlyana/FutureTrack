import json
import requests

# Test the career suggestion API with a technical profile
test_profile = {
    "firstName": "Mahesh",
    "lastName": "Alyana", 
    "age": "22",
    "education": {
        "college": {
            "branchOrStudy": "CSE",
            "boardOrDegree": "B.Tech",
            "instituteName": "Tech University",
            "percentageOrCGPA": "8.5"
        },
        "intermediate": {
            "branchOrStudy": "Science"
        }
    },
    "skills": ["flutter", "node.js", "React.js", "Django", "Flask", "Firebase", "AWS", "MongoDB", "MySQL"],
    "job": {
        "company": "Tech Corp",
        "role": "Software Intern",
        "experience": "1 year"
    }
}

try:
    print("🧪 Testing career suggestions API...")
    print(f"📋 Profile: {test_profile['firstName']} {test_profile['lastName']}")
    print(f"📚 Education: {test_profile['education']['college']['boardOrDegree']} in {test_profile['education']['college']['branchOrStudy']}")
    print(f"💻 Skills: {', '.join(test_profile['skills'])}")
    
    response = requests.post(
        "http://127.0.0.1:5001/suggest-careers",
        headers={"Content-Type": "application/json"},
        json={"userProfile": test_profile},
        timeout=60
    )
    
    print(f"\n📡 Response Status: {response.status_code}")
    
    if response.status_code == 200:
        data = response.json()
        print("✅ Success! Raw response:")
        print(json.dumps(data, indent=2))
        
        if "result" in data:
            try:
                result = json.loads(data["result"])
                print(f"\n🎯 Parsed {len(result.get('careers', []))} career suggestions:")
                
                for i, career in enumerate(result.get('careers', []), 1):
                    print(f"\n{i}. {career.get('title', 'Unknown')}")
                    print(f"   Match: {career.get('match', 0)}%")
                    print(f"   Description: {career.get('description', 'No description')}")
                    print(f"   Reasons: {career.get('reasons', [])}")
                    
            except json.JSONDecodeError as e:
                print(f"❌ Failed to parse AI response: {e}")
                print(f"Raw AI output: {data['result']}")
        else:
            print("❌ No result in response")
    else:
        print(f"❌ Error: {response.status_code}")
        print(f"Response: {response.text}")
        
except requests.exceptions.RequestException as e:
    print(f"❌ Connection error: {e}")
except Exception as e:
    print(f"❌ Unexpected error: {e}")