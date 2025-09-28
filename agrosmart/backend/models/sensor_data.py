"""
Sensor Data Models for ESP32 IoT Integration
"""
from typing import Optional
from datetime import datetime
from pydantic import BaseModel, Field
from bson import ObjectId


class SensorDataCreate(BaseModel):
    """Model for receiving sensor data from ESP32"""
    zone_id: int = Field(..., description="Zone ID that the sensor belongs to")
    temperature: float = Field(..., description="Temperature in Celsius")
    humidity: float = Field(..., description="Humidity percentage (0-100)")
    soil_moisture: float = Field(..., description="Soil moisture percentage (0-100)")
    ph_level: float = Field(..., description="pH level (0-14)")
    light_intensity: float = Field(..., description="Light intensity in lux")
    timestamp: Optional[str] = Field(None, description="ISO timestamp from ESP32")
    
    class Config:
        json_schema_extra = {
            "example": {
                "zone_id": 1,
                "temperature": 25.6,
                "humidity": 68.2,
                "soil_moisture": 45.3,
                "ph_level": 6.8,
                "light_intensity": 750.0,
                "timestamp": "2024-09-26T10:30:00Z"
            }
        }


class SensorDataResponse(BaseModel):
    """Response model for sensor data"""
    id: str = Field(..., alias="_id")
    zone_id: int
    temperature: float
    humidity: float
    soil_moisture: float
    ph_level: float
    light_intensity: float
    timestamp: datetime
    created_at: datetime
    
    class Config:
        populate_by_name = True
        json_encoders = {
            datetime: lambda v: v.isoformat(),
        }


class SensorDataQuery(BaseModel):
    """Query parameters for sensor data"""
    zone_id: Optional[int] = None
    start_time: Optional[datetime] = None
    end_time: Optional[datetime] = None
    limit: Optional[int] = Field(100, ge=1, le=1000)


class SensorDataStats(BaseModel):
    """Statistical summary of sensor data for a zone"""
    zone_id: int
    count: int
    avg_temperature: float
    avg_humidity: float
    avg_soil_moisture: float
    avg_ph_level: float
    avg_light_intensity: float
    min_temperature: float
    max_temperature: float
    latest_reading: datetime
    
    class Config:
        json_encoders = {
            datetime: lambda v: v.isoformat(),
        }