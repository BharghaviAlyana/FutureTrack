#!/usr/bin/env python3
"""
Test Enhanced Phase-Based Roadmap Generation
Tests the new detailed phase structure with multiple tasks per phase.
"""

import requests
import json

def test_phase_based_roadmaps():
    """Test the new phase-based roadmap structure"""
    print("🚀 Testing Enhanced Phase-Based Roadmaps")
    print("=" * 60)
    
    # Test profile
    test_profile = {
        "firstName": "Technical",
        "lastName": "User", 
        "education": {
            "college": {
                "branchOrStudy": "Computer Science Engineering",
                "boardOrDegree": "B.Tech"
            }
        },
        "skills": ["Python", "JavaScript", "React", "Node.js"],
        "experienceLevel": "intermediate"
    }
    
    test_career = "Full Stack Developer"
    
    print(f"🎯 Testing: {test_career}")
    print("-" * 40)
    
    try:
        response = requests.post(
            'http://127.0.0.1:5001/generate-roadmap',
            headers={'Content-Type': 'application/json'},
            json={
                'careerPath': test_career,
                'userProfile': test_profile
            },
            timeout=120
        )
        
        if response.status_code == 200:
            result_data = response.json()
            ai_result = result_data.get('result', '')
            
            if ai_result:
                try:
                    roadmap = json.loads(ai_result)
                    print(f"✅ Generated roadmap for {test_career}")
                    print(f"📚 Career: {roadmap.get('careerPath', 'N/A')}")
                    print(f"⏱️ Duration: {roadmap.get('totalDuration', 'N/A')}")
                    
                    phases = roadmap.get('phases', [])
                    print(f"🎯 Phases ({len(phases)}):")
                    
                    total_tasks = 0
                    for i, phase in enumerate(phases):
                        phase_title = phase.get('title', f'Phase {i+1}')
                        phase_goal = phase.get('goal', 'N/A')
                        phase_duration = phase.get('duration', 'N/A')
                        phase_status = phase.get('status', '⚪')
                        
                        # Count tasks in this phase
                        tasks = phase.get('tasks', [])
                        core_skills = phase.get('coreSkills', [])
                        technologies = phase.get('technologies', [])
                        projects = phase.get('projects', [])
                        
                        phase_task_count = len(tasks) + len(core_skills) + len(technologies) + len(projects)
                        total_tasks += phase_task_count
                        
                        print(f"\n{phase_status} {i+1}. {phase_title} ({phase_duration})")
                        print(f"   Goal: {phase_goal}")
                        print(f"   📋 Tasks: {len(tasks)}")
                        print(f"   🎓 Core Skills: {len(core_skills)}")
                        print(f"   🛠️  Technologies: {len(technologies)}")
                        print(f"   🚀 Projects: {len(projects)}")
                        print(f"   📊 Total Phase Tasks: {phase_task_count}")
                        
                        # Show task details
                        if tasks:
                            print("   Task Details:")
                            for j, task in enumerate(tasks[:3]):  # Show first 3 tasks
                                task_title = task.get('title', f'Task {j+1}')
                                task_type = task.get('type', 'learning')
                                task_duration = task.get('duration', 'N/A')
                                print(f"     • {task_title} [{task_type}] ({task_duration})")
                            if len(tasks) > 3:
                                print(f"     ... and {len(tasks) - 3} more tasks")
                    
                    print(f"\n📊 Roadmap Analysis:")
                    print(f"   • Total Phases: {len(phases)}")
                    print(f"   • Total Tasks Available for Scheduling: {total_tasks}")
                    print(f"   • Detailed Structure: {'✅' if total_tasks >= 30 else '❌'} (Expected 30+ tasks)")
                    print(f"   • Phase Progression: {'✅' if len(phases) >= 8 else '❌'} (Expected 8+ phases)")
                    
                    # Check for Full Stack specific phases
                    roadmap_text = json.dumps(roadmap).lower()
                    expected_phases = [
                        'programming', 'frontend', 'backend', 'database', 
                        'full stack', 'devops', 'testing', 'deployment'
                    ]
                    
                    found_phases = sum(1 for phase in expected_phases if phase in roadmap_text)
                    print(f"   • Full Stack Phases Present: {found_phases}/8 ({'✅' if found_phases >= 6 else '❌'})")
                    
                    # Check for multiple tasks per phase
                    avg_tasks_per_phase = total_tasks / len(phases) if phases else 0
                    print(f"   • Avg Tasks per Phase: {avg_tasks_per_phase:.1f} ({'✅' if avg_tasks_per_phase >= 3 else '❌'})")
                    
                    # Show sample phase for verification
                    if phases:
                        sample_phase = phases[0]
                        print(f"\n📋 Sample Phase Structure:")
                        print(f"   Title: {sample_phase.get('title', 'N/A')}")
                        print(f"   Goal: {sample_phase.get('goal', 'N/A')}")
                        print(f"   Core Skills: {sample_phase.get('coreSkills', [])}")
                        print(f"   Technologies: {sample_phase.get('technologies', [])}")
                        
                        sample_tasks = sample_phase.get('tasks', [])
                        if sample_tasks:
                            print(f"   Sample Tasks:")
                            for task in sample_tasks[:2]:
                                print(f"     • {task.get('title', 'N/A')} - {task.get('description', 'N/A')}")
                    
                    print(f"\n🎉 Enhanced Roadmap Structure: {'✅ PASSED' if total_tasks >= 30 and len(phases) >= 8 else '❌ NEEDS IMPROVEMENT'}")
                        
                except json.JSONDecodeError:
                    print(f"❌ Invalid JSON response")
                    print(f"Response: {ai_result[:500]}...")
            else:
                print(f"❌ Empty AI response")
        else:
            print(f"❌ HTTP {response.status_code}: {response.text}")
            
    except requests.exceptions.Timeout:
        print(f"⏰ Timeout generating roadmap")
    except Exception as e:
        print(f"❌ Error: {e}")
    
    print(f"\n🏁 Phase-Based Roadmap Test Complete!")

if __name__ == "__main__":
    test_phase_based_roadmaps()