"""
ESP32 Sensor Data API Routes
Handles sensor data ingestion from ESP32 devices
"""
from fastapi import APIRouter, HTTPException, Depends, Query
from typing import Optional, List, Dict, Any
from datetime import datetime, timedelta
from bson import ObjectId
from pydantic import BaseModel

from config.db import get_database

router = APIRouter()

# Pydantic models for sensor data
class SensorDataCreate(BaseModel):
    zone_id: int
    temperature: float
    humidity: float
    soil_moisture: float
    water_level: float
    
    class Config:
        json_schema_extra = {
            "example": {
                "zone_id": 1,
                "temperature": 25.6,
                "humidity": 68.2,
                "soil_moisture": 45.3,
                "water_level": 78.5
            }
        }


def serialize_sensor_doc(doc: dict) -> dict:
    """Serialize MongoDB document for API response"""
    if not doc:
        return {}
    doc["_id"] = str(doc["_id"]) if "_id" in doc else None
    return doc


@router.post("/", response_description="Receive sensor data from ESP32", status_code=201)
async def receive_sensor_data(
    sensor_data: SensorDataCreate,
    db=Depends(get_database)
):
    """
    Receive sensor data from ESP32 devices
    
    This endpoint accepts sensor readings from ESP32 microcontrollers
    and stores them in the database linked to specific zones.
    """
    try:
        # Check if zone exists (optional validation)
        zone_exists = await db.zones.find_one({"id": sensor_data.zone_id})
        if not zone_exists:
            print(f"Warning: Zone {sensor_data.zone_id} not found, but storing data anyway")
        
        # Create sensor data document
        sensor_doc = {
            "zone_id": sensor_data.zone_id,
            "temperature": sensor_data.temperature,
            "humidity": sensor_data.humidity,
            "soil_moisture": sensor_data.soil_moisture,
            "water_level": sensor_data.water_level,
            "timestamp": datetime.utcnow(),
            "created_at": datetime.utcnow()
        }
        
        # Insert into database
        result = await db.sensor_data.insert_one(sensor_doc)
        
        return {
            "status": "success",
            "message": "Sensor data received successfully",
            "data_id": str(result.inserted_id),
            "zone_id": sensor_data.zone_id,
            "timestamp": sensor_doc["timestamp"].isoformat()
        }
        
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Error storing sensor data: {str(e)}")


