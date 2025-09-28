"""
Alert and notification API routes with real-time WebSocket integration
"""
from fastapi import APIRouter, HTTPException, Depends, Query, Path
from fastapi.responses import JSONResponse
from typing import Optional, List
from datetime import datetime, timedelta
import json
from bson import ObjectId

from models.alert import (
    Alert, AlertType, AlertSeverity, AlertStatus,
    NotificationChannel, AlertRule, AlertTemplate
)
from config.db import get_database

router = APIRouter()

# Helper function
def alert_helper(alert) -> dict:
    """Convert alert document to dict with string IDs"""
    if alert:
        alert["_id"] = str(alert["_id"])
        if "farmer_id" in alert:
            alert["farmer_id"] = str(alert["farmer_id"])
        if "crop_id" in alert and alert["crop_id"]:
            alert["crop_id"] = str(alert["crop_id"])
        if "pod_id" in alert and alert["pod_id"]:
            alert["pod_id"] = str(alert["pod_id"])
        if "valve_id" in alert and alert["valve_id"]:
            alert["valve_id"] = str(alert["valve_id"])
        if "acknowledged_by" in alert and alert["acknowledged_by"]:
            alert["acknowledged_by"] = str(alert["acknowledged_by"])
        return alert
    return None

# ============ ALERTS ============

