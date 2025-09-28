"""
Main FastAPI application for Agrosmart IoT Agriculture Platform
"""
import asyncio
import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import json
from datetime import datetime
from typing import Dict, List

# Import configuration
from config.db import connect_to_mongo, close_mongo_connection
from config.app_config import AppConfig

# Import routes
from routes.crops import router as crops_router
from routes.farmers import router as farmers_router  
from routes.irrigation import router as irrigation_router
from routes.sensors import router as sensors_router
from routes.zones import router as zones_router
from routes.alerts import router as alerts_router
from routes.auth import router as auth_router
from routes.sensor_data import router as sensor_data_router

# WebSocket connection manager
class ConnectionManager:
    def __init__(self):
        self.active_connections: Dict[str, List[WebSocket]] = {}
        self.user_connections: Dict[str, WebSocket] = {}

    async def connect(self, websocket: WebSocket, client_id: str):
        await websocket.accept()
        if client_id not in self.active_connections:
            self.active_connections[client_id] = []
        self.active_connections[client_id].append(websocket)
        self.user_connections[client_id] = websocket
        print(f"✅ WebSocket client {client_id} connected")

    def disconnect(self, websocket: WebSocket, client_id: str):
        if client_id in self.active_connections:
            if websocket in self.active_connections[client_id]:
                self.active_connections[client_id].remove(websocket)
            if not self.active_connections[client_id]:
                del self.active_connections[client_id]
        if client_id in self.user_connections:
            del self.user_connections[client_id]
        print(f"❌ WebSocket client {client_id} disconnected")

    async def send_personal_message(self, message: str, client_id: str):
        if client_id in self.user_connections:
            try:
                await self.user_connections[client_id].send_text(message)
            except Exception as e:
                print(f"Error sending message to {client_id}: {e}")
                self.disconnect(self.user_connections[client_id], client_id)

    async def broadcast(self, message: str, exclude_client: str = None):
        disconnected_clients = []
        for client_id, connections in self.active_connections.items():
            if client_id == exclude_client:
                continue
            for connection in connections:
                try:
                    await connection.send_text(message)
                except Exception as e:
                    print(f"Error broadcasting to {client_id}: {e}")
                    disconnected_clients.append((connection, client_id))
        
        # Clean up disconnected clients
        for connection, client_id in disconnected_clients:
            self.disconnect(connection, client_id)

    async def send_to_farmers(self, farmer_ids: List[str], message: str):
        for farmer_id in farmer_ids:
            await self.send_personal_message(message, farmer_id)

# Global WebSocket manager
manager = ConnectionManager()

# Application lifespan management
@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    print("🚀 Starting Agrosmart IoT Agriculture Platform...")
    await connect_to_mongo()
    
    # Start background tasks
    asyncio.create_task(sensor_data_simulator())
    asyncio.create_task(alert_processor())
    
    yield
    
    # Shutdown
    print("🛑 Shutting down Agrosmart platform...")
    await close_mongo_connection()

# Create FastAPI application
app = FastAPI(
    title="Agrosmart IoT Agriculture Platform",
    description="Complete IoT solution for smart agriculture management",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=AppConfig.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(crops_router, prefix="/api/v1/crops", tags=["Crops"])
app.include_router(farmers_router, prefix="/api/v1/farmers", tags=["Farmers"])
app.include_router(irrigation_router, prefix="/api/v1/irrigation", tags=["Irrigation"])
app.include_router(alerts_router, prefix="/api/v1/alerts", tags=["Alerts"])
app.include_router(sensors_router, prefix="/api/v1/sensors", tags=["Sensors"])
app.include_router(auth_router, prefix="/api/v1/auth", tags=["Auth"])
app.include_router(zones_router, prefix="/api/v1/zones", tags=["Zones"])
app.include_router(sensor_data_router, prefix="/api/v1/sensor-data", tags=["Sensor Data"])

# ESP32 specific route (matches ESP32 expected endpoint)
app.include_router(sensor_data_router, prefix="/api/sensor", tags=["ESP32 Sensor Data"])

# Root endpoint
@app.get("/")
async def root():
    return {
        "message": "Welcome to Agrosmart IoT Agriculture Platform",
        "version": "1.0.0",
        "status": "operational",
        "timestamp": datetime.utcnow().isoformat(),
        "endpoints": {
            "docs": "/docs",
            "websocket": "/ws/{client_id}",
            "api": "/api/v1/"
        }
    }

# Health check endpoint
@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat(),
        "database": "connected",
        "services": {
            "crops": "active",
            "irrigation": "active", 
            "alerts": "active",
            "websocket": "active"
        }
    }

# WebSocket endpoint for real-time communication
@app.websocket("/ws/{client_id}")
async def websocket_endpoint(websocket: WebSocket, client_id: str):
    await manager.connect(websocket, client_id)
    
    # Send welcome message
    welcome_message = {
        "type": "connection",
        "status": "connected",
        "client_id": client_id,
        "timestamp": datetime.utcnow().isoformat(),
        "message": "Connected to Agrosmart IoT Platform"
    }
    await websocket.send_text(json.dumps(welcome_message))
    
    try:
        while True:
            # Receive message from client
            data = await websocket.receive_text()
            message_data = json.loads(data)
            
            # Handle different message types
            await handle_websocket_message(websocket, client_id, message_data)
            
    except WebSocketDisconnect:
        manager.disconnect(websocket, client_id)
    except Exception as e:
        print(f"WebSocket error for client {client_id}: {e}")
        manager.disconnect(websocket, client_id)

