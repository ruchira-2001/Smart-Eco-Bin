# Smart Eco-Bin Technician Monitoring App

A real-time mobile monitoring application for technicians managing Smart Eco-Bins in institutional environments (Faculty of AApplied Sciences, Rajarata University).

## 🎯 Project Overview

This is a **Phase 1 demonstration app** that uses simulated telemetry data to showcase the complete monitoring system before hardware integration.

### Key Features

✅ **Technician Authentication** - Register & login with email/password  
✅ **Real-Time Monitoring** - Live dashboard with 3 container types (GREEN/YELLOW/RED)  
✅ **Automated Alerts** - System generates alerts for full bins, sensor failures, etc.  
✅ **Public Complaints** - QR code-based public feedback system  
✅ **Push Notifications** - FCM notifications for high-severity alerts  
✅ **Simulated Telemetry** - Backend automatically updates data every 30 seconds  

## 🧪 Testing the Application

### What to Test

1. **Dashboard Tab**
   - View real-time container status
   - Watch values update every 30 seconds (telemetry simulator)
   - Check fill levels and weights
   - Tap a container to view details

2. **Alerts Tab**
   - View generated alerts
   - Tap an alert to see details
   - Acknowledge alerts
   - Resolve alerts with notes

3. **Complaints Tab**
   - View public complaints
   - Mark complaints as "In Progress"
   - Resolve complaints with notes

4. **Profile Tab**
   - View technician information
   - Logout



Project Structure


smart-eco-bin/
├── mobile/                    # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/           # Data models
│   │   ├── screens/          # UI screens
│   │   ├── services/         # API services
│   │   ├── widgets/          # Reusable widgets
│   │   └── utils/            # Utilities
│   └── pubspec.yaml
├── backend/                   # PHP REST API
│   ├── api/
│   │   ├── register.php
│   │   ├── login.php
│   │   ├── bin_status.php
│   │   ├── alerts.php
│   │   ├── complaints.php
│   │   ├── waste_items.php
│   │   ├── telemetry_submit.php
│   │   └── public/
│   │       └── complaint_submit.php
│   ├── config/
│   │   └── database.php
│   └── utils/
│       └── helpers.php
├── simulator/                 # Telemetry simulator (Phase 1)
│   └── simulate_telemetry.php
├── database/
│   ├── schema.sql            # Complete database schema
│   └── seed_data.sql         # Initial data
├── README.md                  # Comprehensive setup guide
└── ARCHITECTURE.md            # System architecture overview


Database Schema

schema.sql
Tables to create:

technicians

id (PRIMARY KEY, AUTO_INCREMENT)
technician_id (UNIQUE, e.g., "TECH001")
full_name (VARCHAR)
email (UNIQUE)
password_hash (bcrypt)
specification_area (e.g., "FAS")
assigned_bin_id (FOREIGN KEY, UNIQUE constraint)
created_at, updated_at


waste_bins

bin_id (PRIMARY KEY, e.g., "BIN001")
location_name (e.g., "CS Lab (FAS)")
latitude, longitude (for future mapping)
capacity (DECIMAL, total bin capacity in kg)
installation_date (DATE)
status (ENUM: 'ACTIVE', 'INACTIVE', 'MAINTENANCE')
is_online (BOOLEAN)
last_ping (TIMESTAMP)
created_at



containers

id (PRIMARY KEY, AUTO_INCREMENT)
bin_id (FOREIGN KEY)
container_type (ENUM: 'GREEN', 'YELLOW', 'RED')
risk_level (e.g., "Low Risk", "Medium Risk", "High Risk")
fill_level_pct (DECIMAL 0-100)
weight_kg (DECIMAL)
max_capacity_kg (DECIMAL)
particle_count (INT, default 0, air quality sensor reading)
status (ENUM: 'NORMAL', 'NEARLY_FULL', 'FULL')
last_updated (TIMESTAMP)


alerts

