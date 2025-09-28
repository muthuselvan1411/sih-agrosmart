#!/bin/bash
# Zone Creation Examples for AgroSmart Backend

API="http://localhost:8000/api/v1"

echo "=== AgroSmart Zone Creation Guide ==="
echo ""

echo "STEP 1: Create and authenticate a farmer first"
echo "----------------------------------------"

# Create farmer
echo "Creating farmer..."
FARMER_JSON=$(curl -s -X POST "$API/farmers/" \
  -H "Content-Type: application/json" \
  -d '{
    "first_name": "John",
    "last_name": "Doe", 
    "username": "john_farmer_'$(date +%s)'",
    "password": "password123",
    "contact_info": {
      "phone": "9876543210",
      "email": "john@example.com",
      "address": "123 Farm Road",
      "district": "Rural District",
      "state": "Farm State",
      "pincode": "123456"
    },
    "farm_details": {
      "farm_name": "Doe Farms",
      "total_area_hectares": 10.0,
      "soil_type": "loamy",
      "water_source": ["bore well", "rain water"],
      "location": {"lat": 28.6139, "lng": 77.2090}
    }
  }')

# Extract username
USERNAME=$(echo "$FARMER_JSON" | jq -r '.username')
echo "Farmer created: $USERNAME"

# Login to get token
echo "Logging in..."
TOKEN_JSON=$(curl -s -X POST "$API/auth/login" \
  -H "Content-Type: application/json" \
  -d '{
    "username": "'$USERNAME'",
    "password": "password123"
  }')

TOKEN=$(echo "$TOKEN_JSON" | jq -r '.access_token')
echo "Token obtained: ${TOKEN:0:20}..."

echo ""
echo "STEP 2: Create zones (only name and code required!)"
echo "------------------------------------------------"

# Zone 1: Minimal data - only required fields
echo "Creating Zone 1 with minimal data..."
ZONE1=$(curl -s -X POST "$API/zones/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "name": "North Field",
    "code": "ZONE_N1"
  }')
echo "Zone 1 created:"
echo "$ZONE1" | jq .

echo ""

# Zone 2: With location
echo "Creating Zone 2 with location..."
ZONE2=$(curl -s -X POST "$API/zones/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "name": "South Greenhouse",
    "code": "ZONE_S1",
    "location": {"lat": 28.6150, "lng": 77.2100}
  }')
echo "Zone 2 created:"
echo "$ZONE2" | jq .

echo ""

# Zone 3: With all optional fields
echo "Creating Zone 3 with all fields..."
ZONE3=$(curl -s -X POST "$API/zones/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "name": "East Irrigation Zone",
    "code": "ZONE_E1", 
    "location": {"lat": 28.6160, "lng": 77.2110},
    "notes": "Drip irrigation system with automated controls"
  }')
echo "Zone 3 created:"
echo "$ZONE3" | jq .

echo ""
echo "STEP 3: List all zones for verification"
echo "------------------------------------"
curl -s -X GET "$API/zones/" \
  -H "Authorization: Bearer $TOKEN" | jq .

echo ""
echo "=== SUMMARY ==="
echo "✅ Zone creation requires only 2 fields:"
echo "   - name: The zone name (1-100 characters)"
echo "   - code: Short identifier like 'ZONE_A1' (1-50 characters)"
echo ""
echo "📍 Optional fields:"
echo "   - location: GPS coordinates {lat: float, lng: float}"
echo "   - notes: Additional information"
echo ""
echo "🔧 Backend automatically adds:"
echo "   - id, farmer_id, is_active, created_at, updated_at"