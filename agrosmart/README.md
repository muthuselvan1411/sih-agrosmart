# Agrosmart - IoT Agriculture Management System

A comprehensive full-stack IoT agriculture application built with FastAPI (backend) and Flutter (frontend), designed to help farmers monitor and manage their crops, irrigation systems, and agricultural devices in real-time.

## 🌟 Features

### Backend (FastAPI + MongoDB)

- **Real-time WebSocket Communication**: Live sensor data, irrigation control, and alert notifications
- **RESTful API**: Complete CRUD operations for crops, farmers, irrigation pods, and alerts
- **MongoDB Integration**: Async database operations with Motor
- **IoT Device Simulation**: Background tasks for sensor data generation
- **Comprehensive Data Models**: Pydantic models with validation for all entities

### Frontend (Flutter)

- **Real-time Dashboard**: Live sensor data, weather information, and system overview
- **Crop Management**: Add, view, edit, and track crop progress with growth stages
- **Farmer Management**: User profiles, subscription management, and activity tracking
- **Irrigation Control**: Real-time valve control, pod monitoring, and efficiency tracking
- **Alert System**: Real-time notifications with severity levels and resolution tracking
- **Analytics**: Pod efficiency analysis, performance trends, and recommendations
- **Responsive UI**: Material Design with intuitive navigation

## 🏗️ Architecture

```
agrosmart/
├── backend/                 # FastAPI backend
│   ├── config/             # Database and app configuration
│   ├── models/             # Pydantic models for data validation
│   ├── routes/             # API route handlers
│   └── main.py             # FastAPI application entry point
└── frontend/               # Flutter frontend
    ├── lib/
    │   ├── models/         # Dart data models
    │   ├── screens/        # UI screens
    │   └── services/       # API and WebSocket services
    └── pubspec.yaml        # Flutter dependencies
```

## 🚀 Getting Started

### Prerequisites

- **Backend**: Python 3.8+, MongoDB
- **Frontend**: Flutter SDK 3.0+, Dart 2.17+

### Backend Setup

1. **Navigate to backend directory**:

   ```bash
   cd agrosmart/backend
   ```

2. **Install dependencies**:

   ```bash
   pip install fastapi motor pymongo uvicorn websockets pydantic
   ```

3. **Configure MongoDB**:

   - Ensure MongoDB is running (default: `mongodb://localhost:27017`)
   - Update connection string in `config/db.py` if needed

4. **Run the backend server**:
   ```bash
   uvicorn main:app --reload --host 0.0.0.0 --port 8000
   ```

### Frontend Setup

1. **Navigate to frontend directory**:

   ```bash
   cd agrosmart/frontend
   ```

2. **Install Flutter dependencies**:

   ```bash
   flutter pub get
   ```

3. **Update API configuration**:

   - Edit `lib/services/api_service.dart` to point to your backend URL
   - Default: `http://localhost:8000`

4. **Run the Flutter app**:
   ```bash
   flutter run
   ```

## 📱 Application Screens

### 1. Dashboard

- **Real-time sensor data** (temperature, humidity, soil moisture)
- **Weather conditions** and forecasts
- **Quick statistics** overview
- **Active alerts** summary
- **Irrigation system** status
- **Crop overview** with health indicators

### 2. Crop Management

- **Crop listing** with search and filtering
- **Add new crops** with variety and planting details
- **Growth tracking** with progress indicators
- **Health monitoring** and stage management
- **Harvest scheduling** and yield tracking

### 3. Farmer Management

- **User profiles** with contact information
- **Subscription management** (basic/premium)
- **Activity tracking** and login history
- **Farm information** and location details
- **Statistics dashboard** for each farmer

### 4. Irrigation Control

- **Pod management** with real-time status
- **Valve control** (open/close operations)
- **Flow rate monitoring** and efficiency tracking
- **Scheduling system** for automated irrigation
- **Maintenance alerts** and battery monitoring

