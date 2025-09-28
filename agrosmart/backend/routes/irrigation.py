"""
Irrigation system API routes with real-time control via WebSocket
"""
from fastapi import APIRouter, HTTPException, Depends, Query, Path
from fastapi.responses import JSONResponse
from typing import Optional, List
from datetime import datetime, timedelta
import json
from bson import ObjectId

from models.irrigation import (
    IrrigationPod, IrrigationValve, IrrigationSchedule, 
    IrrigationCommand, IrrigationLog, IrrigationStatus, ValveStatus
)
from config.db import get_database

router = APIRouter()

# Helper functions
def irrigation_helper(doc) -> dict:
    """Convert irrigation document to dict with string IDs"""
    if doc:
        doc["_id"] = str(doc["_id"])
        if "farmer_id" in doc:
            doc["farmer_id"] = str(doc["farmer_id"])
        if "pod_id" in doc and isinstance(doc["pod_id"], ObjectId):
            doc["pod_id"] = str(doc["pod_id"])
        if "valve_id" in doc and isinstance(doc["valve_id"], ObjectId):
            doc["valve_id"] = str(doc["valve_id"])
        if "assigned_crops" in doc:
            doc["assigned_crops"] = [str(crop_id) for crop_id in doc["assigned_crops"]]
        return doc
    return None

# ============ IRRIGATION PODS ============

