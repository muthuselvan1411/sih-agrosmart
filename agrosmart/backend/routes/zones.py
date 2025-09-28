from datetime import datetime
from typing import List, Optional

from bson import ObjectId
from fastapi import APIRouter, Depends, HTTPException, Query

from config.db import get_database
from models.zone import ZoneCreate, ZoneUpdate, ZoneOut
from routes.auth import get_current_farmer


router = APIRouter()


def _serialize(doc: dict) -> dict:
    d = {**doc}
    d["_id"] = str(d["_id"]) if isinstance(d.get("_id"), ObjectId) else d.get("_id")
    if isinstance(d.get("farmer_id"), ObjectId):
        d["farmer_id"] = str(d["farmer_id"])  
    return d


@router.get("", response_model=List[ZoneOut])
@router.get("/", response_model=List[ZoneOut])
async def list_zones(db=Depends(get_database), current_farmer=Depends(get_current_farmer)):
    farmer_id = current_farmer["_id"]
    cursor = db.zones.find({"farmer_id": farmer_id, "is_active": True}).sort("created_at", -1)
    items = []
    async for doc in cursor:
        items.append(_serialize(doc))
    return items


@router.post("", response_model=ZoneOut, status_code=201)
@router.post("/", response_model=ZoneOut, status_code=201)
async def create_zone(payload: ZoneCreate, db=Depends(get_database), current_farmer=Depends(get_current_farmer)):
    now = datetime.utcnow()
    doc = {
        "farmer_id": current_farmer["_id"],
        "name": payload.name,
        "code": payload.code,
        "location": payload.location,
        "notes": payload.notes,
        "is_active": True,
        "created_at": now,
        "updated_at": now,
    }
    try:
        result = await db.zones.insert_one(doc)
        created = await db.zones.find_one({"_id": result.inserted_id})
        return _serialize(created)
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))


@router.put("/{zone_id}", response_model=ZoneOut)
async def update_zone(zone_id: str, payload: ZoneUpdate, db=Depends(get_database), current_farmer=Depends(get_current_farmer)):
    if not ObjectId.is_valid(zone_id):
        raise HTTPException(status_code=400, detail="Invalid zone id")
    existing = await db.zones.find_one({"_id": ObjectId(zone_id), "farmer_id": current_farmer["_id"]})
    if not existing:
        raise HTTPException(status_code=404, detail="Zone not found")

    update = {k: v for k, v in payload.model_dump(exclude_unset=True).items()}
    update["updated_at"] = datetime.utcnow()

    await db.zones.update_one({"_id": ObjectId(zone_id)}, {"$set": update})
    updated = await db.zones.find_one({"_id": ObjectId(zone_id)})
    return _serialize(updated)


@router.delete("/{zone_id}")
async def delete_zone(zone_id: str, db=Depends(get_database), current_farmer=Depends(get_current_farmer)):
    if not ObjectId.is_valid(zone_id):
        raise HTTPException(status_code=400, detail="Invalid zone id")
    existing = await db.zones.find_one({"_id": ObjectId(zone_id), "farmer_id": current_farmer["_id"]})
    if not existing:
        raise HTTPException(status_code=404, detail="Zone not found")

    await db.zones.update_one({"_id": ObjectId(zone_id)}, {"$set": {"is_active": False, "updated_at": datetime.utcnow()}})
    return {"status": "deleted"}
