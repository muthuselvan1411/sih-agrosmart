"""
Simple FastAPI test server for ESP32 sensor data
"""
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from datetime import datetime
from typing import List, Dict, Any
import logging

# Set up logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="AgroSmart Sensor Server", version="1.0.0")

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Data models
class SensorDataCreate(BaseModel):
    zone_id: int
    temperature: float
    humidity: float
    soil_moisture: float
    water_level: float

# In-memory storage for sensor data
sensor_data_store: List[Dict[str, Any]] = []
zones_data: Dict[int, Dict[str, Any]] = {}

@app.get("/")
async def root():
    return {
        "message": "AgroSmart Sensor Server is running!",
        "version": "1.0.0",
        "endpoints": {
            "sensor_data": "/api/sensor/data",
            "dashboard": "/api/zones/dashboard",
            "health": "/health"
        }
    }

@app.get("/health")
async def health_check():
    return {
        "status": "healthy", 
        "timestamp": datetime.utcnow().isoformat(),
        "total_sensor_readings": len(sensor_data_store)
    }

@app.post("/api/sensor/data")
async def receive_sensor_data(sensor_data: SensorDataCreate):
    """Receive sensor data from ESP32"""
    try:
        logger.info(f"📊 Received sensor data from Zone {sensor_data.zone_id}")
        
        # Create timestamp
        timestamp = datetime.utcnow()
        
        # Store data
        data_entry = {
            "id": len(sensor_data_store) + 1,
            "zone_id": sensor_data.zone_id,
            "temperature": sensor_data.temperature,
            "humidity": sensor_data.humidity,
            "soil_moisture": sensor_data.soil_moisture,
            "water_level": sensor_data.water_level,
            "timestamp": timestamp.isoformat()
        }
        
        sensor_data_store.append(data_entry)
        
        # Update zone data
        zones_data[sensor_data.zone_id] = data_entry
        
        # Print to console for debugging
        print(f"📊 Zone {sensor_data.zone_id}: Temp={sensor_data.temperature}°C, "
              f"Hum={sensor_data.humidity}%, Soil={sensor_data.soil_moisture}%, "
              f"Water={sensor_data.water_level}%")
        
        return {
            "status": "success",
            "message": "Sensor data received successfully",
            "data_id": data_entry["id"],
            "zone_id": sensor_data.zone_id,
            "timestamp": timestamp.isoformat()
        }
        
    except Exception as e:
        logger.error(f"Error processing sensor data: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Error: {str(e)}")

@app.get("/api/sensor/data/{zone_id}/latest")
async def get_latest_sensor_data(zone_id: int):
    """Get latest sensor data for a zone"""
    zone_data = [d for d in sensor_data_store if d["zone_id"] == zone_id]
    
    if not zone_data:
        raise HTTPException(status_code=404, detail=f"No data found for zone {zone_id}")
    
    latest = max(zone_data, key=lambda x: x["timestamp"])
    return latest

@app.get("/api/zones/dashboard")
async def get_dashboard_data():
    """Get dashboard data for all zones - Compatible with Flutter app"""
    zones = []
    
    # Create zones from stored sensor data
    for zone_id, data in zones_data.items():
        zone_info = {
            "zone_id": zone_id,
            "name": f"Zone {zone_id}",
            "crop_type": "Mixed Crops",
            "area": 1.0,
            "location": f"Field {zone_id}",
            "soil_moisture_threshold": 30,
            "temperature_threshold": 25,
            "humidity_threshold": 60,
            "current_temperature": data["temperature"],
            "current_humidity": data["humidity"], 
            "current_soil_moisture": data["soil_moisture"],
            "current_water_level": data["water_level"],
            "last_updated": data["timestamp"],
            "status": "online"
        }
        zones.append(zone_info)
    
    # If no sensor data yet, create sample zones
    if not zones:
        sample_zones = [
            {
                "zone_id": 1,
                "name": "Tomato Field A",
                "crop_type": "Tomatoes",
                "area": 1.0,
                "location": "North Field",
                "soil_moisture_threshold": 30,
                "temperature_threshold": 25,
                "humidity_threshold": 60,
                "current_temperature": 24.5,
                "current_humidity": 65.0,
                "current_soil_moisture": 45.0,
                "current_water_level": 75.0,
                "last_updated": datetime.utcnow().isoformat(),
                "status": "offline"
            },
            {
                "zone_id": 2,
                "name": "Wheat Field B",
                "crop_type": "Wheat",
                "area": 1.5,
                "location": "South Field",
                "soil_moisture_threshold": 25,
                "temperature_threshold": 22,
                "humidity_threshold": 55,
                "current_temperature": 23.0,
                "current_humidity": 58.0,
                "current_soil_moisture": 35.0,
                "current_water_level": 65.0,
                "last_updated": datetime.utcnow().isoformat(),
                "status": "offline"
            }
        ]
        zones = sample_zones
    
    return {
        "zones": zones,
        "total_zones": len(zones),
        "online_zones": len([z for z in zones if z["status"] == "online"]),
        "offline_zones": len([z for z in zones if z["status"] == "offline"])
    }

@app.get("/api/v1/sensor-data/dashboard")
async def get_sensor_dashboard():
    """Alternative endpoint for sensor dashboard - matches Flutter API call"""
    return await get_dashboard_data()

# For compatibility with existing Flutter API calls
@app.get("/api/v1/irrigation/pods")
async def get_irrigation_pods():
    """Legacy endpoint for irrigation pods"""
    zones = []
    for zone_id, data in zones_data.items():
        zone_info = {
            "zone": f"Zone {zone_id}",
            "name": f"Zone {zone_id}",
            "pod_id": f"POD_{zone_id}",
            "status": "running",
            "valve_status": "open",
            "is_active": True
        }
        zones.append(zone_info)
    
    if not zones:
        # Default zones if no sensor data
        zones = [
            {"zone": "Zone 1", "name": "Zone 1", "pod_id": "POD_1", "status": "running", "valve_status": "open", "is_active": True},
            {"zone": "Zone 2", "name": "Zone 2", "pod_id": "POD_2", "status": "stopped", "valve_status": "closed", "is_active": False}
        ]
    
    return zones

@app.get("/api/v1/crops/")
async def get_crops():
    """Legacy endpoint for crops"""
    return [
        {"id": "1", "name": "Tomatoes", "variety": "Cherry", "status": "active"},
        {"id": "2", "name": "Wheat", "variety": "Winter", "status": "active"}
    ]

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8003)