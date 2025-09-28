"""
Sensor ingestion and query API (Raspberry Pi -> Backend -> App)
"""
from fastapi import APIRouter, HTTPException, Depends, Query, Path
from typing import Optional, List, Dict, Any
from datetime import datetime, timedelta
from bson import ObjectId

from config.db import get_database
from models.sensor import SensorIngestRequest

router = APIRouter()


def serialize_doc(doc: dict) -> dict:
    if not doc:
        return {}
    doc["_id"] = str(doc["_id"]) if "_id" in doc else None
    if "farmer_id" in doc and isinstance(doc["farmer_id"], ObjectId):
        doc["farmer_id"] = str(doc["farmer_id"])
    if "pod_id" in doc and isinstance(doc["pod_id"], ObjectId):
        doc["pod_id"] = str(doc["pod_id"])
    return doc


def normalize_fields(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Map common field names from various device payloads to a consistent schema."""
    # Accept multiple aliases to be flexible with firmware differences
    aliases = {
        "moisture": ["soil_moisture", "moisture", "soil", "sm"],
        "temperature": ["temperature", "temp", "t"],
        "humidity": ["humidity", "hum", "h"],
        "water_level": ["water_level", "water", "level"],
        "rain": ["rain", "rain_detected", "is_raining"],
        "ph_level": ["ph", "ph_level"],
        "light_intensity": ["light", "light_intensity", "lux"],
    }

    norm: Dict[str, Any] = {}
    for key, keys in aliases.items():
        for k in keys:
            if k in payload:
                norm[key] = payload[k]
                break
    return norm


# POST /sensors/ingest - Raspberry Pi posts latest readings
@router.post("/ingest", response_description="Ingest sensor readings", status_code=201)
async def ingest_sensor_data(req: SensorIngestRequest, db=Depends(get_database)):
    try:
        # Optional: validate pre-shared token here
        # if req.token != os.getenv("SENSOR_INGEST_TOKEN"): raise HTTPException(401,...)

        doc: Dict[str, Any] = {
            "pod_id": req.pod_id,  # may be a human-friendly id; not ObjectId
            "zone": req.zone,
            "farmer_id": ObjectId(req.farmer_id) if req.farmer_id and ObjectId.is_valid(req.farmer_id) else None,
            "data": req.data,
            "timestamp": req.timestamp or datetime.utcnow(),
        }

        # Normalize common top-level fields for quick querying
        doc.update(normalize_fields(req.data))

        result = await db.sensor_readings.insert_one(doc)
        created = await db.sensor_readings.find_one({"_id": result.inserted_id})
        return serialize_doc(created)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error ingesting sensor data: {str(e)}")


# GET /sensors/zones - Latest reading per zone (or all)
@router.get("/zones", response_description="Latest sensor reading per zone")
async def get_latest_by_zone(
    farmer_id: Optional[str] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    db=Depends(get_database)
):
    try:
        # Pipeline: sort by timestamp desc, pick first per zone
        match: Dict[str, Any] = {}
        if farmer_id:
            if not ObjectId.is_valid(farmer_id):
                raise HTTPException(status_code=400, detail="Invalid farmer ID format")
            match["farmer_id"] = ObjectId(farmer_id)

        pipeline = [
            {"$match": match} if match else {"$match": {}},
            {"$sort": {"timestamp": -1}},
            {"$group": {
                "_id": "$zone",
                "doc": {"$first": "$$ROOT"}
            }},
            {"$replaceRoot": {"newRoot": "$doc"}},
            {"$limit": limit}
        ]

        results = await db.sensor_readings.aggregate(pipeline).to_list(length=limit)
        return [serialize_doc(r) for r in results]
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving zone readings: {str(e)}")


# GET /sensors/zones/{zone} - Latest single zone reading
@router.get("/zones/{zone}", response_description="Latest sensor reading for a zone")
async def get_zone_latest(
    zone: str = Path(...),
    db=Depends(get_database)
):
    try:
        doc = await db.sensor_readings.find_one({"zone": zone}, sort=[("timestamp", -1)])
        if not doc:
            raise HTTPException(status_code=404, detail="No readings for this zone")
        return serialize_doc(doc)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving zone latest: {str(e)}")


# GET /sensors/zones/{zone}/history - Time range
@router.get("/zones/{zone}/history", response_description="Historical readings for a zone")
async def get_zone_history(
    zone: str = Path(...),
    hours: int = Query(24, ge=1, le=24*30),
    db=Depends(get_database)
):
    try:
        since = datetime.utcnow() - timedelta(hours=hours)
        cursor = db.sensor_readings.find({
            "zone": zone,
            "timestamp": {"$gte": since}
        }).sort("timestamp", -1)
        docs = await cursor.to_list(length=1000)
        return [serialize_doc(d) for d in docs]
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error retrieving zone history: {str(e)}")
