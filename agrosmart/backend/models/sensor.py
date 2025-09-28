from typing import Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field


class SensorIngestRequest(BaseModel):
    pod_id: Optional[str] = Field(None, description="IoT Pod identifier")
    zone: Optional[str] = Field(None, description="Logical zone/plot identifier")
    farmer_id: Optional[str] = Field(None, description="Farmer ObjectId as string (optional)")
    data: Dict[str, Any] = Field(..., description="Sensor metrics payload from Raspberry Pi")
    timestamp: Optional[datetime] = Field(default_factory=datetime.utcnow)
    token: Optional[str] = Field(None, description="Optional pre-shared token for ingestion auth")


class SensorReadingOut(BaseModel):
    id: str = Field(..., alias="_id")
    pod_id: Optional[str] = None
    zone: Optional[str] = None
    farmer_id: Optional[str] = None
    timestamp: datetime
    # Normalized fields (if provided)
    moisture: Optional[float] = None
    temperature: Optional[float] = None
    humidity: Optional[float] = None
    water_level: Optional[float] = None
    rain: Optional[bool] = None
    ph_level: Optional[float] = None
    light_intensity: Optional[float] = None
    # Original payload
    data: Dict[str, Any] = {}

    class Config:
        populate_by_name = True
        json_encoders = {
            datetime: lambda v: v.isoformat(),
        }
