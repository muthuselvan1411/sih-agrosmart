"""
Application configuration settings
"""
import os
from typing import List

class AppConfig:
    # API Configuration
    API_HOST: str = os.getenv("API_HOST", "0.0.0.0")
    API_PORT: int = int(os.getenv("API_PORT", "8000"))
    DEBUG: bool = os.getenv("DEBUG", "True").lower() == "true"
    
    # Database Configuration
    MONGODB_URL: str = os.getenv("MONGODB_URL", "mongodb://localhost:27017")
    DATABASE_NAME: str = os.getenv("DATABASE_NAME", "agrosmart")
    
    # CORS Configuration
    ALLOWED_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:8080", 
        "http://127.0.0.1:3000",
        "http://127.0.0.1:8080",
        "*"  # For development - remove in production
    ]
    
    # WebSocket Configuration
    WEBSOCKET_PING_INTERVAL: int = 30
    WEBSOCKET_PING_TIMEOUT: int = 10
    
    # IoT Device Configuration
    SENSOR_UPDATE_INTERVAL: int = 5  # seconds
    IRRIGATION_TIMEOUT: int = 300    # 5 minutes max irrigation time
    
    # Alert Configuration
    ALERT_CHANNELS: List[str] = ["websocket", "database"]
    EMAIL_ALERTS: bool = os.getenv("EMAIL_ALERTS", "False").lower() == "true"
    SMS_ALERTS: bool = os.getenv("SMS_ALERTS", "False").lower() == "true"
    
    # Thresholds
    SOIL_MOISTURE_LOW_THRESHOLD: float = 30.0  # percentage
    TEMPERATURE_HIGH_THRESHOLD: float = 35.0   # celsius
    HUMIDITY_LOW_THRESHOLD: float = 40.0       # percentage

# Global app configuration instance
app_config = AppConfig()