id (PRIMARY KEY, AUTO_INCREMENT)
bin_id (FOREIGN KEY)
container_id (FOREIGN KEY, nullable)
alert_type (ENUM: 'BIN_FULL', 'HAZARD_DETECTED', 'SENSOR_FAILURE', 'SORTING_JAM')
severity (ENUM: 'LOW', 'MEDIUM', 'HIGH')
message (TEXT)
status (ENUM: 'NEW', 'ACKNOWLEDGED', 'RESOLVED')
acknowledged_by (FOREIGN KEY to technicians, nullable)
acknowledged_at (TIMESTAMP, nullable)
resolved_by (FOREIGN KEY to technicians, nullable)
resolved_at (TIMESTAMP, nullable)
resolution_note (TEXT, nullable)
created_at



waste_items

id (PRIMARY KEY, AUTO_INCREMENT)
container_id (FOREIGN KEY)
item_name (VARCHAR, e.g., "Battery", "Plastic Bottle")
category (VARCHAR, e.g., "E-Waste", "Plastic", "Metal", "Organic")
hazards_probability (ENUM: 'LOW', 'MEDIUM', 'HIGH', toxicity/risk classification)
classification_confidence (DECIMAL, 0-1, AI confidence score)
detected_at (TIMESTAMP)



complaints

id (PRIMARY KEY, AUTO_INCREMENT)
bin_id (FOREIGN KEY)
category (ENUM: 'BIN_DAMAGED', 'BIN_FULL', 'ODOR', 'OTHER')
description (TEXT)
status (ENUM: 'NEW', 'IN_PROGRESS', 'RESOLVED')
assigned_to (FOREIGN KEY to technicians, nullable)
resolved_note (TEXT, nullable)
submitted_at (TIMESTAMP)
resolved_at (TIMESTAMP, nullable)


Key Constraints:

Each bin has exactly 3 containers (GREEN, YELLOW, RED)
One technician can only be assigned to one bin (UNIQUE constraint on assigned_bin_id)
Passwords are stored using bcrypt hashing





Backend API Implementation
Authentication & Registration
[NEW] 
register.php
Functionality:

Receives technician registration data
Validates all required fields
Checks if email/technician_id already exists
Enforces bin assignment uniqueness (critical requirement)
Hashes password using password_hash() with bcrypt
Inserts into technicians table
Returns success/error response
Request:

POST /api/register.php
{
  "technicianId": "TECH001",
  "userName": "John Doe",
  "email": "john@rjt.com",
  "password": "pass123",
  "specificationArea": "FAS",
  "binId": "BIN001"
}
Response (Success):

{
  "success": true,
  "message": "Registration successful",
  "technician": {
    "id": 1,
    "technicianId": "TECH001",
    "email": "john@rjt.com"
  }
}
Response (Bin Already Assigned):

{
  "success": false,
  "message": "This bin is already assigned. Please choose another."
}
[NEW] 
login.php
Functionality:

Accepts email/technician_id + password
Verifies password using password_verify()
Returns technician profile + assigned bin details
Creates session token (simple implementation)
Request:

POST /api/login.php
{
  "identifier": "ruchira@rjt.com",
  "password": "rusl123"
}
Response:

{
  "success": true,
  "technician": {
    "id": 1,
    "technicianId": "TECH001",
    "fullName": "Ruchira",
    "email": "ruchira@rjt.com",
    "assignedBinId": "BIN001",
    "specificationArea": "FAS"
  },
  "bin": {
    "binId": "BIN001",
    "location": "CS Lab (FAS)",
    "isOnline": true,
    "lastPing": "2026-02-04 10:22:00"
  }
}
Monitoring & Telemetry
[NEW] 
bin_status.php
Functionality:

Returns current status of all 3 containers for a specific bin
Includes fill levels, weights, status, and last updated timestamps
Used for real-time polling every 5-10 seconds
Request:

GET /api/bin_status.php?binId=BIN001
Response:

