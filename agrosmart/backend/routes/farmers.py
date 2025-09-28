"""
Farmer management API routes with CRUD operations
"""
from fastapi import APIRouter, HTTPException, Depends, Query, Path
from fastapi.responses import JSONResponse
from typing import Optional, List
from datetime import datetime
import hashlib
import json
from bson import ObjectId

from models.farmer import Farmer, FarmerCreate, FarmerUpdate
from config.db import get_database

router = APIRouter()

# Helper function to hash passwords
def hash_password(password: str) -> str:
    """Hash password using SHA-256"""
    return hashlib.sha256(password.encode()).hexdigest()

# Helper function to convert ObjectId to string
def farmer_helper(farmer) -> dict:
    """Convert farmer document to dict with string IDs"""
    if farmer:
        farmer["_id"] = str(farmer["_id"])
        if "active_crops" in farmer:
            farmer["active_crops"] = [str(crop_id) for crop_id in farmer["active_crops"]]
        # Remove sensitive information
        farmer.pop("password_hash", None)
        return farmer
    return None

# GET /farmers - List all farmers with filtering and pagination
@router.get("/", response_description="List all farmers")
async def list_farmers(
    state: Optional[str] = Query(None, description="Filter by state"),
    district: Optional[str] = Query(None, description="Filter by district"),
    is_active: Optional[bool] = Query(True, description="Filter by active status"),
    skip: int = Query(0, ge=0, description="Number of farmers to skip"),
    limit: int = Query(100, ge=1, le=1000, description="Number of farmers to return"),
    db=Depends(get_database)
):
    """
    Retrieve a list of farmers with optional filtering and pagination
    """
    try:
        # Build filter query
        filter_query = {"is_active": is_active}
        
        if state:
            filter_query["contact_info.state"] = {"$regex": state, "$options": "i"}
        if district:
            filter_query["contact_info.district"] = {"$regex": district, "$options": "i"}
        
        # Get total count
        total_count = await db.farmers.count_documents(filter_query)
        
        # Get farmers with pagination
        farmers_cursor = db.farmers.find(filter_query).skip(skip).limit(limit)
        farmers = await farmers_cursor.to_list(length=limit)
        
        # Convert ObjectIds to strings and remove sensitive data
        farmers_list = [farmer_helper(farmer) for farmer in farmers]
        
        return {
            "farmers": farmers_list,
            "total_count": total_count,
            "skip": skip,
            "limit": limit,
            "has_more": (skip + limit) < total_count
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving farmers: {str(e)}")

# GET /farmers/{farmer_id} - Get single farmer by ID
@router.get("/{farmer_id}", response_description="Get a single farmer")
async def get_farmer(
    farmer_id: str = Path(..., description="Farmer ID"),
    db=Depends(get_database)
):
    """
    Retrieve a single farmer by their ID
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        return farmer_helper(farmer)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving farmer: {str(e)}")

# POST /farmers - Create new farmer
@router.post("/", response_description="Create a new farmer", status_code=201)
async def create_farmer(
    farmer_data: FarmerCreate,
    db=Depends(get_database)
):
    """
    Create a new farmer with the provided information
    """
    try:
        # Check if username already exists
        existing_farmer = await db.farmers.find_one({"username": farmer_data.username})
        if existing_farmer:
            raise HTTPException(status_code=400, detail="Username already exists")
        
        # Hash password
        password_hash = hash_password(farmer_data.password)
        
        # Create farmer document
        farmer_doc = {
            "first_name": farmer_data.first_name,
            "last_name": farmer_data.last_name,
            "username": farmer_data.username,
            "password_hash": password_hash,
            "contact_info": farmer_data.contact_info.dict(),
            "farm_details": farmer_data.farm_details.dict(),
            "date_of_birth": farmer_data.date_of_birth,
            "gender": farmer_data.gender,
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
                "disease_alerts": True
            },
            "is_verified": False,
            "verification_documents": [],
            "created_at": datetime.utcnow(),
            "updated_at": datetime.utcnow(),
            "is_active": True
        }
        
        # Insert farmer
        result = await db.farmers.insert_one(farmer_doc)
        
        # Get the created farmer
        created_farmer = await db.farmers.find_one({"_id": result.inserted_id})
        
        return farmer_helper(created_farmer)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error creating farmer: {str(e)}")

# PUT /farmers/{farmer_id} - Update farmer
@router.put("/{farmer_id}", response_description="Update a farmer")
async def update_farmer(
    farmer_id: str = Path(..., description="Farmer ID"),
    farmer_update: FarmerUpdate = ...,
    db=Depends(get_database)
):
    """
    Update farmer information
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        # Check if farmer exists
        existing_farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        if not existing_farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Build update document
        update_data = {"updated_at": datetime.utcnow()}
        
        if farmer_update.first_name is not None:
            update_data["first_name"] = farmer_update.first_name
        if farmer_update.last_name is not None:
            update_data["last_name"] = farmer_update.last_name
        if farmer_update.contact_info is not None:
            update_data["contact_info"] = farmer_update.contact_info.dict()
        if farmer_update.farm_details is not None:
            update_data["farm_details"] = farmer_update.farm_details.dict()
        if farmer_update.notification_preferences is not None:
            update_data["notification_preferences"] = farmer_update.notification_preferences
        if farmer_update.profile_image_url is not None:
            update_data["profile_image_url"] = farmer_update.profile_image_url
        
        # Update farmer
        result = await db.farmers.update_one(
            {"_id": ObjectId(farmer_id)},
            {"$set": update_data}
        )
        
        if result.modified_count == 0:
            raise HTTPException(status_code=400, detail="No changes made to farmer")
        
        # Get updated farmer
        updated_farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        
        return farmer_helper(updated_farmer)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error updating farmer: {str(e)}")

# DELETE /farmers/{farmer_id} - Delete farmer (soft delete)
@router.delete("/{farmer_id}", response_description="Delete a farmer")
async def delete_farmer(
    farmer_id: str = Path(..., description="Farmer ID"),
    hard_delete: bool = Query(False, description="Permanently delete the farmer"),
    db=Depends(get_database)
):
    """
    Delete a farmer (soft delete by default, hard delete if specified)
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        # Check if farmer exists
        farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        if hard_delete:
            # Check if farmer has active crops
            active_crops_count = await db.crops.count_documents({
                "farmer_id": ObjectId(farmer_id),
                "is_active": True
            })
            
            if active_crops_count > 0:
                raise HTTPException(
                    status_code=400, 
                    detail=f"Cannot delete farmer with {active_crops_count} active crops"
                )
            
            # Permanently delete farmer
            result = await db.farmers.delete_one({"_id": ObjectId(farmer_id)})
            
            return {"message": "Farmer permanently deleted", "farmer_id": farmer_id}
        else:
            # Soft delete - mark as inactive
            result = await db.farmers.update_one(
                {"_id": ObjectId(farmer_id)},
                {
                    "$set": {
                        "is_active": False,
                        "updated_at": datetime.utcnow()
                    }
                }
            )
            
            return {"message": "Farmer deactivated", "farmer_id": farmer_id}
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting farmer: {str(e)}")

# GET /farmers/{farmer_id}/crops - Get farmer's crops
@router.get("/{farmer_id}/crops", response_description="Get farmer's crops")
async def get_farmer_crops(
    farmer_id: str = Path(..., description="Farmer ID"),
    is_active: Optional[bool] = Query(True, description="Filter by active crops"),
    db=Depends(get_database)
):
    """
    Get all crops belonging to a specific farmer
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        # Check if farmer exists
        farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Get farmer's crops
        filter_query = {"farmer_id": ObjectId(farmer_id)}
        if is_active is not None:
            filter_query["is_active"] = is_active
        
        crops_cursor = db.crops.find(filter_query)
        crops = await crops_cursor.to_list(length=None)
        
        # Convert ObjectIds to strings
        from routes.crops import crop_helper
        crops_list = [crop_helper(crop) for crop in crops]
        
        return {
            "farmer_id": farmer_id,
            "farmer_name": f"{farmer['first_name']} {farmer['last_name']}",
            "crops": crops_list,
            "total_crops": len(crops_list)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving farmer crops: {str(e)}")

# POST /farmers/{farmer_id}/iot-devices - Add IoT device to farmer
@router.post("/{farmer_id}/iot-devices", response_description="Add IoT device to farmer")
async def add_iot_device(
    farmer_id: str = Path(..., description="Farmer ID"),
    device_id: str = ...,
    db=Depends(get_database)
):
    """
    Add an IoT device to a farmer's account
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        # Check if farmer exists
        farmer = await db.farmers.find_one({"_id": ObjectId(farmer_id)})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Check if device is already associated
        if device_id in farmer.get("iot_devices", []):
            raise HTTPException(status_code=400, detail="Device already associated with farmer")
        
        # Add device to farmer
        result = await db.farmers.update_one(
            {"_id": ObjectId(farmer_id)},
            {
                "$push": {"iot_devices": device_id},
                "$set": {"updated_at": datetime.utcnow()}
            }
        )
        
        return {
            "message": "IoT device added successfully",
            "farmer_id": farmer_id,
            "device_id": device_id
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error adding IoT device: {str(e)}")

# GET /farmers/statistics - Get farmer statistics
@router.get("/statistics/overview", response_description="Get farmer statistics")
async def get_farmer_statistics(
    state: Optional[str] = Query(None, description="Filter by state"),
    db=Depends(get_database)
):
    """
    Get comprehensive farmer statistics
    """
    try:
        # Build match stage for aggregation
        match_stage = {"is_active": True}
        if state:
            match_stage["contact_info.state"] = {"$regex": state, "$options": "i"}
        
        # Aggregation pipeline
        pipeline = [
            {"$match": match_stage},
            {
                "$group": {
                    "_id": None,
                    "total_farmers": {"$sum": 1},
                    "verified_farmers": {
                        "$sum": {"$cond": ["$is_verified", 1, 0]}
                    },
                    "total_farm_area": {"$sum": "$farm_details.total_area_hectares"},
                    "avg_farm_size": {"$avg": "$farm_details.total_area_hectares"},
                    "total_crops": {"$sum": "$total_crops_grown"},
                    "avg_crops_per_farmer": {"$avg": "$total_crops_grown"}
                }
            }
        ]
        
        result = await db.farmers.aggregate(pipeline).to_list(length=1)
        
        if not result:
            return {
                "total_farmers": 0,
                "verified_farmers": 0,
                "total_farm_area": 0.0,
                "avg_farm_size": 0.0,
                "total_crops": 0,
                "avg_crops_per_farmer": 0.0
            }
        
        stats = result[0]
        stats.pop("_id", None)
        
        return stats
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving statistics: {str(e)}")

# POST /farmers/authenticate - Simple authentication
@router.post("/authenticate", response_description="Authenticate farmer")
async def authenticate_farmer(
    username: str,
    password: str,
    db=Depends(get_database)
):
    """
    Authenticate farmer with username and password
    """
    try:
        # Find farmer by username
        farmer = await db.farmers.find_one({"username": username, "is_active": True})
        if not farmer:
            raise HTTPException(status_code=401, detail="Invalid credentials")
        
        # Check password
        password_hash = hash_password(password)
        if farmer["password_hash"] != password_hash:
            raise HTTPException(status_code=401, detail="Invalid credentials")
        
        # Update last login
        await db.farmers.update_one(
            {"_id": farmer["_id"]},
            {"$set": {"last_login": datetime.utcnow()}}
        )
        
        return {
            "message": "Authentication successful",
            "farmer_id": str(farmer["_id"]),
            "farmer_name": f"{farmer['first_name']} {farmer['last_name']}",
            "username": farmer["username"]
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Authentication error: {str(e)}")