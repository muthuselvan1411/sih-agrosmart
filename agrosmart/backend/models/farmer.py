"""
Farmer model for MongoDB
"""
from pydantic import BaseModel, Field, EmailStr
from pydantic_core import core_schema
from typing import Any
from typing import Optional, List, Dict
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

class ContactInfo(BaseModel):
    """Contact information for farmer"""
    phone: str = Field(..., min_length=10, max_length=15)
    email: Optional[EmailStr] = None
    address: str = Field(..., min_length=5)
    district: str = Field(...)
    state: str = Field(...)
    pincode: str = Field(..., min_length=6, max_length=6)

class FarmDetails(BaseModel):
    """Farm details"""
    farm_name: str = Field(..., min_length=1, max_length=100)
    total_area_hectares: float = Field(..., gt=0)
    soil_type: str = Field(..., description="clay, loam, sandy, etc.")
    water_source: List[str] = Field(..., description="bore well, canal, river, etc.")
    location: Dict[str, float] = Field(..., description="GPS coordinates {lat, lng}")

class Farmer(BaseModel):
    """Main farmer model"""
    id: PyObjectId = Field(default_factory=PyObjectId, alias="_id")
    
    # Personal Information
    first_name: str = Field(..., min_length=1, max_length=50)
    last_name: str = Field(..., min_length=1, max_length=50)
    date_of_birth: Optional[datetime] = None
    gender: Optional[str] = Field(None, pattern="^(male|female|other)$")
    
    # Contact Information
    contact_info: ContactInfo
    
    # Farm Information
    farm_details: FarmDetails
    
    # Authentication
    username: str = Field(..., min_length=3, max_length=50, unique=True)
    password_hash: str = Field(...)
    
    # Crops and Management
    active_crops: List[PyObjectId] = Field(default_factory=list)
    total_crops_grown: int = Field(default=0)
    
    # IoT Integration
    iot_devices: List[str] = Field(default_factory=list, description="List of IoT device IDs")
    
    # Subscription and Preferences
    subscription_plan: str = Field(default="basic", description="basic, premium, enterprise")
    notification_preferences: Dict[str, bool] = Field(
        default_factory=lambda: {
            "email_alerts": True,
            "sms_alerts": False,
            "push_notifications": True,
            "irrigation_alerts": True,
            "weather_alerts": True,
            "disease_alerts": True
        }
    )
    
    # Profile
    profile_image_url: Optional[str] = None
    is_verified: bool = Field(default=False)
    verification_documents: List[str] = Field(default_factory=list)
    
    # Metadata
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    last_login: Optional[datetime] = None
    is_active: bool = Field(default=True)

    class Config:
        validate_by_name = True
        arbitrary_types_allowed = True
        json_encoders = {ObjectId: str}
        json_schema_extra = {
            "example": {
                "first_name": "Rajesh",
                "last_name": "Kumar",
                "username": "rajesh_kumar",
                "contact_info": {
                    "phone": "9876543210",
                    "email": "rajesh@example.com",
                    "address": "Village Khandwa, Tehsil Khandwa",
                    "district": "Khandwa",
                    "state": "Madhya Pradesh",
                    "pincode": "450001"
                },
                "farm_details": {
                    "farm_name": "Kumar Farms",
                    "total_area_hectares": 2.5,
                    "soil_type": "clay loam",
                    "water_source": ["bore well", "canal"],
                    "location": {"lat": 21.8245, "lng": 76.3711}
                }
            }
        }

class FarmerCreate(BaseModel):
    """Model for creating a new farmer"""
    first_name: str = Field(..., min_length=1, max_length=50)
    last_name: str = Field(..., min_length=1, max_length=50)
    username: str = Field(..., min_length=3, max_length=50)
    password: str = Field(..., min_length=6)
    contact_info: ContactInfo
    farm_details: FarmDetails
    date_of_birth: Optional[datetime] = None
    gender: Optional[str] = None

class FarmerUpdate(BaseModel):
    """Model for updating farmer information"""
    first_name: Optional[str] = Field(None, min_length=1, max_length=50)
    last_name: Optional[str] = Field(None, min_length=1, max_length=50)
    contact_info: Optional[ContactInfo] = None
    farm_details: Optional[FarmDetails] = None
    notification_preferences: Optional[Dict[str, bool]] = None
    profile_image_url: Optional[str] = None