{
  "success": true,
  "bin": {
    "binId": "BIN001",
    "location": "CS Lab (FAS)",
    "isOnline": true,
    "lastPing": "2026-02-04 10:22:00"
  },
  "containers": [
    {
      "id": 1,
      "type": "GREEN",
      "riskLevel": "Low Risk",
      "fillLevelPct": 45.5,
      "weightKg": 3.2,
      "particleCount": 120,
      "status": "NORMAL",
      "lastUpdated": "2026-02-04 10:21:30"
    },
    {
      "id": 2,
      "type": "YELLOW",
      "riskLevel": "Medium Risk",
      "fillLevelPct": 78.0,
      "weightKg": 8.5,
      "particleCount": 350,
      "status": "NEARLY_FULL",
      "lastUpdated": "2026-02-04 10:21:30"
    },
    {
      "id": 3,
      "type": "RED",
      "riskLevel": "High Risk / Hazardous E-Waste",
      "fillLevelPct": 92.0,
      "weightKg": 12.3,
      "particleCount": 850,
      "status": "FULL",
      "lastUpdated": "2026-02-04 10:21:30"
    }
  ]
}
[NEW] 
telemetry_submit.php
Functionality:

Receives hardware telemetry data (Phase 2)
Updates container fill level and weight
Updates bin's last_ping timestamp
Triggers auto-alert generation if needed
Request:

POST /api/telemetry_submit.php
{
  "binId": "BIN001",
  "containerId": "RED",
  "fillLevelPct": 88.5,
  "weightKg": 12.4,
  "particleCount": 780
}
Waste Items Tracking
[NEW] 
waste_items.php
Functionality:

Fetch recent waste items for a specific container
Used by Container Detail screen to show latest sorted items
Supports pagination with limit parameter
Request:

GET /api/waste_items.php?binId=BIN001&containerType=RED&limit=10
Response:

{
  "success": true,
  "items": [
    {
      "id": 45,
      "itemName": "Lithium Battery",
      "category": "E-Waste",
      "hazardsProbability": "HIGH",
      "classificationConfidence": 0.94,
      "detectedAt": "2026-02-04 10:15:23"
    },
    {
      "id": 44,
      "itemName": "Circuit Board",
      "category": "E-Waste",
      "hazardsProbability": "MEDIUM",
      "classificationConfidence": 0.87,
      "detectedAt": "2026-02-04 09:58:12"
    }
  ]
}
Alerts Management
[NEW] 
alerts.php
Functionality:

GET: Fetch alerts for a specific bin, optionally filtered by status
POST: Update alert status (acknowledge/resolve)
Request (Fetch):

GET /api/alerts.php?binId=BIN001&status=NEW
Response:

{
  "success": true,
  "alerts": [
    {
      "id": 5,
      "binId": "BIN001",
      "containerType": "RED",
      "alertType": "BIN_FULL",
      "severity": "HIGH",
      "message": "RED container is full (92%). Immediate attention required.",
      "status": "NEW",
      "createdAt": "2026-02-04 09:45:00"
    }
  ]
}
Request (Update):

POST /api/alerts.php
{
  "alertId": 5,
  "action": "acknowledge",
  "technicianId": 1
}
POST /api/alerts.php
{
  "alertId": 5,
  "action": "resolve",
  "technicianId": 1,
  "resolutionNote": "Container emptied and cleaned"
}
Complaints Management
[NEW] 
complaints.php
Functionality:

GET: Fetch complaints for a specific bin
POST: Update complaint status
Request (Fetch):

GET /api/complaints.php?binId=BIN001
Response:

{
  "success": true,
  "complaints": [
    {
      "id": 3,
      "binId": "BIN001",
      "category": "BIN_DAMAGED",
      "description": "The flap is stuck and won't open properly",
      "status": "NEW",
      "submittedAt": "2026-02-04 08:30:00"
    }
  ]
}
[NEW] 
complaint_submit.php
Functionality:

Public endpoint for Google Apps Script integration
Receives complaint data from Google Forms
No authentication required (public submission)
Request:

POST /api/public/complaint_submit.php
{
  "binId": "BIN001",
  "category": "BIN_DAMAGED",
  "description": "The flap is stuck"
}
Telemetry Simulator (Phase 1)
[NEW] 
simulate_telemetry.php
Functionality:

Runs continuously (or via cron every 30 seconds)
Simulates realistic fill level and weight changes
Simulates particle count variations
Randomly inserts waste items into containers to simulate sorting events
Updates all containers across all bins
Implements gradual filling patterns:
GREEN: Slow fill rate (general waste)
YELLOW: Medium fill rate (recyclables)
RED: Slow fill rate (hazardous items are rare)
Updates bin last_ping timestamp
Triggers auto-alert generation via helper function
Waste Item Simulation:

