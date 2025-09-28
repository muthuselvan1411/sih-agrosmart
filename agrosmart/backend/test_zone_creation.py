#!/usr/bin/env python3
"""
Test script to demonstrate zone creation in the AgroSmart backend

Zone Creation Requirements:
- name: Zone name (required, 1-100 characters)
- code: Short code like "ZONE_A1" (required, 1-50 characters)
- location: GPS coordinates (optional) - {"lat": float, "lng": float}
- notes: Additional info (optional)

The backend automatically adds:
- farmer_id: From authenticated user
- is_active: True by default
- created_at: Current timestamp
- updated_at: Current timestamp
"""

import json
import requests
from datetime import datetime

# Configuration
API_BASE = "http://localhost:8000/api/v1"

def test_zone_creation():
    """Test creating zones with minimal required data"""
    
    print("=== Zone Creation Test ===\n")
    
    # 1. First, you need to authenticate (get a farmer token)
    print("1. Creating test farmer for authentication...")
    farmer_data = {
        "first_name": "Test",
        "last_name": "Farmer",
        "username": f"test_farmer_{int(datetime.now().timestamp())}",
        "password": "password123",
        "contact_info": {
            "phone": "1234567890",
            "email": "test@example.com",
            "address": "Test Address",
            "district": "Test District",
            "state": "Test State",
            "pincode": "123456"
        },
        "farm_details": {
            "farm_name": "Test Farm",
            "total_area_hectares": 5.0,
            "soil_type": "loamy",
            "water_source": ["bore well"],
            "location": {"lat": 28.6139, "lng": 77.2090}
        }
    }
    
    try:
        # Create farmer
        farmer_response = requests.post(f"{API_BASE}/farmers/", json=farmer_data)
        if farmer_response.status_code == 201:
            farmer = farmer_response.json()
            print(f"✅ Farmer created: {farmer['username']}")
            
            # Login to get token
            login_data = {
                "username": farmer['username'],
                "password": "password123"
            }
            login_response = requests.post(f"{API_BASE}/auth/login", json=login_data)
            
            if login_response.status_code == 200:
                token_data = login_response.json()
                token = token_data['access_token']
                headers = {"Authorization": f"Bearer {token}"}
                print(f"✅ Authentication successful")
                
                # 2. Now create zones with minimal data
                print("\n2. Creating zones with minimal required data...")
                
                zones_to_create = [
                    {
                        "name": "North Field",
                        "code": "ZONE_N1"
                        # Only required fields - location and notes are optional
                    },
                    {
                        "name": "South Greenhouse",
                        "code": "ZONE_S1",
                        "location": {"lat": 28.6139, "lng": 77.2090},
                        "notes": "Climate controlled greenhouse"
                    },
                    {
                        "name": "East Irrigation Zone",
                        "code": "ZONE_E1",
                        "location": {"lat": 28.6150, "lng": 77.2100},
                        "notes": "Drip irrigation system installed"
                    }
                ]
                
                created_zones = []
                for i, zone_data in enumerate(zones_to_create, 1):
                    print(f"\n  Creating Zone {i}: {zone_data['name']}")
                    print(f"  Required data: {json.dumps(zone_data, indent=4)}")
                    
                    zone_response = requests.post(f"{API_BASE}/zones/", 
                                                json=zone_data, 
                                                headers=headers)
                    
                    if zone_response.status_code == 201:
                        zone = zone_response.json()
                        created_zones.append(zone)
                        print(f"  ✅ Zone created successfully!")
                        print(f"  Zone ID: {zone['id']}")
                        print(f"  Full response: {json.dumps(zone, indent=4)}")
                    else:
                        print(f"  ❌ Failed to create zone: {zone_response.text}")
                
                # 3. List all zones for this farmer
                print(f"\n3. Listing all zones for farmer {farmer['username']}...")
                zones_response = requests.get(f"{API_BASE}/zones/", headers=headers)
                
                if zones_response.status_code == 200:
                    zones = zones_response.json()
                    print(f"✅ Found {len(zones)} zones:")
                    for zone in zones:
                        print(f"  - {zone['name']} ({zone['code']}) - ID: {zone['id']}")
                else:
                    print(f"❌ Failed to list zones: {zones_response.text}")
                
            else:
                print(f"❌ Login failed: {login_response.text}")
        else:
            print(f"❌ Farmer creation failed: {farmer_response.text}")
            
    except requests.exceptions.ConnectionError:
        print("❌ Connection Error: Make sure the backend server is running on localhost:8000")
    except Exception as e:
        print(f"❌ Error: {str(e)}")

def show_zone_schema():
    """Display the zone creation schema"""
    print("\n=== Zone Creation Schema ===")
    print("""
REQUIRED FIELDS:
├── name: string (1-100 characters)
│   └── Example: "North Field", "Greenhouse A"
└── code: string (1-50 characters)
    └── Example: "ZONE_N1", "GH_A", "FIELD_01"

OPTIONAL FIELDS:
├── location: object (GPS coordinates)
│   ├── lat: float (latitude)
│   └── lng: float (longitude)
│   └── Example: {"lat": 28.6139, "lng": 77.2090}
└── notes: string
    └── Example: "Drip irrigation installed"

AUTOMATICALLY ADDED BY BACKEND:
├── id: string (MongoDB ObjectId)
├── farmer_id: string (from authenticated user)
├── is_active: boolean (true by default)
├── created_at: datetime (current timestamp)
└── updated_at: datetime (current timestamp)

CURL EXAMPLE:
curl -X POST "http://localhost:8000/api/v1/zones/" \\
  -H "Content-Type: application/json" \\
  -H "Authorization: Bearer YOUR_TOKEN" \\
  -d '{
    "name": "Main Field",
    "code": "ZONE_M1",
    "location": {"lat": 28.6139, "lng": 77.2090},
    "notes": "Primary cultivation area"
  }'
""")

if __name__ == "__main__":
    show_zone_schema()
    
    user_input = input("\nDo you want to run the zone creation test? (y/n): ")
    if user_input.lower() in ['y', 'yes']:
        test_zone_creation()
    else:
        print("Test skipped. The schema above shows how to create zones.")