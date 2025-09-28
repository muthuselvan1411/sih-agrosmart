"""
Zone model for MongoDB
"""
from datetime import datetime
from typing import Optional, Dict

from pydantic import BaseModel, Field


class ZoneCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    code: str = Field(..., min_length=1, max_length=50, description="Short code e.g., ZONE_A1")
    location: Optional[Dict[str, float]] = Field(None, description="GPS coordinates {lat, lng}")
    notes: Optional[str] = None


class ZoneUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    code: Optional[str] = Field(None, min_length=1, max_length=50)
    location: Optional[Dict[str, float]] = None
    notes: Optional[str] = None
    is_active: Optional[bool] = None


class ZoneOut(BaseModel):
    id: str = Field(..., alias="_id")
    farmer_id: str
    name: str
    code: str
    location: Optional[Dict[str, float]] = None
    notes: Optional[str] = None
    is_active: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        populate_by_name = True
        json_encoders = {datetime: lambda v: v.isoformat()}