@router.get("/", response_description="Get sensor data")
async def get_sensor_data(
    zone_id: Optional[int] = Query(None, description="Filter by zone ID"),
    start_time: Optional[str] = Query(None, description="Start time (ISO format)"),
    end_time: Optional[str] = Query(None, description="End time (ISO format)"),
    limit: int = Query(100, ge=1, le=1000, description="Maximum number of records"),
    db=Depends(get_database)
):
    """
    Retrieve sensor data with optional filtering
    """
    try:
        # Build query filter
        query_filter = {}
        
        if zone_id is not None:
            query_filter["zone_id"] = zone_id
        
        # Time range filtering
        if start_time or end_time:
            time_filter = {}
            if start_time:
                time_filter["$gte"] = datetime.fromisoformat(start_time.replace('Z', '+00:00'))
            if end_time:
                time_filter["$lte"] = datetime.fromisoformat(end_time.replace('Z', '+00:00'))
            query_filter["timestamp"] = time_filter
        
        # Execute query
        cursor = db.sensor_data.find(query_filter).sort("timestamp", -1).limit(limit)
        sensor_readings = []
        
        async for doc in cursor:
            sensor_readings.append(serialize_sensor_doc(doc))
        
        return {
            "status": "success",
            "count": len(sensor_readings),
            "data": sensor_readings
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving sensor data: {str(e)}")


@router.get("/latest/{zone_id}", response_description="Get latest sensor data for a zone")
async def get_latest_sensor_data(
    zone_id: int,
    db=Depends(get_database)
):
    """
    Get the most recent sensor reading for a specific zone
    """
    try:
        # Find the latest reading for the zone
        latest_doc = await db.sensor_data.find_one(
            {"zone_id": zone_id},
            sort=[("timestamp", -1)]
        )
        
        if not latest_doc:
            raise HTTPException(status_code=404, detail=f"No sensor data found for zone {zone_id}")
        
        return {
            "status": "success",
            "data": serialize_sensor_doc(latest_doc)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving latest sensor data: {str(e)}")


@router.get("/sensor-data/stats/{zone_id}", response_description="Get sensor data statistics for a zone")
async def get_sensor_stats(
    zone_id: int,
    hours: int = Query(24, ge=1, le=168, description="Hours to include in statistics (max 7 days)"),
    db=Depends(get_database)
):
    """
    Get statistical summary of sensor data for a zone over the specified time period
    """
    try:
        # Calculate time range
        end_time = datetime.utcnow()
        start_time = end_time - timedelta(hours=hours)
        
        # Aggregation pipeline for statistics
        pipeline = [
            {
                "$match": {
                    "zone_id": zone_id,
                    "timestamp": {"$gte": start_time, "$lte": end_time}
                }
            },
            {
                "$group": {
                    "_id": None,
                    "count": {"$sum": 1},
                    "avg_temperature": {"$avg": "$temperature"},
                    "avg_humidity": {"$avg": "$humidity"},
                    "avg_soil_moisture": {"$avg": "$soil_moisture"},
                    "avg_ph_level": {"$avg": "$ph_level"},
                    "avg_light_intensity": {"$avg": "$light_intensity"},
                    "min_temperature": {"$min": "$temperature"},
                    "max_temperature": {"$max": "$temperature"},
                    "latest_reading": {"$max": "$timestamp"}
                }
            }
        ]
        
        result = []
        async for doc in db.sensor_data.aggregate(pipeline):
            result.append(doc)
        
        if not result:
            raise HTTPException(status_code=404, detail=f"No sensor data found for zone {zone_id} in the last {hours} hours")
        
        stats = result[0]
        stats["zone_id"] = zone_id
        del stats["_id"]
        
        return {
            "status": "success",
            "time_range_hours": hours,
            "data": stats
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error calculating sensor statistics: {str(e)}")


@router.delete("/sensor-data/{zone_id}", response_description="Delete sensor data for a zone")
async def delete_sensor_data(
    zone_id: int,
    older_than_days: int = Query(30, ge=1, description="Delete data older than specified days"),
    db=Depends(get_database)
):
    """
    Delete old sensor data for a zone to manage storage space
    """
    try:
        # Calculate cutoff date
        cutoff_date = datetime.utcnow() - timedelta(days=older_than_days)
        
        # Delete old records
        result = await db.sensor_data.delete_many({
            "zone_id": zone_id,
            "timestamp": {"$lt": cutoff_date}
        })
        
        return {
            "status": "success",
            "message": f"Deleted {result.deleted_count} sensor records older than {older_than_days} days",
            "deleted_count": result.deleted_count,
            "zone_id": zone_id
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting sensor data: {str(e)}")


@router.get("/zones/active", response_description="Get list of zones with recent sensor data")
async def get_active_zones(
    hours: int = Query(24, ge=1, le=168, description="Hours to check for activity"),
    db=Depends(get_database)
):
    """
    Get a list of zones that have sent sensor data within the specified hours
    """
    try:
        cutoff_time = datetime.utcnow() - timedelta(hours=hours)
        
        # Aggregation pipeline to get unique zones with recent activity
        pipeline = [
            {
                "$match": {
                    "timestamp": {"$gte": cutoff_time}
                }
            },
            {
                "$group": {
                    "_id": "$zone_id",
                    "latest_reading": {"$max": "$timestamp"},
                    "reading_count": {"$sum": 1}
                }
            },
            {
                "$project": {
                    "zone_id": "$_id",
                    "latest_reading": 1,
                    "reading_count": 1,
                    "_id": 0
                }
            },
            {
                "$sort": {"latest_reading": -1}
            }
        ]
        
        active_zones = []
        async for doc in db.sensor_data.aggregate(pipeline):
            active_zones.append(doc)
        
        return {
            "status": "success",
            "time_range_hours": hours,
            "active_zones_count": len(active_zones),
            "data": active_zones
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving active zones: {str(e)}")

@router.get("/dashboard", response_description="Get dashboard data with zones and latest sensor readings")
async def get_dashboard_data(db=Depends(get_database)):
    """
    Get all zones with their latest sensor data for the dashboard
    """
    try:
        # Get all zones
        zones_cursor = db.zones.find({})
        zones = []
        async for zone in zones_cursor:
            zones.append(zone)
        
        # Get latest sensor data for each zone
        dashboard_data = []
        for zone in zones:
            zone_id = zone.get("id", zone.get("_id"))
            
            # Find latest sensor reading for this zone
            latest_sensor = await db.sensor_data.find_one(
                {"zone_id": zone_id},
                sort=[("timestamp", -1)]
            )
            
            zone_data = {
                "zone_id": zone_id,
                "name": zone.get("name", f"Zone {zone_id}"),
                "crop_type": zone.get("crop_type", "Unknown"),
                "area": zone.get("area", 0),
                "location": zone.get("location", "Unknown"),
                "soil_moisture_threshold": zone.get("soil_moisture_threshold", 30),
                "temperature_threshold": zone.get("temperature_threshold", 25),
                "humidity_threshold": zone.get("humidity_threshold", 60),
            }
            
            if latest_sensor:
                zone_data.update({
                    "current_temperature": latest_sensor["temperature"],
                    "current_humidity": latest_sensor["humidity"],
                    "current_soil_moisture": latest_sensor["soil_moisture"],
                    "current_water_level": latest_sensor["water_level"],
                    "last_updated": latest_sensor["timestamp"].isoformat(),
                    "status": "online"
                })
            else:
                zone_data.update({
                    "current_temperature": None,
                    "current_humidity": None,
                    "current_soil_moisture": None,
                    "current_water_level": None,
                    "last_updated": None,
                    "status": "offline"
                })
            
            dashboard_data.append(zone_data)
        
        return {
            "status": "success",
            "zones": dashboard_data,
            "total_zones": len(dashboard_data),
            "online_zones": len([z for z in dashboard_data if z["status"] == "online"]),
            "offline_zones": len([z for z in dashboard_data if z["status"] == "offline"])
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving dashboard data: {str(e)}")


# ESP32 Raw Data Model (for ESP32 analog sensor values)
class ESP32SensorData(BaseModel):
    zone_id: int
    temperature: float
    humidity: float
    soil_moisture: int  # Raw analog value (0-4095)
    rain: int          # Raw analog value (0-4095) 
    water_level: int   # Raw analog value (0-4095)
    
    class Config:
        json_schema_extra = {
            "example": {
                "zone_id": 1,
                "temperature": 26.2,
                "humidity": 61.0,
                "soil_moisture": 1271,
                "rain": 4095,
                "water_level": 0
            }
        }


def convert_analog_to_percentage(analog_value: int, invert: bool = False) -> float:
    """
    Convert ESP32 analog readings (0-4095) to percentage (0-100)
    
    Args:
        analog_value: Raw analog value from ESP32 (0-4095)
        invert: If True, inverts the percentage (for soil moisture)
    
    Returns:
        Percentage value (0.0-100.0)
    """
    # Clamp value to valid range
    analog_value = max(0, min(4095, analog_value))
    
    # Convert to percentage
    percentage = (analog_value / 4095.0) * 100.0
    
    # Invert if needed (for soil moisture: lower analog = higher moisture)
    if invert:
        percentage = 100.0 - percentage
    
    return round(percentage, 1)


@router.post("/data", response_description="Receive raw sensor data from ESP32", status_code=201)
async def receive_esp32_sensor_data(
    sensor_data: ESP32SensorData,
    db=Depends(get_database)
):
    """
    Receive raw sensor data from ESP32 devices
    
    This endpoint accepts raw analog sensor readings from ESP32 and converts
    them to percentage values before storing in the database.
    
    ESP32 sends:
    - soil_moisture: Raw analog (0-4095) - inverted to percentage
    - rain: Raw analog (0-4095) - converted to percentage  
    - water_level: Raw analog (0-4095) - converted to percentage
    """
    try:
        # Convert raw analog values to percentages
        soil_moisture_pct = convert_analog_to_percentage(sensor_data.soil_moisture, invert=True)
        rain_pct = convert_analog_to_percentage(sensor_data.rain)
        water_level_pct = convert_analog_to_percentage(sensor_data.water_level)
        
        # Check if zone exists (optional validation)
        zone_exists = await db.zones.find_one({"id": sensor_data.zone_id})
        if not zone_exists:
            print(f"Warning: Zone {sensor_data.zone_id} not found, but storing data anyway")
        
        # Create sensor data document with converted values
        sensor_doc = {
            "zone_id": sensor_data.zone_id,
            "temperature": sensor_data.temperature,
            "humidity": sensor_data.humidity,
            "soil_moisture": soil_moisture_pct,
            "water_level": water_level_pct,
            "rain_level": rain_pct,
            # Store raw values too for debugging
            "raw_values": {
                "soil_moisture": sensor_data.soil_moisture,
                "rain": sensor_data.rain,
                "water_level": sensor_data.water_level
            },
            "timestamp": datetime.utcnow(),
            "created_at": datetime.utcnow(),
            "source": "ESP32"
        }
        
        # Insert into database
        result = await db.sensor_data.insert_one(sensor_doc)
        
        print(f"✅ ESP32 data stored - Zone {sensor_data.zone_id}: "
              f"Temp:{sensor_data.temperature}°C, Hum:{sensor_data.humidity}%, "
              f"Soil:{soil_moisture_pct}%, Rain:{rain_pct}%, Water:{water_level_pct}%")
        
        return {
            "status": "success",
            "message": "ESP32 sensor data received and processed successfully",
            "data_id": str(result.inserted_id),
            "zone_id": sensor_data.zone_id,
            "processed_values": {
                "soil_moisture_pct": soil_moisture_pct,
                "rain_pct": rain_pct,
                "water_level_pct": water_level_pct
            },
            "timestamp": sensor_doc["timestamp"].isoformat()
        }
        
    except Exception as e:
        print(f"❌ Error storing ESP32 sensor data: {str(e)}")
        raise HTTPException(status_code=400, detail=f"Error storing ESP32 sensor data: {str(e)}")


@router.get("/status", response_description="Get sensor system status")
async def get_sensor_system_status(db=Depends(get_database)):
    """
    Get overall sensor system status and recent activity
    """
    try:
        # Get count of recent sensor data (last 5 minutes)
        five_minutes_ago = datetime.utcnow() - timedelta(minutes=5)
        recent_count = await db.sensor_data.count_documents({
            "timestamp": {"$gte": five_minutes_ago}
        })
        
        # Get total sensor data count
        total_count = await db.sensor_data.count_documents({})
        
        # Get unique zones with recent data
        recent_zones = await db.sensor_data.distinct("zone_id", {
            "timestamp": {"$gte": five_minutes_ago}
        })
        
        return {
            "status": "operational",
            "total_sensor_records": total_count,
            "recent_records_5min": recent_count,
            "active_zones": len(recent_zones),
            "active_zone_ids": recent_zones,
            "last_check": datetime.utcnow().isoformat()
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error getting system status: {str(e)}")


# ESP32 Raw Data Model (handles raw analog values)
class ESP32SensorData(BaseModel):
    zone_id: int
    temperature: float
    humidity: float
    soil_moisture: int  # Raw analog value (0-4095)
    rain: int          # Raw analog value (0-4095) 
    water_level: int   # Raw analog value (0-4095)

    class Config:
        json_schema_extra = {
            "example": {
                "zone_id": 1,
                "temperature": 25.6,
                "humidity": 68.2,
                "soil_moisture": 1200,
                "rain": 4095,
                "water_level": 0
            }
        }


def convert_analog_to_percentage(raw_value: int, sensor_type: str) -> float:
    """Convert raw analog values to percentage"""
    if sensor_type == "soil_moisture":
        # Soil moisture: 0 (wet) to 4095 (dry) -> invert to percentage
        # Lower values = more moisture
        if raw_value <= 500:
            return 100.0  # Very wet
        elif raw_value >= 3000:
            return 0.0    # Very dry
        else:
            # Linear conversion: higher raw value = lower moisture percentage
            return max(0.0, 100.0 - ((raw_value - 500) / (3000 - 500)) * 100.0)
    
    elif sensor_type == "rain":
        # Rain sensor: 4095 (no rain) to 0 (heavy rain) -> invert to percentage
        if raw_value >= 4000:
            return 0.0    # No rain
        elif raw_value <= 1000:
            return 100.0  # Heavy rain
        else:
            # Linear conversion: lower raw value = higher rain percentage
            return max(0.0, 100.0 - ((raw_value - 1000) / (4000 - 1000)) * 100.0)
    
    elif sensor_type == "water_level":
        # Water level: 0 (empty) to 4095 (full) -> direct percentage
        return min(100.0, (raw_value / 4095.0) * 100.0)
    
    return 0.0


@router.post("/data", response_description="Receive raw sensor data from ESP32", status_code=201)
async def receive_esp32_sensor_data(
    sensor_data: ESP32SensorData,
    db=Depends(get_database)
):
    """
    Receive raw sensor data from ESP32 devices
    Converts raw analog values to percentages and stores in database
    """
    try:
        # Convert raw analog values to percentages
        soil_moisture_percent = convert_analog_to_percentage(sensor_data.soil_moisture, "soil_moisture")
        rain_percent = convert_analog_to_percentage(sensor_data.rain, "rain")
        water_level_percent = convert_analog_to_percentage(sensor_data.water_level, "water_level")
        
        # Create processed sensor data
        processed_data = {
            "zone_id": sensor_data.zone_id,
            "temperature": sensor_data.temperature,
            "humidity": sensor_data.humidity,
            "soil_moisture": soil_moisture_percent,
            "rain": rain_percent,
            "water_level": water_level_percent,
            "timestamp": datetime.utcnow(),
            # Store raw values for debugging
            "raw_values": {
                "soil_moisture": sensor_data.soil_moisture,
                "rain": sensor_data.rain,
                "water_level": sensor_data.water_level
            }
        }
        
        # Insert into database
        result = await db.sensor_data.insert_one(processed_data)
        processed_data["_id"] = str(result.inserted_id)
        
        print(f"✅ ESP32 sensor data received and processed:")
        print(f"   Zone: {sensor_data.zone_id}")
        print(f"   Temp: {sensor_data.temperature}°C, Humidity: {sensor_data.humidity}%")
        print(f"   Soil: {sensor_data.soil_moisture} -> {soil_moisture_percent:.1f}%")
        print(f"   Rain: {sensor_data.rain} -> {rain_percent:.1f}%")
        print(f"   Water: {sensor_data.water_level} -> {water_level_percent:.1f}%")
        
        return {
            "status": "success",
            "message": "ESP32 sensor data received and processed",
            "data_id": str(result.inserted_id),
            "processed_values": {
                "soil_moisture_percent": soil_moisture_percent,
                "rain_percent": rain_percent,
                "water_level_percent": water_level_percent
            },
            "timestamp": processed_data["timestamp"].isoformat()
        }
        
    except Exception as e:
        print(f"❌ Error processing ESP32 sensor data: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Error processing sensor data: {str(e)}")