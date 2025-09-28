"""
Authentication routes (register, login, me) with JWT for Agrosmart
"""
from datetime import datetime, timedelta
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, status, Header
from jose import jwt, JWTError
from bson import ObjectId

from config.db import get_database
from config.app_config import AppConfig
from models.auth import TokenResponse, LoginRequest, RegisterRequest, MeResponse
from models.farmer import FarmerCreate
from routes.farmers import hash_password, farmer_helper

router = APIRouter()


def create_access_token(data: dict, expires_delta: Optional[timedelta] = None) -> str:
    to_encode = data.copy()
    expire = datetime.utcnow() + (expires_delta or timedelta(minutes=AppConfig.ACCESS_TOKEN_EXPIRE_MINUTES))
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, AppConfig.JWT_SECRET, algorithm=AppConfig.JWT_ALGORITHM)
    return encoded_jwt


async def get_current_farmer(authorization: Optional[str] = Header(None), db=Depends(get_database)):
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Not authenticated")
    token = authorization.split(" ", 1)[1]
    try:
        payload = jwt.decode(token, AppConfig.JWT_SECRET, algorithms=[AppConfig.JWT_ALGORITHM])
        farmer_id: str = payload.get("sub")
        if farmer_id is None or not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token")
    except JWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token")

    farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id), "is_active": True})
    if not farmer:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
    return farmer


@router.post("/login", response_model=TokenResponse)
async def login(credentials: LoginRequest, db=Depends(get_database)):
    farmer = await db.farmers.find_one({"username": credentials.username, "is_active": True})
    if not farmer:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials")

    if farmer.get("password_hash") != hash_password(credentials.password):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials")

    await db.farmers.update_one({"_id": farmer["_id"]}, {"$set": {"last_login": datetime.utcnow()}})

    token = create_access_token({"sub": str(farmer["_id"])})
    return TokenResponse(access_token=token, expires_in=AppConfig.ACCESS_TOKEN_EXPIRE_MINUTES * 60)


@router.post("/register", response_model=MeResponse, status_code=201)
async def register(payload: RegisterRequest, db=Depends(get_database)):
    # Check username
    existing = await db.farmers.find_one({"username": payload.username})
    if existing:
        raise HTTPException(status_code=400, detail="Username already exists")

    password_hash = hash_password(payload.password)

    farmer_doc = {
        "first_name": payload.first_name,
        "last_name": payload.last_name,
        "username": payload.username,
        "password_hash": password_hash,
        "contact_info": payload.contact_info,
        "farm_details": payload.farm_details,
        "active_crops": [],
        "total_crops_grown": 0,
        "iot_devices": [],
        "subscription_plan": "basic",
        "notification_preferences": {
            "email_alerts": True,
            "sms_alerts": False,
            "push_notifications": True,
            "irrigation_alerts": True,
            "weather_alerts": True,
            "disease_alerts": True,
        },
        "is_verified": False,
        "verification_documents": [],
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
        "is_active": True,
    }

    result = await db.farmers.insert_one(farmer_doc)
    farmer = await db.farmers.find_one({"_id": result.inserted_id})
    data = farmer_helper(farmer)
    return MeResponse(
        id=data["_id"],
        username=data["username"],
        first_name=data["first_name"],
        last_name=data["last_name"],
        is_active=data["is_active"],
    )


@router.get("/me", response_model=MeResponse)
async def me(current_farmer=Depends(get_current_farmer)):
    data = farmer_helper(current_farmer)
    return MeResponse(
        id=data["_id"],
        username=data["username"],
        first_name=data["first_name"],
        last_name=data["last_name"],
        is_active=data["is_active"],
    )