# GET /alerts - List alerts with filtering and pagination
@router.get("/", response_description="List alerts")
async def list_alerts(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    alert_type: Optional[str] = Query(None, description="Filter by alert type"),
    severity: Optional[str] = Query(None, description="Filter by severity"),
    status: Optional[str] = Query(None, description="Filter by status"),
    is_active: Optional[bool] = Query(True, description="Filter active alerts"),
    days: int = Query(7, ge=1, le=90, description="Number of days to retrieve"),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db=Depends(get_database)
):
    """
    Retrieve alerts with optional filtering and pagination
    """
    try:
        # Build filter query
        filter_query = {
            "created_at": {
                "$gte": datetime.utcnow() - timedelta(days=days)
            }
        }
        
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            filter_query["farmer_id"] = ObjectId(farmer_id)
        
        if alert_type:
            filter_query["alert_type"] = alert_type
        
        if severity:
            filter_query["severity"] = severity
        
        if status:
            filter_query["status"] = status
        elif is_active:
            filter_query["status"] = {"$in": [AlertStatus.ACTIVE, AlertStatus.ACKNOWLEDGED]}
        
        # Get total count
        total_count = await db.alerts.count_documents(filter_query)
        
        # Get alerts with pagination, sorted by creation time (newest first)
        alerts_cursor = db.alerts.find(filter_query).sort("created_at", -1).skip(skip).limit(limit)
        alerts = await alerts_cursor.to_list(length=limit)
        
        # Convert ObjectIds to strings
        alerts_list = [alert_helper(alert) for alert in alerts]
        
        return {
            "alerts": alerts_list,
            "total_count": total_count,
            "skip": skip,
            "limit": limit,
            "days_range": days,
            "has_more": (skip + limit) < total_count
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving alerts: {str(e)}")

# GET /alerts/{alert_id} - Get single alert
@router.get("/{alert_id}", response_description="Get single alert")
async def get_alert(
    alert_id: str = Path(..., description="Alert ID"),
    db=Depends(get_database)
):
    """
    Retrieve a single alert by its ID
    """
    try:
        if not ObjectId.is_valid(alert_id):
            raise HTTPException(status_code=400, detail="Invalid alert ID format")
        
        alert = await db.alerts.find_one({"_id": ObjectId(alert_id)})
        
        if not alert:
            raise HTTPException(status_code=404, detail="Alert not found")
        
        return alert_helper(alert)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving alert: {str(e)}")

# POST /alerts - Create new alert
@router.post("/", response_description="Create new alert", status_code=201)
async def create_alert(
    alert_data: dict,  # Simplified for demo
    db=Depends(get_database)
):
    """
    Create a new alert
    """
    try:
        # Validate required fields
        required_fields = ["alert_type", "severity", "title", "description", "farmer_id"]
        for field in required_fields:
            if field not in alert_data:
                raise HTTPException(status_code=400, detail=f"Missing required field: {field}")
        
        # Validate farmer_id
        if not ObjectId.is_valid(alert_data["farmer_id"]):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        farmer = await db.farmers.find_one({"_id": ObjectId(alert_data["farmer_id"])})
        if not farmer:
            raise HTTPException(status_code=404, detail="Farmer not found")
        
        # Create alert document
        alert_doc = {
            "alert_type": alert_data["alert_type"],
            "severity": alert_data["severity"],
            "title": alert_data["title"],
            "description": alert_data["description"],
            "farmer_id": ObjectId(alert_data["farmer_id"]),
            "crop_id": ObjectId(alert_data["crop_id"]) if alert_data.get("crop_id") else None,
            "pod_id": ObjectId(alert_data["pod_id"]) if alert_data.get("pod_id") else None,
            "valve_id": ObjectId(alert_data["valve_id"]) if alert_data.get("valve_id") else None,
            "source_device": alert_data.get("source_device"),
            "sensor_readings": alert_data.get("sensor_readings", {}),
            "threshold_values": alert_data.get("threshold_values", {}),
            "current_values": alert_data.get("current_values", {}),
            "location": alert_data.get("location"),
            "plot_id": alert_data.get("plot_id"),
            "status": AlertStatus.ACTIVE,
            "notification_sent": {
                "websocket": False,
                "email": False,
                "sms": False,
                "push": False
            },
            "delivery_attempts": {},
            "auto_resolve": alert_data.get("auto_resolve", False),
            "auto_resolve_condition": alert_data.get("auto_resolve_condition"),
            "auto_resolve_timeout": alert_data.get("auto_resolve_timeout"),
            "escalation_level": 0,
            "is_recurring": False,
            "occurrence_count": 1,
            "last_occurrence": datetime.utcnow(),
            "recommended_actions": alert_data.get("recommended_actions", []),
            "automated_actions_taken": [],
            "created_at": datetime.utcnow(),
            "updated_at": datetime.utcnow(),
            "expires_at": alert_data.get("expires_at")
        }
        
        # Insert alert
        result = await db.alerts.insert_one(alert_doc)
        
        # Get created alert
        created_alert = await db.alerts.find_one({"_id": result.inserted_id})
        
        # Broadcast alert via WebSocket
        # This would connect to the WebSocket manager from main.py
        broadcast_message = {
            "type": "new_alert",
            "alert_id": str(result.inserted_id),
            "alert_type": alert_data["alert_type"],
            "severity": alert_data["severity"],
            "title": alert_data["title"],
            "farmer_id": alert_data["farmer_id"],
            "timestamp": datetime.utcnow().isoformat()
        }
        
        # Send notifications (simplified)
        await send_alert_notifications(created_alert)
        
        return alert_helper(created_alert)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error creating alert: {str(e)}")

# PUT /alerts/{alert_id}/acknowledge - Acknowledge alert
@router.put("/{alert_id}/acknowledge", response_description="Acknowledge alert")
async def acknowledge_alert(
    alert_id: str = Path(..., description="Alert ID"),
    user_id: Optional[str] = None,
    notes: Optional[str] = None,
    db=Depends(get_database)
):
    """
    Acknowledge an alert
    """
    try:
        if not ObjectId.is_valid(alert_id):
            raise HTTPException(status_code=400, detail="Invalid alert ID format")
        
        # Check if alert exists
        alert = await db.alerts.find_one({"_id": ObjectId(alert_id)})
        if not alert:
            raise HTTPException(status_code=404, detail="Alert not found")
        
        # Check if already acknowledged or resolved
        if alert["status"] in [AlertStatus.ACKNOWLEDGED, AlertStatus.RESOLVED]:
            raise HTTPException(status_code=400, detail=f"Alert already {alert['status']}")
        
        # Update alert
        update_data = {
            "status": AlertStatus.ACKNOWLEDGED,
            "acknowledged_at": datetime.utcnow(),
            "updated_at": datetime.utcnow()
        }
        
        if user_id and ObjectId.is_valid(user_id):
            update_data["acknowledged_by"] = ObjectId(user_id)
        
        if notes:
            update_data["resolution_notes"] = notes
        
        result = await db.alerts.update_one(
            {"_id": ObjectId(alert_id)},
            {"$set": update_data}
        )
        
        # Get updated alert
        updated_alert = await db.alerts.find_one({"_id": ObjectId(alert_id)})
        
        # Broadcast acknowledgment
        broadcast_message = {
            "type": "alert_acknowledged",
            "alert_id": alert_id,
            "acknowledged_by": user_id,
            "timestamp": datetime.utcnow().isoformat()
        }
        
        return alert_helper(updated_alert)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error acknowledging alert: {str(e)}")

# PUT /alerts/{alert_id}/resolve - Resolve alert
@router.put("/{alert_id}/resolve", response_description="Resolve alert")
async def resolve_alert(
    alert_id: str = Path(..., description="Alert ID"),
    resolution_notes: Optional[str] = None,
    user_id: Optional[str] = None,
    db=Depends(get_database)
):
    """
    Resolve an alert
    """
    try:
        if not ObjectId.is_valid(alert_id):
            raise HTTPException(status_code=400, detail="Invalid alert ID format")
        
        # Check if alert exists
        alert = await db.alerts.find_one({"_id": ObjectId(alert_id)})
        if not alert:
            raise HTTPException(status_code=404, detail="Alert not found")
        
        # Update alert
        update_data = {
            "status": AlertStatus.RESOLVED,
            "resolved_at": datetime.utcnow(),
            "updated_at": datetime.utcnow()
        }
        
        if resolution_notes:
            update_data["resolution_notes"] = resolution_notes
        
        if user_id and ObjectId.is_valid(user_id):
            if not alert.get("acknowledged_by"):
                update_data["acknowledged_by"] = ObjectId(user_id)
                update_data["acknowledged_at"] = datetime.utcnow()
        
        result = await db.alerts.update_one(
            {"_id": ObjectId(alert_id)},
            {"$set": update_data}
        )
        
        # Get updated alert
        updated_alert = await db.alerts.find_one({"_id": ObjectId(alert_id)})
        
        # Broadcast resolution
        broadcast_message = {
            "type": "alert_resolved",
            "alert_id": alert_id,
            "resolved_by": user_id,
            "timestamp": datetime.utcnow().isoformat()
        }
        
        return alert_helper(updated_alert)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error resolving alert: {str(e)}")

# GET /alerts/statistics - Get alert statistics
@router.get("/statistics/overview", response_description="Get alert statistics")
async def get_alert_statistics(
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    days: int = Query(30, ge=1, le=365, description="Number of days for statistics"),
    db=Depends(get_database)
):
    """
    Get comprehensive alert statistics
    """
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
            match_stage["farmer_id"] = ObjectId(farmer_id)
        
        # Aggregation pipeline
        pipeline = [
            {"$match": match_stage},
            {
                "$group": {
                    "_id": None,
                    "total_alerts": {"$sum": 1},
                    "active_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$status", "active"]}, 1, 0]}
                    },
                    "acknowledged_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$status", "acknowledged"]}, 1, 0]}
                    },
                    "resolved_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$status", "resolved"]}, 1, 0]}
                    },
                    "critical_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$severity", "critical"]}, 1, 0]}
                    },
                    "high_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$severity", "high"]}, 1, 0]}
                    },
                    "medium_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$severity", "medium"]}, 1, 0]}
                    },
                    "low_alerts": {
                        "$sum": {"$cond": [{"$eq": ["$severity", "low"]}, 1, 0]}
                    },
                    "avg_resolution_time": {
                        "$avg": {
                            "$cond": [
                                {"$ne": ["$resolved_at", None]},
                                {
                                    "$divide": [
                                        {"$subtract": ["$resolved_at", "$created_at"]},
                                        3600000  # Convert to hours
                                    ]
                                },
                                None
                            ]
                        }
                    }
                }
            }
        ]
        
        result = await db.alerts.aggregate(pipeline).to_list(length=1)
        
        if not result:
            return {
                "total_alerts": 0,
                "active_alerts": 0,
                "acknowledged_alerts": 0,
                "resolved_alerts": 0,
                "critical_alerts": 0,
                "high_alerts": 0,
                "medium_alerts": 0,
                "low_alerts": 0,
                "avg_resolution_time_hours": 0.0,
                "days_range": days
            }
        
        stats = result[0]
        stats.pop("_id", None)
        
        # Rename avg_resolution_time to be more clear
        stats["avg_resolution_time_hours"] = round(stats.pop("avg_resolution_time", 0) or 0, 2)
        
        # Add days range
        stats["days_range"] = days
        
        return stats
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving alert statistics: {str(e)}")

