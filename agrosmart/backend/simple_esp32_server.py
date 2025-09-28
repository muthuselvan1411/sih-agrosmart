#!/usr/bin/env python3
"""
Simple ESP32 Data Receiver Server
Lightweight server to receive ESP32 sensor data for demo purposes
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
from datetime import datetime
import json

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes

# In-memory storage for demo
sensor_data_storage = []
latest_data = {}

@app.route('/')
def home():
    return jsonify({
        "status": "online",
        "message": "ESP32 Data Receiver Server",
        "timestamp": datetime.now().isoformat(),
        "total_records": len(sensor_data_storage)
    })

@app.route('/health')
def health():
    return jsonify({
        "status": "healthy",
        "uptime": "running",
        "timestamp": datetime.now().isoformat()
    })

@app.route('/api/v1/sensor-data/data', methods=['POST'])
def receive_esp32_data():
    """Receive sensor data from ESP32 devices - matches exact ESP32 endpoint"""
    try:
        data = request.get_json()
        
        if not data:
            return jsonify({
                "status": "error",
                "message": "No JSON data received"
            }), 400
        
        # Add timestamp
        data['timestamp'] = datetime.now().isoformat()
        data['server_received_at'] = datetime.now().isoformat()
        
        # Store the data
        sensor_data_storage.append(data)
        latest_data[data.get('zone_id', 1)] = data
        
        # Keep only last 100 records
        if len(sensor_data_storage) > 100:
            sensor_data_storage.pop(0)
        
        # Convert analog values to percentages for response
        soil_percent = max(0, min(100, 100 - ((data.get('soil_moisture', 0) / 4095) * 100)))
        water_percent = max(0, min(100, (data.get('water_level', 0) / 4095) * 100)))
        rain_detected = data.get('rain', 4095) < 2000
        
        print(f"📡 ESP32 Data Received from Zone {data.get('zone_id')}:")
        print(f"   🌡️ Temperature: {data.get('temperature')}°C")
        print(f"   💧 Humidity: {data.get('humidity')}%")
        print(f"   🌱 Soil: {data.get('soil_moisture')} ({soil_percent:.1f}%)")
        print(f"   🌧️ Rain: {data.get('rain')} ({'detected' if rain_detected else 'no rain'})")
        print(f"   🚰 Water Level: {data.get('water_level')} ({water_percent:.1f}%)")
        
        response = {
            "status": "success",
            "message": "ESP32 sensor data received successfully",
            "zone_id": data.get("zone_id"),
            "timestamp": datetime.now().isoformat(),
            "processed_values": {
                "soil_moisture_percent": round(soil_percent, 1),
                "water_level_percent": round(water_percent, 1),
                "rain_detected": rain_detected
            },
            "raw_values": {
                "temperature": data.get('temperature'),
                "humidity": data.get('humidity'),
                "soil_raw": data.get('soil_moisture'),
                "rain_raw": data.get('rain'),
                "water_raw": data.get('water_level')
            }
        }
        
        return jsonify(response), 200
        
    except Exception as e:
        print(f"❌ Error processing ESP32 data: {str(e)}")
        return jsonify({
            "status": "error",
            "message": f"Failed to process sensor data: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/api/v1/sensor-data/latest')
def get_latest_data():
    """Get latest sensor data for all zones"""
    return jsonify({
        "status": "success",
        "data": latest_data,
        "timestamp": datetime.now().isoformat()
    })

@app.route('/api/v1/sensor-data/dashboard')
def get_dashboard_data():
    """Get dashboard data for Flutter app"""
    zones = []
    for zone_id, data in latest_data.items():
        soil_percent = max(0, min(100, 100 - ((data.get('soil_moisture', 0) / 4095) * 100)))
        water_percent = max(0, min(100, (data.get('water_level', 0) / 4095) * 100)))
        
        zones.append({
            "zone_id": zone_id,
            "name": f"Zone {zone_id}",
            "crop_type": "Mixed Crops",
            "area": 1.0,
            "location": "Field",
            "is_active": True,
            "current_temperature": data.get('temperature', 0),
            "current_humidity": data.get('humidity', 0),
            "current_soil_moisture": soil_percent,
            "current_water_level": water_percent,
            "status": "online",
            "last_updated": data.get('timestamp', datetime.now().isoformat())
        })
    
    return jsonify({
        "zones": zones,
        "total_zones": len(zones),
        "timestamp": datetime.now().isoformat()
    })

@app.route('/api/v1/sensor-data/history')
def get_sensor_history():
    """Get sensor data history"""
    return jsonify({
        "status": "success",
        "data": sensor_data_storage[-20:],  # Last 20 records
        "total_records": len(sensor_data_storage),
        "timestamp": datetime.now().isoformat()
    })

if __name__ == '__main__':
    print("🌱 Starting ESP32 Data Receiver Server...")
    print("📡 Listening for ESP32 POST requests on:")
    print("   http://192.168.221.141:8000/api/v1/sensor-data/data")
    print("📊 Dashboard endpoint:")
    print("   http://192.168.221.141:8000/api/v1/sensor-data/dashboard")
    print("🔍 Latest data endpoint:")
    print("   http://192.168.221.141:8000/api/v1/sensor-data/latest")
    
    app.run(
        host='0.0.0.0',
        port=8000,
        debug=True
    )