# GET /irrigation/pods - List all irrigation pods
@router.get("/pods", response_description="List all irrigation pods")
async def list_irrigation_pods(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    is_online: Optional[bool] = Query(None, description="Filter by online status"),
    status: Optional[str] = Query(None, description="Filter by pod status"),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db=Depends(get_database)
):
    """List irrigation pods with filtering"""
    try:
        filter_query = {"is_active": True}
        
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            filter_query["farmer_id"] = ObjectId(farmer_id)
        
        if is_online is not None:
            filter_query["is_online"] = is_online
        
        if status:
            filter_query["status"] = status
        
        total_count = await db.irrigation_pods.count_documents(filter_query)
        
        pods_cursor = db.irrigation_pods.find(filter_query).skip(skip).limit(limit)
        pods = await pods_cursor.to_list(length=limit)
        
        pods_list = [irrigation_helper(pod) for pod in pods]
        
        return {
            "pods": pods_list,
            "total_count": total_count,
            "skip": skip,
            "limit": limit,
            "has_more": (skip + limit) < total_count
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving pods: {str(e)}")

# GET /irrigation/pods/{pod_id} - Get single pod
@router.get("/pods/{pod_id}", response_description="Get irrigation pod")
async def get_irrigation_pod(
    pod_id: str = Path(..., description="Pod ID"),
    db=Depends(get_database)
):
    """Get single irrigation pod details"""
    try:
        if not ObjectId.is_valid(pod_id):
            raise HTTPException(status_code=400, detail="Invalid pod ID format")
        
        pod = await db.irrigation_pods.find_one({"_id": ObjectId(pod_id)})
        if not pod:
            raise HTTPException(status_code=404, detail="Irrigation pod not found")
        
        return irrigation_helper(pod)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving pod: {str(e)}")

# POST /irrigation/pods - Create new irrigation pod
@router.post("/pods", response_description="Create irrigation pod", status_code=201)
async def create_irrigation_pod(
    pod_data: dict,  # Simplified for demo
    db=Depends(get_database)
):
    """Create new irrigation pod"""
    try:
        # Validate required fields
        required_fields = ["pod_id", "device_name", "model", "farmer_id", "location", "max_valves", "flow_rate_lpm"]
        for field in required_fields:
            if field not in pod_data:
                raise HTTPException(status_code=400, detail=f"Missing required field: {field}")
        
        # Check if pod_id already exists
        existing_pod = await db.irrigation_pods.find_one({"pod_id": pod_data["pod_id"]})
        if existing_pod:
            raise HTTPException(status_code=400, detail="Pod ID already exists")
        
        # Validate farmer_id
        if not ObjectId.is_valid(pod_data["farmer_id"]):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        farmer = await db.farmers.find_one({"_id": ObjectId(pod_data["farmer_id"])})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Create pod document
        pod_doc = {
            "pod_id": pod_data["pod_id"],
            "device_name": pod_data["device_name"],
            "model": pod_data["model"],
            "firmware_version": pod_data.get("firmware_version", "1.0.0"),
            "location": pod_data["location"],
            "farm_id": ObjectId(pod_data["farmer_id"]),  # Using farmer_id as farm_id for simplicity
            "farmer_id": ObjectId(pod_data["farmer_id"]),
            "assigned_crops": [],
            "max_valves": pod_data["max_valves"],
            "flow_rate_lpm": pod_data["flow_rate_lpm"],
            "pressure_rating": pod_data.get("pressure_rating", 3.0),
            "power_source": pod_data.get("power_source", "solar"),
            "battery_level": pod_data.get("battery_level", 100.0),
            "status": IrrigationStatus.IDLE,
            "is_online": False,
            "installation_date": datetime.utcnow(),
            "created_at": datetime.utcnow(),
            "updated_at": datetime.utcnow(),
            "is_active": True
        }
        
        # Insert pod
        result = await db.irrigation_pods.insert_one(pod_doc)
        
        # Get created pod
        created_pod = await db.irrigation_pods.find_one({"_id": result.inserted_id})
        
        return irrigation_helper(created_pod)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error creating pod: {str(e)}")

# ============ IRRIGATION VALVES ============

# GET /irrigation/pods/{pod_id}/valves - Get valves for a pod
@router.get("/pods/{pod_id}/valves", response_description="Get pod valves")
async def get_pod_valves(
    pod_id: str = Path(..., description="Pod ID"),
    db=Depends(get_database)
):
    """Get all valves for a specific pod"""
    try:
        if not ObjectId.is_valid(pod_id):
            raise HTTPException(status_code=400, detail="Invalid pod ID format")
        
        # Check if pod exists
        pod = await db.irrigation_pods.find_one({"_id": ObjectId(pod_id)})
        if not pod:
            raise HTTPException(status_code=404, detail="Irrigation pod not found")
        
        # Get valves for this pod
        valves_cursor = db.irrigation_valves.find({"pod_id": ObjectId(pod_id), "is_active": True})
        valves = await valves_cursor.to_list(length=None)
        
        valves_list = [irrigation_helper(valve) for valve in valves]
        
        return {
            "pod_id": pod_id,
            "pod_name": pod["device_name"],
            "valves": valves_list,
            "total_valves": len(valves_list)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving valves: {str(e)}")

# POST /irrigation/pods/{pod_id}/valves - Create valve for pod
@router.post("/pods/{pod_id}/valves", response_description="Create valve", status_code=201)
async def create_valve(
    pod_id: str,
    valve_data: dict,  # Simplified for demo
    db=Depends(get_database)
):
    """Create new valve for irrigation pod"""
    try:
        if not ObjectId.is_valid(pod_id):
            raise HTTPException(status_code=400, detail="Invalid pod ID format")
        
        # Check if pod exists
        pod = await db.irrigation_pods.find_one({"_id": ObjectId(pod_id)})
        if not pod:
            raise HTTPException(status_code=404, detail="Irrigation pod not found")
        
        # Check valve capacity
        existing_valves_count = await db.irrigation_valves.count_documents({
            "pod_id": ObjectId(pod_id),
            "is_active": True
        })
        
        if existing_valves_count >= pod["max_valves"]:
            raise HTTPException(
                status_code=400, 
                detail=f"Pod has reached maximum valve capacity ({pod['max_valves']})"
            )
        
        # Create valve document
        valve_doc = {
            "valve_id": valve_data.get("valve_id", f"VALVE_{existing_valves_count + 1}"),
            "pod_id": ObjectId(pod_id),
            "valve_number": existing_valves_count + 1,
            "name": valve_data.get("name", f"Valve {existing_valves_count + 1}"),
            "crop_id": ObjectId(valve_data["crop_id"]) if valve_data.get("crop_id") else None,
            "zone_area": valve_data.get("zone_area", 100.0),
            "status": ValveStatus.CLOSED,
            "flow_rate": 0.0,
            "pressure": 0.0,
            "is_scheduled": False,
            "manual_override": False,
            "auto_mode": True,
            "total_runtime_minutes": 0,
            "total_water_used_liters": 0.0,
            "created_at": datetime.utcnow(),
            "updated_at": datetime.utcnow(),
            "is_active": True
        }
        
        # Insert valve
        result = await db.irrigation_valves.insert_one(valve_doc)
        
        # Get created valve
        created_valve = await db.irrigation_valves.find_one({"_id": result.inserted_id})
        
        return irrigation_helper(created_valve)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error creating valve: {str(e)}")

# ============ IRRIGATION CONTROL ============

# POST /irrigation/control/start - Start irrigation
@router.post("/control/start", response_description="Start irrigation")
async def start_irrigation(
    command: dict,  # Contains valve_ids, duration, etc.
    db=Depends(get_database)
):
    """Start irrigation for specified valves"""
    try:
        valve_ids = command.get("valve_ids", [])
        duration_minutes = command.get("duration_minutes", 10)
        user_id = command.get("user_id")
        
        if not valve_ids:
            raise HTTPException(status_code=400, detail="No valve IDs provided")
        
        # Validate valve IDs and get valves
        valid_valve_ids = []
        valves = []
        
        for valve_id in valve_ids:
            if not ObjectId.is_valid(valve_id):
                continue
            
            valve = await db.irrigation_valves.find_one({"_id": ObjectId(valve_id), "is_active": True})
            if valve:
                valid_valve_ids.append(ObjectId(valve_id))
                valves.append(valve)
        
        if not valid_valve_ids:
            raise HTTPException(status_code=404, detail="No valid valves found")
        
        # Update valve statuses to OPEN
        result = await db.irrigation_valves.update_many(
            {"_id": {"$in": valid_valve_ids}},
            {
                "$set": {
                    "status": ValveStatus.OPEN,
                    "last_operation_start": datetime.utcnow(),
                    "updated_at": datetime.utcnow()
                }
            }
        )
        
        # Create irrigation logs
        logs = []
        for valve in valves:
            log_doc = {
                "pod_id": valve["pod_id"],
                "valve_id": valve["_id"],
                "operation_type": "manual",
                "start_time": datetime.utcnow(),
                "planned_duration": duration_minutes,
                "water_used_liters": 0.0,
                "average_flow_rate": 0.0,
                "average_pressure": 0.0,
                "triggered_by": "manual",
                "user_id": ObjectId(user_id) if user_id and ObjectId.is_valid(user_id) else None,
                "crop_id": valve.get("crop_id"),
                "status": "running",
                "created_at": datetime.utcnow()
            }
            logs.append(log_doc)
        
        # Insert logs
        if logs:
            await db.irrigation_logs.insert_many(logs)
        
        # Broadcast irrigation start via WebSocket
        # This would be connected to the WebSocket manager from main.py
        broadcast_message = {
            "type": "irrigation_started",
            "valve_ids": [str(vid) for vid in valid_valve_ids],
            "duration_minutes": duration_minutes,
            "timestamp": datetime.utcnow().isoformat(),
            "user_id": user_id
        }
        
        return {
            "message": "Irrigation started successfully",
            "valve_ids": [str(vid) for vid in valid_valve_ids],
            "duration_minutes": duration_minutes,
            "affected_valves": result.modified_count,
            "status": "running"
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error starting irrigation: {str(e)}")

# POST /irrigation/control/stop - Stop irrigation
@router.post("/control/stop", response_description="Stop irrigation")
async def stop_irrigation(
    command: dict,  # Contains valve_ids
    db=Depends(get_database)
):
    """Stop irrigation for specified valves"""
    try:
        valve_ids = command.get("valve_ids", [])
        user_id = command.get("user_id")
        
        if not valve_ids:
            raise HTTPException(status_code=400, detail="No valve IDs provided")
        
        # Validate valve IDs
        valid_valve_ids = []
        for valve_id in valve_ids:
            if ObjectId.is_valid(valve_id):
                valid_valve_ids.append(ObjectId(valve_id))
        
        if not valid_valve_ids:
            raise HTTPException(status_code=400, detail="No valid valve IDs provided")
        
        # Update valve statuses to CLOSED
        result = await db.irrigation_valves.update_many(
            {"_id": {"$in": valid_valve_ids}},
            {
                "$set": {
                    "status": ValveStatus.CLOSED,
                    "last_operation_end": datetime.utcnow(),
                    "flow_rate": 0.0,
                    "pressure": 0.0,
                    "updated_at": datetime.utcnow()
                }
            }
        )
        
        # Update running irrigation logs
        await db.irrigation_logs.update_many(
            {
                "valve_id": {"$in": valid_valve_ids},
                "status": "running"
            },
            {
                "$set": {
                    "end_time": datetime.utcnow(),
                    "status": "completed"
                }
            }
        )
        
        # Broadcast irrigation stop via WebSocket
        broadcast_message = {
            "type": "irrigation_stopped",
            "valve_ids": [str(vid) for vid in valid_valve_ids],
            "timestamp": datetime.utcnow().isoformat(),
            "user_id": user_id
        }
        
        return {
            "message": "Irrigation stopped successfully",
            "valve_ids": [str(vid) for vid in valid_valve_ids],
            "affected_valves": result.modified_count,
            "status": "stopped"
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error stopping irrigation: {str(e)}")

# GET /irrigation/status - Get irrigation system status
@router.get("/status", response_description="Get irrigation system status")
async def get_irrigation_status(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    db=Depends(get_database)
):
    """Get real-time irrigation system status"""
    try:
        # Build filter query
        pod_filter = {"is_active": True}
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            pod_filter["farmer_id"] = ObjectId(farmer_id)
        
        # Get pods
        pods_cursor = db.irrigation_pods.find(pod_filter)
        pods = await pods_cursor.to_list(length=None)
        
        status_data = {
            "timestamp": datetime.utcnow().isoformat(),
            "total_pods": len(pods),
            "online_pods": sum(1 for pod in pods if pod.get("is_online", False)),
            "pods": []
        }
        
        # Get valve status for each pod
        for pod in pods:
            valves_cursor = db.irrigation_valves.find({
                "pod_id": pod["_id"],
                "is_active": True
            })
            valves = await valves_cursor.to_list(length=None)
            
            pod_status = {
                "pod_id": str(pod["_id"]),
                "pod_name": pod["device_name"],
                "status": pod["status"],
                "is_online": pod.get("is_online", False),
                "battery_level": pod.get("battery_level"),
                "total_valves": len(valves),
                "active_valves": sum(1 for valve in valves if valve["status"] == ValveStatus.OPEN),
                "valves": [
                    {
                        "valve_id": str(valve["_id"]),
                        "name": valve["name"],
                        "status": valve["status"],
                        "flow_rate": valve.get("flow_rate", 0.0),
                        "pressure": valve.get("pressure", 0.0)
                    }
                    for valve in valves
                ]
            }
            
            status_data["pods"].append(pod_status)
        
        return status_data
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving irrigation status: {str(e)}")

# ============ IRRIGATION SCHEDULES ============

# GET /irrigation/schedules - List irrigation schedules
@router.get("/schedules", response_description="List irrigation schedules")
async def list_irrigation_schedules(
    valve_id: Optional[str] = Query(None, description="Filter by valve ID"),
    is_active: Optional[bool] = Query(True, description="Filter by active schedules"),
    db=Depends(get_database)
):
    """List irrigation schedules"""
    try:
        filter_query = {}
        
        if valve_id:
            if not ObjectId.is_valid(valve_id):
                raise HTTPException(status_code=400, detail="Invalid valve ID format")
            filter_query["valve_id"] = ObjectId(valve_id)
        
        if is_active is not None:
            filter_query["is_active"] = is_active
        
        schedules_cursor = db.irrigation_schedules.find(filter_query)
        schedules = await schedules_cursor.to_list(length=None)
        
        schedules_list = [irrigation_helper(schedule) for schedule in schedules]
        
        return {
            "schedules": schedules_list,
            "total_count": len(schedules_list)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving schedules: {str(e)}")

# GET /irrigation/logs - Get irrigation logs
@router.get("/logs", response_description="Get irrigation logs")
async def get_irrigation_logs(
    pod_id: Optional[str] = Query(None, description="Filter by pod ID"),
    valve_id: Optional[str] = Query(None, description="Filter by valve ID"),
    days: int = Query(7, ge=1, le=90, description="Number of days to retrieve"),
    limit: int = Query(100, ge=1, le=1000),
    db=Depends(get_database)
):
    """Get irrigation operation logs"""
    try:
        # Build filter query
        filter_query = {
            "created_at": {
                "$gte": datetime.utcnow() - timedelta(days=days)
            }
        }
        
        if pod_id:
            if not ObjectId.is_valid(pod_id):
                raise HTTPException(status_code=400, detail="Invalid pod ID format")
            filter_query["pod_id"] = ObjectId(pod_id)
        
        if valve_id:
            if not ObjectId.is_valid(valve_id):
                raise HTTPException(status_code=400, detail="Invalid valve ID format")
            filter_query["valve_id"] = ObjectId(valve_id)
        
        # Get logs
        logs_cursor = db.irrigation_logs.find(filter_query).sort("created_at", -1).limit(limit)
        logs = await logs_cursor.to_list(length=limit)
        
        logs_list = [irrigation_helper(log) for log in logs]
        
        return {
            "logs": logs_list,
            "total_count": len(logs_list),
            "days_range": days
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving logs: {str(e)}")

# GET /irrigation/statistics - Get irrigation statistics
@router.get("/statistics", response_description="Get irrigation statistics")
async def get_irrigation_statistics(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    days: int = Query(30, ge=1, le=365, description="Number of days for statistics"),
    db=Depends(get_database)
):
    """Get irrigation system statistics"""
    try:
        # Build match stage
        match_stage = {
            "created_at": {
                "$gte": datetime.utcnow() - timedelta(days=days)
            }
        }
        
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            
            # Get pods for this farmer
            farmer_pods = db.irrigation_pods.find({"farmer_id": ObjectId(farmer_id)})
            pod_ids = [pod["_id"] async for pod in farmer_pods]
            
            if pod_ids:
                match_stage["pod_id"] = {"$in": pod_ids}
            else:
                return {
                    "total_operations": 0,
                    "total_water_used": 0.0,
                    "total_runtime_hours": 0.0,
                    "avg_operation_duration": 0.0,
                    "days_range": days
                }
        
        # Aggregation pipeline
        pipeline = [
            {"$match": match_stage},
            {
                "$group": {
                    "_id": None,
                    "total_operations": {"$sum": 1},
                    "total_water_used": {"$sum": "$water_used_liters"},
                    "total_runtime_minutes": {"$sum": "$actual_duration"},
                    "avg_duration": {"$avg": "$actual_duration"},
                    "completed_operations": {
                        "$sum": {"$cond": [{"$eq": ["$status", "completed"]}, 1, 0]}
                    },
                    "failed_operations": {
                        "$sum": {"$cond": [{"$eq": ["$status", "failed"]}, 1, 0]}
                    }
                }
            }
        ]
        
        result = await db.irrigation_logs.aggregate(pipeline).to_list(length=1)
        
        if not result:
            return {
                "total_operations": 0,
                "total_water_used": 0.0,
                "total_runtime_hours": 0.0,
                "avg_operation_duration": 0.0,
                "completed_operations": 0,
                "failed_operations": 0,
                "days_range": days
            }
        
        stats = result[0]
        stats.pop("_id", None)
        
        # Convert runtime to hours
        stats["total_runtime_hours"] = round(stats.get("total_runtime_minutes", 0) / 60, 2)
        
        # Add days range
        stats["days_range"] = days
        
        return stats
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving statistics: {str(e)}")