### 5. Alert System

- **Real-time notifications** for critical events
- **Severity-based filtering** (critical, high, medium, low)
- **Alert acknowledgment** and resolution tracking
- **Automated actions** and recommendations
- **Historical alert analysis**

### 6. Analytics & Efficiency

- **Pod performance ranking** and efficiency metrics
- **Water usage tracking** and optimization
- **Energy consumption** monitoring
- **Cost analysis** and ROI calculations
- **Performance trends** and predictive insights

## 🔧 API Endpoints

### Crops

- `GET /api/crops` - List all crops with filtering
- `POST /api/crops` - Create new crop
- `GET /api/crops/{crop_id}` - Get crop details
- `PUT /api/crops/{crop_id}` - Update crop
- `DELETE /api/crops/{crop_id}` - Delete crop

### Farmers

- `GET /api/farmers` - List all farmers
- `POST /api/farmers` - Create new farmer
- `GET /api/farmers/{farmer_id}` - Get farmer details
- `PUT /api/farmers/{farmer_id}` - Update farmer
- `DELETE /api/farmers/{farmer_id}` - Delete farmer

### Irrigation

- `GET /api/irrigation/pods` - List irrigation pods
- `POST /api/irrigation/pods` - Create new pod
- `GET /api/irrigation/pods/{pod_id}` - Get pod details
- `POST /api/irrigation/pods/{pod_id}/valves/{valve_id}/control` - Control valve

### Alerts

- `GET /api/alerts` - List alerts with filtering
- `POST /api/alerts/{alert_id}/acknowledge` - Acknowledge alert
- `POST /api/alerts/{alert_id}/resolve` - Resolve alert

### WebSocket

- `WS /ws` - Real-time communication for sensor data, alerts, and control

## 🔄 Real-time Features

### WebSocket Message Types

- **Sensor Data**: `{"type": "sensor_data", "data": {...}}`
- **Weather Updates**: `{"type": "weather_data", "data": {...}}`
- **Irrigation Control**: `{"type": "irrigation_data", "pod_id": "...", "data": {...}}`
- **Alert Notifications**: `{"type": "alert", "alert": {...}}`
- **Valve Control**: `{"type": "valve_control", "pod_id": "...", "valve_id": "...", "action": "open/close"}`

## 🎨 Design Features

- **Material Design 3** with consistent theming
- **Responsive layouts** for different screen sizes
- **Dark/Light mode** support (configurable)
- **Custom color schemes** with agriculture-themed colors
- **Intuitive navigation** with bottom navigation bar
- **Real-time updates** with smooth animations

## 🚀 Production Deployment

### Backend Deployment

```bash
# Using Docker
docker build -t agrosmart-backend .
docker run -p 8000:8000 agrosmart-backend

# Using direct deployment
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

### Frontend Deployment

```bash
# Build for web
flutter build web

# Build for mobile
flutter build apk --release  # Android
flutter build ios --release   # iOS
```

## 🔐 Security Features

- **Input validation** with Pydantic models
- **CORS configuration** for secure cross-origin requests
- **WebSocket authentication** (configurable)
- **Data sanitization** and error handling
- **Rate limiting** support (configurable)

## 📊 Database Schema

### Collections

- **crops**: Crop information, growth stages, health status
- **farmers**: User profiles, subscription details, farm information
- **irrigation_pods**: Device information, sensor readings, control settings
- **irrigation_valves**: Valve details, flow rates, schedules
- **alerts**: Notification system, severity levels, resolution tracking

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with [FastAPI](https://fastapi.tiangolo.com/) for high-performance backend
- UI crafted with [Flutter](https://flutter.dev/) for cross-platform compatibility
- Database powered by [MongoDB](https://www.mongodb.com/) for flexible data storage
- Real-time communication via WebSockets for instant updates

---

**Agrosmart** - Empowering Agriculture with Smart IoT Solutions 🌱
