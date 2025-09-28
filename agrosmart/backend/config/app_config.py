import os
from typing import Dict, Any

class AppConfig:
    """Application configuration"""
    
    # Server settings
    HOST = os.getenv("HOST", "0.0.0.0")
    PORT = int(os.getenv("PORT", 8000))
    DEBUG = os.getenv("DEBUG", "true").lower() == "true"
    
    # CORS settings
    ALLOWED_ORIGINS = [
        "http://localhost:3000",
        "http://127.0.0.1:3000",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "*"  # Allow all origins for development
    ]
    
    # Database settings
    MONGODB_URL = os.getenv("MONGODB_URL", "mongodb://localhost:27017")
    DATABASE_NAME = os.getenv("DATABASE_NAME", "agrosmart")
    
    # IoT Sensor thresholds
    SENSOR_THRESHOLDS = {
        "temperature": {"min": 15.0, "max": 35.0, "unit": "°C"},
        "humidity": {"min": 40.0, "max": 80.0, "unit": "%"},
        "soil_moisture": {"min": 30.0, "max": 70.0, "unit": "%"},
        "ph": {"min": 6.0, "max": 7.5, "unit": "pH"},
        "light_intensity": {"min": 200.0, "max": 800.0, "unit": "lux"},
        "battery_level": {"min": 20.0, "max": 100.0, "unit": "%"},
        "water_level": {"min": 10.0, "max": 100.0, "unit": "%"},
        "pressure": {"min": 1.0, "max": 5.0, "unit": "bar"}
    }
    
    # Alert settings
    ALERT_ESCALATION_LEVELS = {
        "low": {"timeout": 3600, "contacts": 1},  # 1 hour
        "medium": {"timeout": 1800, "contacts": 2},  # 30 minutes
        "high": {"timeout": 900, "contacts": 3},  # 15 minutes
        "critical": {"timeout": 300, "contacts": 5}  # 5 minutes
    }
    
    # WebSocket settings
    WEBSOCKET_PING_INTERVAL = 30
    WEBSOCKET_PING_TIMEOUT = 10
    
    # Irrigation settings
    MAX_FLOW_RATE = 100  # L/min
    MIN_PRESSURE = 0.5  # bar
    MAX_PRESSURE = 6.0  # bar

    # Auth settings
    JWT_SECRET = os.getenv("JWT_SECRET", "super-secret-change-me")
    JWT_ALGORITHM = os.getenv("JWT_ALGORITHM", "HS256")
    ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "43200"))  # 30 days
    
    @classmethod
    def get_sensor_threshold(cls, sensor_type: str) -> Dict[str, Any]:
        """Get threshold values for a sensor type"""
        return cls.SENSOR_THRESHOLDS.get(sensor_type, {})
    
    @classmethod
    def get_alert_config(cls, severity: str) -> Dict[str, Any]:
        """Get alert configuration for severity level"""
        return cls.ALERT_ESCALATION_LEVELS.get(severity, cls.ALERT_ESCALATION_LEVELS["low"])