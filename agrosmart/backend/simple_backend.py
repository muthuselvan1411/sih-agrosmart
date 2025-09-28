"""
Simple working FastAPI server for testing
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime
import uvicorn

app = FastAPI(title="AgroSmart Simple Server", version="1.0.0")

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def root():
    return {"message": "AgroSmart Backend is running!", "timestamp": datetime.utcnow()}

@app.get("/health")
async def health_check():
    return {"status": "healthy", "message": "Backend server is running"}

@app.get("/api/v1/health")
async def api_health_check():
    return {"status": "healthy", "api_version": "v1"}

# Simple sensor data endpoints
@app.post("/api/v1/sensor-data/")
async def receive_sensor_data(data: dict):
    print(f"Received sensor data: {data}")
    return {
        "status": "success",
        "message": "Sensor data received",
        "data": data,
        "timestamp": datetime.utcnow()
    }

@app.get("/api/v1/sensor-data/dashboard")
async def get_dashboard_data():
    # Return sample dashboard data
    sample_zones = [
        {
            "zone_id": "zone_1",
            "name": "Tomato Field A",
            "crop_type": "Tomatoes",
            "area": 100,
            "location": "North Field",
            "current_temperature": 25.5,
            "current_humidity": 65.0,
            "current_soil_moisture": 45.0,
            "current_water_level": 78.0,
            "last_updated": datetime.utcnow().isoformat(),
            "status": "online"
        },
        {
            "zone_id": "zone_2",
            "name": "Corn Field B",
            "crop_type": "Corn",
            "area": 150,
            "location": "South Field",
            "current_temperature": 24.8,
            "current_humidity": 58.0,
            "current_soil_moisture": 52.0,
            "current_water_level": 65.0,
            "last_updated": datetime.utcnow().isoformat(),
            "status": "online"
        }
    ]
    
    return {
        "status": "success",
        "zones": sample_zones,
        "total_zones": len(sample_zones),
        "online_zones": len([z for z in sample_zones if z["status"] == "online"]),
        "offline_zones": len([z for z in sample_zones if z["status"] == "offline"])
    }

# Simple irrigation pods endpoint
@app.get("/api/v1/irrigation/pods")
async def get_irrigation_pods():
    return [
        {
            "pod_id": "pod_1",
            "zone": "Zone 1",
            "name": "Tomato Field",
            "status": "active",
            "valve_status": "closed",
            "is_active": True
        },
        {
            "pod_id": "pod_2", 
            "zone": "Zone 2",
            "name": "Corn Field",
            "status": "active",
            "valve_status": "open",
            "is_active": True
        }
    ]

# Simple crops endpoint
@app.get("/api/v1/crops/")
async def get_crops():
    return [
        {
            "id": "crop_1",
            "name": "Tomatoes",
            "variety": "Cherry Tomatoes",
            "area_hectares": 1.5,
            "planting_date": "2025-09-01",
            "expected_harvest_date": "2025-12-01",
            "is_active": True
        },
        {
            "id": "crop_2",
            "name": "Corn",
            "variety": "Sweet Corn",
            "area_hectares": 2.0,
            "planting_date": "2025-08-15",
            "expected_harvest_date": "2025-11-15",
            "is_active": True
        }
    ]

if __name__ == "__main__":
    print("🌱 Starting AgroSmart Simple Backend...")
    print("📍 Server running on: http://localhost:8000")
    print("📚 API Documentation: http://localhost:8000/docs")
    
    uvicorn.run(
        "simple_backend:app",
        host="0.0.0.0", 
        port=8000,
        reload=True,
        log_level="info"
    )