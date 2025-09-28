"""
Crop management API routes with CRUD operations and WebSocket integration
"""
from fastapi import APIRouter, HTTPException, Depends, Query, Path
from fastapi.responses import JSONResponse
from typing import Optional, List
from datetime import datetime
import json
from bson import ObjectId

from models.crop import (
    Crop, CropCreate, CropUpdate, SensorData, 
    IrrigationSchedule, CropGrowthStage
)
from config.db import get_database
try:
    # Optional import; if auth router exists, we can use its dependency
    from routes.auth import get_current_farmer
except Exception:
    get_current_farmer = None  # type: ignore

router = APIRouter()

# Helper function to convert ObjectId to string
def crop_helper(crop) -> dict:
    """Convert crop document to dict with string IDs"""
    if crop:
        crop["_id"] = str(crop["_id"])
        if "farmer_id" in crop:
            crop["farmer_id"] = str(crop["farmer_id"])
        if "growth_stages" in crop:
            for stage in crop["growth_stages"]:
                if "_id" in stage:
                    stage["_id"] = str(stage["_id"])
        return crop
    return None

# GET /crops - List all crops with filtering and pagination
@router.get("/", response_description="List all crops")
async def list_crops(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    health_status: Optional[str] = Query(None, description="Filter by health status"),
    is_active: Optional[bool] = Query(True, description="Filter by active status"),
    skip: int = Query(0, ge=0, description="Number of crops to skip"),
    limit: int = Query(100, ge=1, le=1000, description="Number of crops to return"),
    db=Depends(get_database),
    current_farmer=Depends(get_current_farmer) if get_current_farmer else None,
):
    """
    Retrieve a list of crops with optional filtering and pagination
    """
    try:
        # Build filter query
        filter_query = {"is_active": is_active}
        
        # If auth is enabled and a token is provided, scope to that farmer by default
        if current_farmer:
            filter_query["farmer_id"] = current_farmer["_id"]
        elif farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            filter_query["farmer_id"] = ObjectId(farmer_id)
            
        if health_status:
            filter_query["health_status"] = health_status
        
        # Get total count
        total_count = await db.crops.count_documents(filter_query)
        
        # Get crops with pagination
        crops_cursor = db.crops.find(filter_query).skip(skip).limit(limit)
        crops = await crops_cursor.to_list(length=limit)
        
        # Convert ObjectIds to strings
        crops_list = [crop_helper(crop) for crop in crops]
        
        return {
            "crops": crops_list,
            "total_count": total_count,
            "skip": skip,
            "limit": limit,
            "has_more": (skip + limit) < total_count
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving crops: {str(e)}")

# GET /crops/{crop_id} - Get single crop by ID
@router.get("/{crop_id}", response_description="Get a single crop")
async def get_crop(
    crop_id: str = Path(..., description="Crop ID"),
    db=Depends(get_database)
):
    """
    Retrieve a single crop by its ID
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        
        if not crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        return crop_helper(crop)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving crop: {str(e)}")

# POST /crops - Create new crop
@router.post("/", response_description="Create a new crop", status_code=201)
async def create_crop(
    crop_data: CropCreate,
    db=Depends(get_database)
):
    """
    Create a new crop with the provided information
    """
    try:
        # Validate farmer_id
        if not ObjectId.is_valid(crop_data.farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        # Check if farmer exists
        farmer = await db.farmers.find_one({"_id": ObjectId(crop_data.farmer_id)})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Create crop document
        crop_doc = {
            "name": crop_data.name,
            "variety": crop_data.variety,
            "farmer_id": ObjectId(crop_data.farmer_id),
            "plot_id": crop_data.plot_id,
            "location": crop_data.location,
            "area_hectares": crop_data.area_hectares,
            "planting_date": crop_data.planting_date,
            "expected_harvest_date": crop_data.expected_harvest_date,
            "current_growth_stage": "seedling",
            "pod_id": crop_data.pod_id,
            "health_status": "healthy",
            "total_water_used": 0.0,
            "created_at": datetime.utcnow(),
            "updated_at": datetime.utcnow(),
            "is_active": True,
            "notes": crop_data.notes,
            "growth_stages": [],
            "sensor_history": [],
            "irrigation_schedule": [],
            "disease_alerts": [],
            "pest_alerts": []
        }
        
        # Insert crop
        result = await db.crops.insert_one(crop_doc)
        
        # Get the created crop
        created_crop = await db.crops.find_one({"_id": result.inserted_id})
        
        # Update farmer's active crops list
        await db.farmers.update_one(
            {"_id": ObjectId(crop_data.farmer_id)},
            {
                "$push": {"active_crops": result.inserted_id},
                "$inc": {"total_crops_grown": 1},
                "$set": {"updated_at": datetime.utcnow()}
            }
        )
        
        # Broadcast crop creation via WebSocket (would be imported from main.py)
        # await manager.broadcast(json.dumps({
        #     "type": "crop_created",
        #     "crop_id": str(result.inserted_id),
        #     "farmer_id": crop_data.farmer_id,
        #     "crop_name": crop_data.name,
        #     "timestamp": datetime.utcnow().isoformat()
        # }))
        
        return crop_helper(created_crop)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error creating crop: {str(e)}")

# PUT /crops/{crop_id} - Update crop
@router.put("/{crop_id}", response_description="Update a crop")
async def update_crop(
    crop_id: str = Path(..., description="Crop ID"),
    crop_update: CropUpdate = ...,
    db=Depends(get_database)
):
    """
    Update crop information
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        # Check if crop exists
        existing_crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        if not existing_crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        # Build update document
        update_data = {"updated_at": datetime.utcnow()}
        
        if crop_update.name is not None:
            update_data["name"] = crop_update.name
        if crop_update.variety is not None:
            update_data["variety"] = crop_update.variety
        if crop_update.current_growth_stage is not None:
            update_data["current_growth_stage"] = crop_update.current_growth_stage
        if crop_update.health_status is not None:
            update_data["health_status"] = crop_update.health_status
        if crop_update.actual_harvest_date is not None:
            update_data["actual_harvest_date"] = crop_update.actual_harvest_date
        if crop_update.notes is not None:
            update_data["notes"] = crop_update.notes
        if crop_update.is_active is not None:
            update_data["is_active"] = crop_update.is_active
        
        # Update crop
        result = await db.crops.update_one(
            {"_id": ObjectId(crop_id)},
            {"$set": update_data}
        )
        
        if result.modified_count == 0:
            raise HTTPException(status_code=400, detail="No changes made to crop")
        
        # Get updated crop
        updated_crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        
        # Broadcast crop update via WebSocket
        # await manager.broadcast(json.dumps({
        #     "type": "crop_updated",
        #     "crop_id": crop_id,
        #     "changes": update_data,
        #     "timestamp": datetime.utcnow().isoformat()
        # }))
        
        return crop_helper(updated_crop)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error updating crop: {str(e)}")

# DELETE /crops/{crop_id} - Delete crop (soft delete)
@router.delete("/{crop_id}", response_description="Delete a crop")
async def delete_crop(
    crop_id: str = Path(..., description="Crop ID"),
    hard_delete: bool = Query(False, description="Permanently delete the crop"),
    db=Depends(get_database)
):
    """
    Delete a crop (soft delete by default, hard delete if specified)
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        # Check if crop exists
        crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        if not crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        if hard_delete:
            # Permanently delete crop
            result = await db.crops.delete_one({"_id": ObjectId(crop_id)})
            
            # Remove from farmer's active crops
            await db.farmers.update_one(
                {"_id": crop["farmer_id"]},
                {
                    "$pull": {"active_crops": ObjectId(crop_id)},
                    "$set": {"updated_at": datetime.utcnow()}
                }
            )
            
            return {"message": "Crop permanently deleted", "crop_id": crop_id}
        else:
            # Soft delete - mark as inactive
            result = await db.crops.update_one(
                {"_id": ObjectId(crop_id)},
                {
                    "$set": {
                        "is_active": False,
                        "updated_at": datetime.utcnow()
                    }
                }
            )
            
            return {"message": "Crop deactivated", "crop_id": crop_id}
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting crop: {str(e)}")

# POST /crops/{crop_id}/sensor-data - Add sensor data
@router.post("/{crop_id}/sensor-data", response_description="Add sensor data to crop")
async def add_sensor_data(
    crop_id: str = Path(..., description="Crop ID"),
    sensor_data: SensorData = ...,
    db=Depends(get_database)
):
    """
    Add new sensor readings to a crop
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        # Check if crop exists
        crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        if not crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        # Convert sensor data to dict
        sensor_dict = sensor_data.dict()
        
        # Update crop with new sensor data
        result = await db.crops.update_one(
            {"_id": ObjectId(crop_id)},
            {
                "$set": {
                    "latest_sensor_data": sensor_dict,
                    "updated_at": datetime.utcnow()
                },
                "$push": {
                    "sensor_history": {
                        "$each": [sensor_dict],
                        "$slice": -100  # Keep only last 100 readings
                    }
                }
            }
        )
        
        # Broadcast sensor data via WebSocket
        # await manager.broadcast(json.dumps({
        #     "type": "sensor_data_update",
        #     "crop_id": crop_id,
        #     "sensor_data": sensor_dict,
        #     "timestamp": datetime.utcnow().isoformat()
        # }))
        
        return {
            "message": "Sensor data added successfully",
            "crop_id": crop_id,
            "sensor_data": sensor_dict
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error adding sensor data: {str(e)}")

# GET /crops/{crop_id}/sensor-history - Get sensor data history
@router.get("/{crop_id}/sensor-history", response_description="Get crop sensor history")
async def get_sensor_history(
    crop_id: str = Path(..., description="Crop ID"),
    limit: int = Query(50, ge=1, le=1000, description="Number of readings to return"),
    db=Depends(get_database)
):
    """
    Get sensor data history for a crop
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        # Get crop with sensor history
        crop = await db.crops.find_one(
            {"_id": ObjectId(crop_id)},
            {"sensor_history": {"$slice": -limit}, "name": 1, "variety": 1}
        )
        
        if not crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        return {
            "crop_id": crop_id,
            "crop_name": crop["name"],
            "variety": crop["variety"],
            "sensor_history": crop.get("sensor_history", []),
            "count": len(crop.get("sensor_history", []))
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving sensor history: {str(e)}")

# POST /crops/{crop_id}/irrigation-schedule - Add irrigation schedule
@router.post("/{crop_id}/irrigation-schedule", response_description="Add irrigation schedule")
async def add_irrigation_schedule(
    crop_id: str = Path(..., description="Crop ID"),
    schedule: IrrigationSchedule = ...,
    db=Depends(get_database)
):
    """
    Add irrigation schedule to a crop
    """
    try:
        if not ObjectId.is_valid(crop_id):
            raise HTTPException(status_code=400, detail="Invalid crop ID format")
        
        # Check if crop exists
        crop = await db.crops.find_one({"_id": ObjectId(crop_id)})
        if not crop:
            raise HTTPException(status_code=404, detail="Crop not found")
        
        # Add schedule to crop
        schedule_dict = schedule.dict()
        result = await db.crops.update_one(
            {"_id": ObjectId(crop_id)},
            {
                "$push": {"irrigation_schedule": schedule_dict},
                "$set": {"updated_at": datetime.utcnow()}
            }
        )
        
        return {
            "message": "Irrigation schedule added successfully",
            "crop_id": crop_id,
            "schedule": schedule_dict
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error adding irrigation schedule: {str(e)}")

# GET /crops/statistics - Get crop statistics
@router.get("/statistics/overview", response_description="Get crop statistics")
async def get_crop_statistics(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    db=Depends(get_database)
):
    """
    Get comprehensive crop statistics
    """
    try:
        # Build match stage for aggregation
        match_stage = {"is_active": True}
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            match_stage["farmer_id"] = ObjectId(farmer_id)
        
        # Aggregation pipeline
        pipeline = [
            {"$match": match_stage},
            {
                "$group": {
                    "_id": None,
                    "total_crops": {"$sum": 1},
                    "total_area": {"$sum": "$area_hectares"},
                    "healthy_crops": {
                        "$sum": {"$cond": [{"$eq": ["$health_status", "healthy"]}, 1, 0]}
                    },
                    "warning_crops": {
                        "$sum": {"$cond": [{"$eq": ["$health_status", "warning"]}, 1, 0]}
                    },
                    "critical_crops": {
                        "$sum": {"$cond": [{"$eq": ["$health_status", "critical"]}, 1, 0]}
                    },
                    "total_water_used": {"$sum": "$total_water_used"},
                    "avg_area": {"$avg": "$area_hectares"}
                }
            }
        ]
        
        result = await db.crops.aggregate(pipeline).to_list(length=1)
        
        if not result:
            return {
                "total_crops": 0,
                "total_area": 0.0,
                "healthy_crops": 0,
                "warning_crops": 0,
                "critical_crops": 0,
                "total_water_used": 0.0,
                "avg_area": 0.0
            }
        
        stats = result[0]
        stats.pop("_id", None)
        
        return stats
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving statistics: {str(e)}")