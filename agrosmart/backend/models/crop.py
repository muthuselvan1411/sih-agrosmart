"""
Crop model for MongoDB
"""
from pydantic import BaseModel, Field
from pydantic_core import core_schema
from typing import Any
from typing import Optional, List, Dict, Any
from datetime import datetime
from bson import ObjectId

class PyObjectId(ObjectId):
    """Pydantic v2-compatible ObjectId type that serializes to str and validates input."""

    @classmethod
    def __get_pydantic_core_schema__(cls, source: type[Any], handler):
        def validate(v: Any) -> ObjectId:
            if isinstance(v, ObjectId):
                return v
            if isinstance(v, str) and ObjectId.is_valid(v):
                return ObjectId(v)
            raise ValueError("Invalid ObjectId")

        def serialize(v: Any) -> str:
            return str(v)

        return core_schema.no_info_wrap_validator_function(
            validate,
            schema=core_schema.any_schema(),
            serialization=core_schema.plain_serializer_function_ser_schema(
                serialize, return_schema=core_schema.str_schema()
            ),
        )

class SensorData(BaseModel):
    """Sensor readings for a crop"""
    soil_moisture: float = Field(..., ge=0, le=100, description="Soil moisture percentage")
    temperature: float = Field(..., ge=-50, le=60, description="Temperature in Celsius")
    humidity: float = Field(..., ge=0, le=100, description="Humidity percentage")
    ph_level: float = Field(..., ge=0, le=14, description="Soil pH level")
    light_intensity: float = Field(..., ge=0, description="Light intensity in lux")
    timestamp: datetime = Field(default_factory=datetime.utcnow)

class IrrigationSchedule(BaseModel):
    """Irrigation schedule for a crop"""
    start_time: str = Field(..., description="Time in HH:MM format")
    duration: int = Field(..., gt=0, description="Duration in minutes")
    days: List[str] = Field(..., description="Days of week (Mon, Tue, etc.)")
    is_active: bool = Field(default=True)

class CropGrowthStage(BaseModel):
    """Growth stage information"""
    stage_name: str = Field(..., description="Name of growth stage")
    start_date: datetime
    end_date: Optional[datetime] = None
    optimal_conditions: Dict[str, Any] = Field(default_factory=dict)

class Crop(BaseModel):
    """Main crop model"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    name: str = Field(..., min_length=1, max_length=100)
    variety: str = Field(..., min_length=1, max_length=100)
    farmer_id: PyObjectId = Field(...)
    
    # Location and plot information
    plot_id: str = Field(..., description="Plot identifier")
    location: Dict[str, float] = Field(..., description="GPS coordinates {lat, lng}")
    area_hectares: float = Field(..., gt=0, description="Area in hectares")
    
    # Crop lifecycle
    planting_date: datetime
    expected_harvest_date: datetime
    actual_harvest_date: Optional[datetime] = None
    current_growth_stage: str = Field(default="seedling")
    growth_stages: List[CropGrowthStage] = Field(default_factory=list)
    
    # IoT and monitoring
    pod_id: Optional[str] = Field(None, description="Associated IoT pod ID")
    latest_sensor_data: Optional[SensorData] = None
    sensor_history: List[SensorData] = Field(default_factory=list)
    
    # Irrigation
    irrigation_schedule: List[IrrigationSchedule] = Field(default_factory=list)
    total_water_used: float = Field(default=0.0, description="Total water used in liters")
    
    # Health and status
    health_status: str = Field(default="healthy", description="healthy, warning, critical")
    disease_alerts: List[str] = Field(default_factory=list)
    pest_alerts: List[str] = Field(default_factory=list)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    is_active: bool = Field(default=True)
    notes: Optional[str] = None

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}
        json_schema_extra = {
            "example": {
                "name": "Tomato",
                "variety": "Roma",
                "plot_id": "PLOT_001",
                "location": {"lat": 28.6139, "lng": 77.2090},
                "area_hectares": 0.5,
                "planting_date": "2024-01-15T00:00:00Z",
                "expected_harvest_date": "2024-04-15T00:00:00Z",
                "current_growth_stage": "flowering",
                "pod_id": "IOT_POD_001",
                "health_status": "healthy"
            }
        }

class CropCreate(BaseModel):
    """Model for creating a new crop"""
    name: str = Field(..., min_length=1, max_length=100)
    variety: str = Field(..., min_length=1, max_length=100)
    farmer_id: str = Field(...)
    plot_id: str = Field(...)
    location: Dict[str, float] = Field(...)
    area_hectares: float = Field(..., gt=0)
    planting_date: datetime
    expected_harvest_date: datetime
    pod_id: Optional[str] = None
    notes: Optional[str] = None

class CropUpdate(BaseModel):
    """Model for updating crop information"""
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    variety: Optional[str] = Field(None, min_length=1, max_length=100)
    current_growth_stage: Optional[str] = None
    health_status: Optional[str] = None
    actual_harvest_date: Optional[datetime] = None
    notes: Optional[str] = None
    is_active: Optional[bool] = None