Random 20% chance per container per update cycle
Insert waste item with:
Random category (based on container type)
Random hazards_probability (weighted by container risk level)
Random classification_confidence (0.75-0.99)
Current timestamp
Example categories by container:

GREEN: "Plastic", "Paper", "Organic", "General"
YELLOW: "Metal", "Glass", "Recyclable Plastic", "Cardboard"
RED: "E-Waste", "Battery", "Chemical Container", "Toxic Material"
Auto-Alert Generation Logic:

Fill level ≥ 90% → Create BIN_FULL alert (HIGH severity)
Fill level ≥ 70% and < 90% → Create NEARLY_FULL alert (MEDIUM severity)
Random 5% chance → Create HAZARD_DETECTED alert for RED container
No telemetry update for 5 minutes → Create SENSOR_FAILURE alert



Flutter Mobile App
Dependencies
# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0              # API calls
  provider: ^6.1.1          # State management
  shared_preferences: ^2.2.2 # Local storage
  intl: ^0.18.1             # Date formatting
App Structure
[NEW] 
main.dart
App initialization
Theme configuration (modern, clean design)
Navigation setup
Provider initialization
Models Layer
[NEW] 
models/technician.dart

Technician data model with JSON serialization
[NEW] 
models/bin.dart

Bin and Container data models
[NEW] 
models/alert.dart

Alert data model
[NEW] 
models/complaint.dart

Complaint data model
[NEW] 
models/waste_item.dart

Waste item data model with category, hazards_probability, and classification_confidence
Services Layer
[NEW] 
services/api_service.dart

Functionality:

Base API configuration (localhost for development)
HTTP client wrapper with error handling
All API method implementations:
register()
login()
getBinStatus()
getAlerts()
updateAlertStatus()
getComplaints()
updateComplaintStatus()
getWasteItems(binId, containerType, limit)
[NEW] 
services/auth_service.dart

Authentication state management
Token/session storage
Auto-login functionality
Screens
[NEW] 
screens/splash_screen.dart

App branding/logo
Auto-navigation after 2 seconds
[NEW] 
screens/login_screen.dart

Email/Technician ID input
Password input
"Register" navigation link
Form validation
[NEW] 
screens/register_screen.dart

All registration fields
Bin dropdown with 8 predefined options
Password confirmation validation
Bin assignment error handling
[NEW] 
screens/dashboard_screen.dart

Layout:

Top section: Bin ID, location, online status, last ping
3 container cards (GREEN, YELLOW, RED) showing:
Risk level badge with color coding
Fill level percentage with visual indicator
Weight in kg
Status (Normal/Nearly Full/Full)
Last updated timestamp
"View Details" button
Real-time polling: Timer.periodic(Duration(seconds: 8), ...) calls getBinStatus()
Pull-to-refresh functionality
[NEW] 
screens/container_detail_screen.dart

Large container info display with particle count
Recent waste items list (latest 10 from /api/waste_items.php)
Item name
Category badge
Hazards probability indicator (color-coded: LOW=green, MEDIUM=yellow, HIGH=red)
Detection timestamp
Classification confidence percentage
Links to related alerts
[NEW] 
screens/alerts_screen.dart

Tabbed interface: All / New / Acknowledged / Resolved
Alert list with severity indicators
Real-time polling for new alerts
[NEW] 
screens/alert_detail_screen.dart

Full alert message
"Acknowledge" button (if NEW)
"Resolve" button + note input (if ACKNOWLEDGED)
Status history timeline
[NEW] 
screens/complaints_screen.dart

Complaint list with filtering
Status update functionality
Real-time polling
[NEW] 
screens/complaint_detail_screen.dart

Full complaint details
Status dropdown (NEW → IN_PROGRESS → RESOLVED)
Resolution note input
[NEW] 
screens/profile_screen.dart

Technician info display
Assigned bin info
Logout button
Navigation
Bottom navigation with 4 tabs:

Dashboard
Alerts
Complaints
Profile
Documentation
[NEW] 
README.md
Comprehensive guide covering:

Prerequisites