async def handle_websocket_message(websocket: WebSocket, client_id: str, message_data: dict):
    """Handle incoming WebSocket messages"""
    message_type = message_data.get("type")
    
    if message_type == "ping":
        # Respond to ping with pong
        pong_response = {
            "type": "pong",
            "timestamp": datetime.utcnow().isoformat(),
            "client_id": client_id
        }
        await websocket.send_text(json.dumps(pong_response))
        
    elif message_type == "irrigation_command":
        # Handle irrigation control commands
        await handle_irrigation_command(client_id, message_data)
        
    elif message_type == "subscribe":
        # Handle subscription to specific data feeds
        await handle_subscription(client_id, message_data)
        
    elif message_type == "sensor_data":
        # Handle incoming sensor data
        await handle_sensor_data(client_id, message_data)
        
    else:
        # Echo unknown messages back
        response = {
            "type": "echo",
            "original_message": message_data,
            "timestamp": datetime.utcnow().isoformat()
        }
        await websocket.send_text(json.dumps(response))

async def handle_irrigation_command(client_id: str, message_data: dict):
    """Handle irrigation control commands via WebSocket"""
    command = message_data.get("command")
    valve_ids = message_data.get("valve_ids", [])
    duration = message_data.get("duration", 10)
    
    # Simulate irrigation command processing
    response = {
        "type": "irrigation_response",
        "command": command,
        "valve_ids": valve_ids,
        "status": "executed",
        "timestamp": datetime.utcnow().isoformat(),
        "duration": duration
    }
    
    # Send response back to client
    await manager.send_personal_message(json.dumps(response), client_id)
    
    # Broadcast irrigation status to other connected clients
    broadcast_message = {
        "type": "irrigation_update",
        "valve_ids": valve_ids,
        "status": command,
        "initiated_by": client_id,
        "timestamp": datetime.utcnow().isoformat()
    }
    await manager.broadcast(json.dumps(broadcast_message), exclude_client=client_id)

async def handle_subscription(client_id: str, message_data: dict):
    """Handle data feed subscriptions"""
    topics = message_data.get("topics", [])
    
    response = {
        "type": "subscription_confirmed",
        "topics": topics,
        "client_id": client_id,
        "timestamp": datetime.utcnow().isoformat()
    }
    
    await manager.send_personal_message(json.dumps(response), client_id)

async def handle_sensor_data(client_id: str, message_data: dict):
    """Handle incoming sensor data from IoT devices"""
    sensor_data = message_data.get("data", {})
    pod_id = message_data.get("pod_id")
    
    # Process and store sensor data (in real implementation)
    # For now, just broadcast to subscribed clients
    broadcast_message = {
        "type": "sensor_update",
        "pod_id": pod_id,
        "data": sensor_data,
        "timestamp": datetime.utcnow().isoformat()
    }
    
    await manager.broadcast(json.dumps(broadcast_message))

# Background tasks
async def sensor_data_simulator():
    """Simulate incoming sensor data for demo purposes"""
    while True:
        try:
            # Simulate sensor data every 30 seconds
            await asyncio.sleep(30)
            
            sensor_data = {
                "type": "sensor_update",
                "pod_id": "IOT_POD_001",
                "data": {
                    "soil_moisture": 45.2,
                    "temperature": 28.5,
                    "humidity": 65.8,
                    "ph_level": 6.8,
                    "light_intensity": 850
                },
                "timestamp": datetime.utcnow().isoformat()
            }
            
            await manager.broadcast(json.dumps(sensor_data))
            
        except Exception as e:
            print(f"Error in sensor data simulator: {e}")

async def alert_processor():
    """Process and send alerts"""
    while True:
        try:
            # Check for alert conditions every 60 seconds
            await asyncio.sleep(60)
            
            # Simulate alert processing
            # In real implementation, this would check sensor data against thresholds
            
        except Exception as e:
            print(f"Error in alert processor: {e}")

# Global exception handler
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    return JSONResponse(
        status_code=500,
        content={
            "message": "Internal server error",
            "error": str(exc),
            "timestamp": datetime.utcnow().isoformat()
        }
    )

if __name__ == "__main__":
    import uvicorn
    
    print("🌱 Starting Agrosmart IoT Agriculture Platform...")
    print(f"📍 Server will run on: http://{AppConfig.HOST}:{AppConfig.PORT}")
    print(f"📚 API Documentation: http://{AppConfig.HOST}:{AppConfig.PORT}/docs")
    print(f"🔗 WebSocket endpoint: ws://{AppConfig.HOST}:{AppConfig.PORT}/ws/{{client_id}}")
    
    uvicorn.run(
        "main:app",
        host=AppConfig.HOST,
        port=AppConfig.PORT,
        reload=AppConfig.DEBUG,
        log_level="info"
    )