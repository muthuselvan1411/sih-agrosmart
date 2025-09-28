"""
Sample data initialization script for AgroSmart backend

This script creates sample zones and sensor data for testing the dashboard.
Run this script to populate your MongoDB database with test data.

Usage:
python sample_data_init.py
"""

import asyncio
from datetime import datetime, timedelta
from motor.motor_asyncio import AsyncIOMotorClient
import random

# MongoDB connection
MONGODB_URL = "mongodb://localhost:27017"
DATABASE_NAME = "agrosmart"

async def create_sample_data():
    """Create sample zones and sensor data"""
    
    # Connect to MongoDB
    client = AsyncIOMotorClient(MONGODB_URL)
    db = client[DATABASE_NAME]
    
    print("🌱 Creating sample data for AgroSmart...")
    
    # Sample zones data
    sample_zones = [
        {
            "id": "zone_1",
            "name": "Tomato Field A",
            "crop_type": "Tomatoes",
            "area": 100,
            "location": "North Field",
            "soil_moisture_threshold": 30,
            "temperature_threshold": 25,
            "humidity_threshold": 60,
            "created_at": datetime.utcnow()
        },
        {
            "id": "zone_2", 
            "name": "Wheat Field B",
            "crop_type": "Wheat",
            "area": 150,
            "location": "South Field",
            "soil_moisture_threshold": 25,
            "temperature_threshold": 22,
            "humidity_threshold": 55,
            "created_at": datetime.utcnow()
        },
        {
            "id": "zone_3",
            "name": "Corn Field C",
            "crop_type": "Corn",
            "area": 200,
            "location": "East Field", 
            "soil_moisture_threshold": 35,
            "temperature_threshold": 28,
            "humidity_threshold": 65,
            "created_at": datetime.utcnow()
        },
        {
            "id": "zone_4",
            "name": "Lettuce Greenhouse",
            "crop_type": "Lettuce",
            "area": 50,
            "location": "Greenhouse 1",
            "soil_moisture_threshold": 40,
            "temperature_threshold": 20,
            "humidity_threshold": 70,
            "created_at": datetime.utcnow()
        }
    ]
    
    # Clear existing data
    await db.zones.delete_many({})
    await db.sensor_data.delete_many({})
    
    # Insert sample zones
    result = await db.zones.insert_many(sample_zones)
    print(f"✅ Created {len(result.inserted_ids)} sample zones")
    
    # Generate sample sensor data for the last 24 hours
    sensor_data = []
    now = datetime.utcnow()
    
    for zone in sample_zones:
        zone_id = zone["id"]
        
        # Generate 48 data points (every 30 minutes for 24 hours)
        for i in range(48):
            timestamp = now - timedelta(minutes=30 * i)
            
            # Generate realistic sensor values with some variation
            base_temp = 20 + random.uniform(-5, 10)
            base_humidity = 50 + random.uniform(-20, 30)
            base_soil_moisture = 40 + random.uniform(-20, 40)
            base_water_level = 70 + random.uniform(-30, 20)
            
            sensor_reading = {
                "zone_id": zone_id,
                "temperature": round(base_temp + random.uniform(-2, 2), 1),
                "humidity": max(0, min(100, round(base_humidity + random.uniform(-5, 5), 1))),
                "soil_moisture": max(0, min(100, round(base_soil_moisture + random.uniform(-10, 10), 1))),
                "water_level": max(0, min(100, round(base_water_level + random.uniform(-10, 10), 1))),
                "timestamp": timestamp
            }
            
            sensor_data.append(sensor_reading)
    
    # Insert sensor data
    if sensor_data:
        result = await db.sensor_data.insert_many(sensor_data)
        print(f"✅ Created {len(result.inserted_ids)} sensor data points")
    
    print("\n🎉 Sample data initialization complete!")
    print("\nSample zones created:")
    for zone in sample_zones:
        print(f"  - {zone['name']} ({zone['id']}): {zone['crop_type']}")
    
    print(f"\nGenerated sensor data from {now - timedelta(hours=24)} to {now}")
    print("\nYou can now:")
    print("1. Start your FastAPI backend: python main.py")
    print("2. Open your Flutter app to see the dashboard")
    print("3. Use ESP32 devices to send real sensor data")
    
    # Close connection
    client.close()

if __name__ == "__main__":
    asyncio.run(create_sample_data())