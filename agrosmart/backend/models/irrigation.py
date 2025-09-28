"""
Irrigation system model for MongoDB
"""
from pydantic import BaseModel, Field
from pydantic_core import core_schema
from typing import Any
from typing import Optional, List, Dict, Any
from datetime import datetime
from bson import ObjectId
from enum import Enum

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

class IrrigationStatus(str, Enum):
    """Irrigation system status"""
    IDLE = "idle"
    RUNNING = "running"
    PAUSED = "paused"
    ERROR = "error"
    MAINTENANCE = "maintenance"

class ValveStatus(str, Enum):
    """Individual valve status"""
    OPEN = "open"
    CLOSED = "closed"
    PARTIALLY_OPEN = "partially_open"
    FAULT = "fault"

class IrrigationPod(BaseModel):
    """IoT irrigation pod/controller"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Device Information
    pod_id: str = Field(..., unique=True, description="Unique device identifier")
    device_name: str = Field(..., min_length=1, max_length=100)
    model: str = Field(..., description="Device model/version")
    firmware_version: str = Field(...)
    
    # Location and Assignment
    location: Dict[str, float] = Field(..., description="GPS coordinates {lat, lng}")
    farm_id: PyObjectId = Field(..., description="Associated farm")
    farmer_id: PyObjectId = Field(..., description="Owner farmer")
    assigned_crops: List[PyObjectId] = Field(default_factory=list)
    
    # Network Configuration
    ip_address: Optional[str] = None
    mac_address: Optional[str] = None
    wifi_ssid: Optional[str] = None
    signal_strength: Optional[int] = Field(None, ge=-100, le=0)
    
    # Hardware Specifications
    max_valves: int = Field(..., gt=0, description="Maximum number of valves")
    flow_rate_lpm: float = Field(..., gt=0, description="Flow rate in liters per minute")
    pressure_rating: float = Field(..., gt=0, description="Pressure rating in bar")
    power_source: str = Field(..., description="solar, battery, mains")
    battery_level: Optional[float] = Field(None, ge=0, le=100)
    
    # Current Status
    status: IrrigationStatus = Field(default=IrrigationStatus.IDLE)
    is_online: bool = Field(default=False)
    last_ping: Optional[datetime] = None
    current_operation: Optional[str] = None
    
    # Metadata
    installation_date: datetime = Field(default_factory=datetime.utcnow)
    last_maintenance: Optional[datetime] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    is_active: bool = Field(default=True)

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}

class IrrigationValve(BaseModel):
    """Individual irrigation valve"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Valve Information
    valve_id: str = Field(..., description="Valve identifier within pod")
    pod_id: PyObjectId = Field(..., description="Parent irrigation pod")
    valve_number: int = Field(..., gt=0, description="Valve number (1-N)")
    
    # Configuration
    name: str = Field(..., min_length=1, max_length=100)
    crop_id: Optional[PyObjectId] = Field(None, description="Associated crop")
    zone_area: float = Field(..., gt=0, description="Irrigation zone area in sq meters")
    
    # Current Status
    status: ValveStatus = Field(default=ValveStatus.CLOSED)
    flow_rate: float = Field(default=0.0, ge=0, description="Current flow rate LPM")
    pressure: float = Field(default=0.0, ge=0, description="Current pressure in bar")
    
    # Schedule and Control
    is_scheduled: bool = Field(default=False)
    manual_override: bool = Field(default=False)
    auto_mode: bool = Field(default=True)
    
    # Statistics
    total_runtime_minutes: int = Field(default=0)
    total_water_used_liters: float = Field(default=0.0)
    last_operation_start: Optional[datetime] = None
    last_operation_end: Optional[datetime] = None
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    is_active: bool = Field(default=True)

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}

class IrrigationSchedule(BaseModel):
    """Irrigation schedule entry"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Schedule Information
    name: str = Field(..., min_length=1, max_length=100)
    valve_id: PyObjectId = Field(...)
    crop_id: Optional[PyObjectId] = None
    
    # Timing
    start_time: str = Field(..., description="Time in HH:MM format")
    duration_minutes: int = Field(..., gt=0, le=480, description="Duration in minutes")
    days_of_week: List[int] = Field(..., description="Days 0-6 (Monday=0)")
    
    # Conditions
    soil_moisture_threshold: Optional[float] = Field(None, ge=0, le=100)
    weather_dependent: bool = Field(default=False)
    
    # Status
    is_active: bool = Field(default=True)
    last_executed: Optional[datetime] = None
    next_execution: Optional[datetime] = None
    execution_count: int = Field(default=0)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}

class IrrigationCommand(BaseModel):
    """Command to send to irrigation system"""
    command_type: str = Field(..., description="start, stop, pause, resume, schedule")
    valve_ids: List[str] = Field(..., description="Target valve IDs")
    duration_minutes: Optional[int] = Field(None, gt=0)
    flow_rate: Optional[float] = Field(None, gt=0)
    timestamp: datetime = Field(default_factory=datetime.utcnow)
    user_id: Optional[str] = None

class IrrigationLog(BaseModel):
    """Log entry for irrigation operations"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Operation Details
    pod_id: PyObjectId = Field(...)
    valve_id: PyObjectId = Field(...)
    operation_type: str = Field(..., description="start, stop, scheduled, manual")
    
    # Timing
    start_time: datetime = Field(...)
    end_time: Optional[datetime] = None
    planned_duration: int = Field(..., description="Planned duration in minutes")
    actual_duration: Optional[int] = Field(None, description="Actual duration in minutes")
    
    # Performance
    water_used_liters: float = Field(default=0.0)
    average_flow_rate: float = Field(default=0.0)
    average_pressure: float = Field(default=0.0)
    
    # Context
    triggered_by: str = Field(..., description="schedule, manual, sensor, weather")
    user_id: Optional[PyObjectId] = None
    crop_id: Optional[PyObjectId] = None
    
    # Status
    status: str = Field(..., description="completed, interrupted, failed")
    error_message: Optional[str] = None
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)

    class Config:
        allow_population_by_field_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}