Install XAMPP (with Apache + MySQL + PHP)
How to check if already installed
Install Flutter SDK
IDE recommendations (VS Code, Android Studio)
XAMPP Setup

Start Apache and MySQL services
Access phpMyAdmin (http://localhost/phpmyadmin)
Create database smart_eco_bin
Database Setup

Import database/schema.sql via phpMyAdmin
Import database/seed_data.sql
Verify tables created
Backend Setup

Copy backend/ to XAMPP's htdocs/smart-eco-bin/
Configure database credentials in config/database.php
Test API endpoints with browser/cURL
Simulator Setup

Run php simulator/simulate_telemetry.php in terminal
Keep running in background
Verify data updating in phpMyAdmin
Flutter App Setup

Navigate to mobile/ directory
Run flutter pub get
Update API URL in services/api_service.dart
Run flutter run (ensure emulator/device connected)
Testing

Login with demo account: ruchira@rjt.com / rusl123
Verify dashboard updates every 8 seconds
Test alerts and complaints modules
cURL Test Examples

Registration
Login
Fetch bin status
Fetch alerts
Update alert
Telemetry submission
Troubleshooting

Common XAMPP issues
Database connection errors
Flutter build issues
API CORS problems
[NEW] 
ARCHITECTURE.md
Big picture overview:

System Overview Diagram (text-based or mermaid)

Public Users → QR Code → Google Form → Apps Script → MySQL
Simulator (Phase 1) → MySQL ← Backend API ← Flutter App
ESP32 Hardware (Phase 2) → Backend API
Component Descriptions

Flutter mobile app role
PHP backend API responsibilities
MySQL database structure
Telemetry simulator purpose
Future hardware integration
Data Flow Examples

User registration flow
Real-time monitoring flow
Alert generation flow
Complaint submission flow
Technology Decisions

Why MySQL over Firebase
Why polling over WebSockets
Why PHP for backend
Phase 1 vs Phase 2 strategy
API Contract

All endpoint specifications
Request/response formats
Authentication mechanism
Security Considerations

Password hashing (bcrypt)
SQL injection prevention (prepared statements)
Input validation
Verification Plan
Automated Tests
Backend API Testing (cURL)

# Test registration
curl -X POST http://localhost/smart-eco-bin/api/register.php \
  -H "Content-Type: application/json" \
  -d '{"technicianId":"TECH002","userName":"Test User","email":"test@rjt.com","password":"test123","specificationArea":"FAS","binId":"BIN002"}'
# Test login
curl -X POST http://localhost/smart-eco-bin/api/login.php \
  -H "Content-Type: application/json" \
  -d '{"identifier":"ruchira@rjt.com","password":"rusl123"}'
# Test bin status
curl http://localhost/smart-eco-bin/api/bin_status.php?binId=BIN001
# Test alerts fetch
curl http://localhost/smart-eco-bin/api/alerts.php?binId=BIN001
Database Verification

Check all tables created successfully
Verify seed data inserted
Confirm constraints working (bin assignment uniqueness)
Simulator Testing

Run simulator for 2 minutes
Verify container fill levels updating
Check alerts auto-generated when fill level ≥ 90%
Manual Verification
Flutter App Flow Testing

Complete registration flow with all 8 bin options
Test bin assignment uniqueness (try registering 2 users to same bin)
Login with demo account
Verify dashboard shows 3 containers
Confirm real-time updates happening every 8 seconds
Navigate to container details
Test alert acknowledgement and resolution
Test complaint status updates
Verify logout functionality
End-to-End Scenario

Start simulator
Watch RED container fill level reach 90%
Verify alert auto-generated
Open mobile app
See alert appear within 10 seconds (next poll)
Acknowledge alert
Add resolution note
Verify status updated in database
Performance Check

Success Criteria
✅ All 8 bins available in registration dropdown
✅ Bin assignment uniqueness enforced
✅ Demo account can login successfully
✅ Dashboard displays 3 containers with live data
✅ Real-time polling working (8-second intervals)
✅ Alerts auto-generated when fill ≥ 90%
✅ Alert status updates (NEW → ACK → RESOLVED) working
✅ Complaints fetched and displayed
✅ All API endpoints return correct JSON
✅ README instructions allow fresh setup in < 30 minutes


