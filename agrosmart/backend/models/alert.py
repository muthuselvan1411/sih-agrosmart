"""
Alert and notification model for MongoDB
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

class AlertType(str, Enum):
    """Types of alerts"""
    IRRIGATION = "irrigation"
    WEATHER = "weather" 
    SOIL_MOISTURE = "soil_moisture"
    TEMPERATURE = "temperature"
    HUMIDITY = "humidity"
    DISEASE = "disease"
    PEST = "pest"
    DEVICE_OFFLINE = "device_offline"
    BATTERY_LOW = "battery_low"
    SYSTEM_ERROR = "system_error"
    HARVEST_READY = "harvest_ready"
    MAINTENANCE = "maintenance"

class AlertSeverity(str, Enum):
    """Alert severity levels"""
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"

class AlertStatus(str, Enum):
    """Alert status"""
    ACTIVE = "active"
    ACKNOWLEDGED = "acknowledged"
    RESOLVED = "resolved"
    DISMISSED = "dismissed"

class Alert(BaseModel):
    """Main alert model"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Alert Classification
    alert_type: AlertType = Field(...)
    severity: AlertSeverity = Field(...)
    title: str = Field(..., min_length=1, max_length=200)
    description: str = Field(..., min_length=1, max_length=1000)
    
    # Context and Source
    farmer_id: PyObjectId = Field(...)
    crop_id: Optional[PyObjectId] = None
    pod_id: Optional[PyObjectId] = None
    valve_id: Optional[PyObjectId] = None
    source_device: Optional[str] = None
    
    # Alert Data
    sensor_readings: Optional[Dict[str, Any]] = Field(default_factory=dict)
    threshold_values: Optional[Dict[str, float]] = Field(default_factory=dict)
    current_values: Optional[Dict[str, float]] = Field(default_factory=dict)
    
    # Location
    location: Optional[Dict[str, float]] = Field(None, description="GPS coordinates")
    plot_id: Optional[str] = None
    
    # Status and Handling
    status: AlertStatus = Field(default=AlertStatus.ACTIVE)
    acknowledged_by: Optional[PyObjectId] = None
    acknowledged_at: Optional[datetime] = None
    resolved_at: Optional[datetime] = None
    resolution_notes: Optional[str] = None
    
    # Delivery Status
    notification_sent: Dict[str, bool] = Field(
        default_factory=lambda: {
            "websocket": False,
            "email": False,
            "sms": False,
            "push": False
        }
    )
    delivery_attempts: Dict[str, int] = Field(default_factory=dict)
    
    # Auto-resolution
    auto_resolve: bool = Field(default=False)
    auto_resolve_condition: Optional[str] = None
    auto_resolve_timeout: Optional[int] = Field(None, description="Minutes")
    
    # Escalation
    escalation_level: int = Field(default=0)
    escalated_at: Optional[datetime] = None
    escalation_contacts: List[str] = Field(default_factory=list)
    
    # Recurrence
    is_recurring: bool = Field(default=False)
    first_occurrence: Optional[datetime] = None
    occurrence_count: int = Field(default=1)
    last_occurrence: datetime = Field(default_factory=datetime.utcnow)
    
    # Actions and Recommendations
    recommended_actions: List[str] = Field(default_factory=list)
    automated_actions_taken: List[str] = Field(default_factory=list)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    expires_at: Optional[datetime] = None

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}
        json_schema_extra = {
            "example": {
                "alert_type": "soil_moisture",
                "severity": "high",
                "title": "Low Soil Moisture Detected",
                "description": "Soil moisture has dropped below 25% in Plot A",
                "current_values": {"soil_moisture": 22.5},
                "threshold_values": {"soil_moisture_min": 30.0},
                "recommended_actions": [
                    "Start irrigation immediately",
                    "Check irrigation schedule",
                    "Verify sensor readings"
                ]
            }
        }

class NotificationChannel(BaseModel):
    """Notification delivery channel"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Channel Information
    farmer_id: PyObjectId = Field(...)
    channel_type: str = Field(..., description="email, sms, push, webhook")
    channel_address: str = Field(..., description="Email, phone number, device token, URL")
    
    # Configuration
    is_active: bool = Field(default=True)
    is_verified: bool = Field(default=False) 
    alert_types: List[AlertType] = Field(default_factory=list)
    severity_filter: List[AlertSeverity] = Field(default_factory=list)
    
    # Scheduling
    quiet_hours: Optional[Dict[str, str]] = Field(None, description="start and end time")
    timezone: str = Field(default="UTC")
    
    # Rate Limiting
    max_alerts_per_hour: int = Field(default=10)
    current_hour_count: int = Field(default=0)
    last_reset: datetime = Field(default_factory=datetime.utcnow)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)

    class Config:
        allow_population_by_field_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}

class AlertRule(BaseModel):
    """Rules for automatic alert generation"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Rule Definition
    name: str = Field(..., min_length=1, max_length=100)
    description: str = Field(..., min_length=1, max_length=500)
    alert_type: AlertType = Field(...)
    severity: AlertSeverity = Field(...)
    
    # Scope
    farmer_id: PyObjectId = Field(...)
    crop_ids: List[PyObjectId] = Field(default_factory=list)
    pod_ids: List[PyObjectId] = Field(default_factory=list)
    
    # Conditions
    conditions: Dict[str, Any] = Field(..., description="Evaluation conditions")
    evaluation_frequency: int = Field(..., description="Check frequency in minutes")
    
    # Thresholds
    threshold_operator: str = Field(..., description="<, >, <=, >=, ==, !=")
    threshold_value: float = Field(...)
    consecutive_violations: int = Field(default=1)
    
    # Actions
    auto_actions: List[str] = Field(default_factory=list)
    escalation_rules: List[Dict[str, Any]] = Field(default_factory=list)
    
    # Status
    is_active: bool = Field(default=True)
    last_evaluated: Optional[datetime] = None
    last_triggered: Optional[datetime] = None
    trigger_count: int = Field(default=0)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)

    class Config:
        allow_population_by_field_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}

class AlertTemplate(BaseModel):
    """Template for alert messages"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Template Information
    name: str = Field(..., min_length=1, max_length=100)
    alert_type: AlertType = Field(...)
    channel_type: str = Field(..., description="email, sms, push, websocket")
    
    # Message Templates
    title_template: str = Field(..., description="Title with placeholders")
    body_template: str = Field(..., description="Message body with placeholders")
    
    # Styling (for rich notifications)
    styling: Optional[Dict[str, Any]] = Field(default_factory=dict)
    
    # Variables
    required_variables: List[str] = Field(default_factory=list)
    optional_variables: List[str] = Field(default_factory=list)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    is_active: bool = Field(default=True)

    class Config:
        allow_population_by_field_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}