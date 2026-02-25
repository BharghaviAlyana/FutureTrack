#!/usr/bin/env python3
"""
Test Enhanced Career → Roadmap → Task Scheduling Workflow
This tests the complete flow with modular, sequential task generation.
"""

import requests
import json

def test_career_to_roadmap_workflow():
    """Test the complete enhanced workflow"""
    print("🚀 Testing Enhanced Career → Roadmap → Task Workflow")
    print("=" * 60)
    
    # Test profile matching user's technical background
    test_profile = {
        "firstName": "Test",
        "lastName": "User",
        "education": {
            "college": {
                "branchOrStudy": "Computer Science Engineering",
                "boardOrDegree": "B.Tech",
                "instituteName": "Test University",
                "percentageOrCGPA": "8.5"
            }
        },
        "skills": [
            "Flutter", "React.js", "Node.js", "Django", "Flask", 
            "Firebase", "AWS", "MongoDB", "MySQL", "Python", "JavaScript"
        ],
        "experienceLevel": "intermediate"
    }
    
    # Test careers that should align with technical skills
    test_careers = [
        "Full Stack Developer",
        "Mobile App Developer", 
        "Cloud Developer"
    ]
    
    for career in test_careers:
        print(f"\n🎯 Testing: {career}")
        print("-" * 40)
        
        # Test the new generate-roadmap endpoint
        try:
            response = requests.post(
                'http://127.0.0.1:5001/generate-roadmap',
                headers={'Content-Type': 'application/json'},
                json={
                    'careerPath': career,
                    'userProfile': test_profile
                },
                timeout=120  # Match server timeout
            )
            
            if response.status_code == 200:
                result_data = response.json()
                ai_result = result_data.get('result', '')
                
                if ai_result:
                    try:
                        roadmap = json.loads(ai_result)
                        print(f"✅ Generated roadmap for {career}")
                        print(f"📚 Career: {roadmap.get('careerPath', 'N/A')}")
                        print(f"⏱️ Duration: {roadmap.get('totalDuration', 'N/A')}")
                        
                        modules = roadmap.get('modules', [])
                        print(f"📖 Modules ({len(modules)}):")
                        
                        for i, module in enumerate(modules):
                            module_title = module.get('title', f'Module {i+1}')
                            module_duration = module.get('duration', 'N/A')
                            topics = module.get('topics', [])
                            
                            print(f"  {i+1}. {module_title} ({module_duration})")
                            print(f"     📋 Topics: {len(topics)}")
                            
                            # Check for sequential structure
                            total_mini_tasks = 0
                            for topic in topics:
                                mini_tasks = topic.get('miniTasks', [])
                                total_mini_tasks += len(mini_tasks)
                            
                            print(f"     ✅ Mini-tasks: {total_mini_tasks}")
                            
                            # Check if project exists
                            project = module.get('project')
                            if project:
                                print(f"     🚀 Project: {project.get('title', 'N/A')}")
                        
                        # Validate roadmap structure
                        print(f"\n📊 Roadmap Analysis:")
                        print(f"   • Sequential modules: {'✅' if len(modules) >= 3 else '❌'}")
                        print(f"   • Topics with tasks: {'✅' if total_mini_tasks > 0 else '❌'}")
                        print(f"   • Projects included: {'✅' if any(m.get('project') for m in modules) else '❌'}")
                        
                        # Check for career-specific content
                        roadmap_text = json.dumps(roadmap).lower()
                        career_specific = False
                        
                        if career == "Full Stack Developer":
                            career_specific = any(term in roadmap_text for term in 
                                ['frontend', 'backend', 'database', 'api', 'react', 'node'])
                        elif career == "Mobile App Developer":
                            career_specific = any(term in roadmap_text for term in 
                                ['mobile', 'flutter', 'android', 'ios', 'app', 'ui'])
                        elif career == "Cloud Developer":
                            career_specific = any(term in roadmap_text for term in 
                                ['cloud', 'aws', 'docker', 'kubernetes', 'devops'])
                        
                        print(f"   • Career-specific content: {'✅' if career_specific else '❌'}")
                        print(f"   • Skills alignment: {'✅' if 'flutter' in roadmap_text or 'react' in roadmap_text else '❌'}")
                        
                    except json.JSONDecodeError:
                        print(f"❌ Invalid JSON response for {career}")
                        print(f"Response: {ai_result[:200]}...")
                else:
                    print(f"❌ Empty AI response for {career}")
            else:
                print(f"❌ HTTP {response.status_code}: {response.text}")
                
        except requests.exceptions.Timeout:
            print(f"⏰ Timeout generating roadmap for {career}")
        except Exception as e:
            print(f"❌ Error testing {career}: {e}")
    
    print(f"\n🏁 Enhanced Workflow Test Complete!")
    print("=" * 60)

if __name__ == "__main__":
    test_career_to_roadmap_workflow()