# GET /alerts/types/{alert_type} - Get alerts by type
@router.get("/types/{alert_type}", response_description="Get alerts by type")
async def get_alerts_by_type(
    alert_type: str = Path(..., description="Alert type"),
    farmer_id: Optional[str] = Query(None, description="Filter by farmer ID"),
    days: int = Query(7, ge=1, le=90),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db=Depends(get_database)
):
    """
    Get alerts filtered by specific type
    """
    try:
        # Build filter query
        filter_query = {
            "alert_type": alert_type,
            "created_at": {
                "$gte": datetime.utcnow() - timedelta(days=days)
            }
        }
        
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            filter_query["farmer_id"] = ObjectId(farmer_id)
        
        # Get total count
        total_count = await db.alerts.count_documents(filter_query)
        
        # Get alerts
        alerts_cursor = db.alerts.find(filter_query).sort("created_at", -1).skip(skip).limit(limit)
        alerts = await alerts_cursor.to_list(length=limit)
        
        alerts_list = [alert_helper(alert) for alert in alerts]
        
        return {
            "alert_type": alert_type,
            "alerts": alerts_list,
            "total_count": total_count,
            "skip": skip,
            "limit": limit,
            "days_range": days,
            "has_more": (skip + limit) < total_count
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving alerts by type: {str(e)}")

# POST /alerts/bulk-action - Bulk actions on alerts
@router.post("/bulk-action", response_description="Perform bulk action on alerts")
async def bulk_action_alerts(
    action_data: dict,  # Contains action, alert_ids, user_id, etc.
    db=Depends(get_database)
):
    """
    Perform bulk actions on multiple alerts
    """
    try:
        action = action_data.get("action")  # acknowledge, resolve, dismiss
        alert_ids = action_data.get("alert_ids", [])
        user_id = action_data.get("user_id")
        notes = action_data.get("notes")
        
        if not action:
            raise HTTPException(status_code=400, detail="Action is required")
        
        if not alert_ids:
            raise HTTPException(status_code=400, detail="Alert IDs are required")
        
        # Validate alert IDs
        valid_alert_ids = []
        for alert_id in alert_ids:
            if ObjectId.is_valid(alert_id):
                valid_alert_ids.append(ObjectId(alert_id))
        
        if not valid_alert_ids:
            raise HTTPException(status_code=400, detail="No valid alert IDs provided")
        
        # Prepare update data
        update_data = {"updated_at": datetime.utcnow()}
        
        if action == "acknowledge":
            update_data["status"] = AlertStatus.ACKNOWLEDGED
            update_data["acknowledged_at"] = datetime.utcnow()
            if user_id and ObjectId.is_valid(user_id):
                update_data["acknowledged_by"] = ObjectId(user_id)
        
        elif action == "resolve":
            update_data["status"] = AlertStatus.RESOLVED
            update_data["resolved_at"] = datetime.utcnow()
            if user_id and ObjectId.is_valid(user_id):
                update_data["acknowledged_by"] = ObjectId(user_id)
                update_data["acknowledged_at"] = datetime.utcnow()
        
        elif action == "dismiss":
            update_data["status"] = AlertStatus.DISMISSED
        
        else:
            raise HTTPException(status_code=400, detail="Invalid action")
        
        if notes:
            update_data["resolution_notes"] = notes
        
        # Perform bulk update
        result = await db.alerts.update_many(
            {"_id": {"$in": valid_alert_ids}},
            {"$set": update_data}
        )
        
        # Broadcast bulk action
        broadcast_message = {
            "type": f"alerts_bulk_{action}",
            "alert_ids": [str(aid) for aid in valid_alert_ids],
            "action": action,
            "user_id": user_id,
            "timestamp": datetime.utcnow().isoformat()
        }
        
        return {
            "message": f"Bulk {action} completed successfully",
            "action": action,
            "affected_alerts": result.modified_count,
            "requested_alerts": len(valid_alert_ids)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error performing bulk action: {str(e)}")

# Helper function for sending notifications
async def send_alert_notifications(alert: dict):
    """
    Send alert notifications via various channels
    This is a simplified implementation
    """
    try:
        # In a real implementation, this would:
        # 1. Look up farmer's notification preferences
        # 2. Send email, SMS, push notifications
        # 3. Update notification_sent status
        # 4. Handle delivery failures and retries
        
        # For now, we'll just mark WebSocket notification as sent
        await db.alerts.update_one(
            {"_id": alert["_id"]},
            {
                "$set": {
                    "notification_sent.websocket": True,
                    "updated_at": datetime.utcnow()
                }
            }
        )
        
    except Exception as e:
        print(f"Error sending alert notifications: {e}")

# ============ NOTIFICATION CHANNELS ============

# GET /alerts/notifications/channels - Get notification channels
@router.get("/notifications/channels", response_description="Get notification channels")
async def get_notification_channels(
    farmer_id: str = Query(..., description="Farmer ID"),
    db=Depends(get_database)
):
    """
    Get notification channels for a farmer
    """
    try:
        if not ObjectId.is_valid(farmer_id):
            raise HTTPException(status_code=400, detail="Invalid farmer ID format")
        
        channels_cursor = db.notification_channels.find({"farmer_id": ObjectId(farmer_id)})
        channels = await channels_cursor.to_list(length=None)
        
        channels_list = [alert_helper(channel) for channel in channels]
        
        return {
            "farmer_id": farmer_id,
            "channels": channels_list,
            "total_channels": len(channels_list)
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving notification channels: {str(e)}")