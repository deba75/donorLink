# DonorLink - Blood Donation Management System

## Project Overview
DonorLink is a comprehensive Flutter-based mobile application that connects blood donors with recipients (hospitals and other donors) through a real-time platform. The app facilitates blood donation scheduling, peer-to-peer blood requests, and maintains donation history with eligibility tracking.

---

## Core Features

### 1. **Multi-Role Authentication System**
- **Files:**
  - `lib/features/auth/views/sign_up_screen.dart`
  - `lib/features/auth/views/login_screen.dart`
  - `lib/features/auth/views/signup_screen.dart`
  - `lib/features/auth/controllers/auth_controller.dart`
  - `lib/features/auth/repository/auth_repository.dart`
  - `lib/features/auth/models/user.dart`

- **Features:**
  - Firebase Authentication integration
  - Three user roles: Donor, Hospital, Admin
  - Multi-role support (users can have multiple roles with one email)
  - Required phone number during signup
  - Email/password authentication
  - Auto-login and session management

---

### 2. **Donor Management System**

#### A. Donor Dashboard
- **File:** `lib/features/donor/views/donor_home_screen.dart`
- **Features:**
  - Personalized greeting with blood type display
  - Quick action buttons (Donate Blood Now, Find Donors, View History)
  - Upcoming appointments section with real-time updates
  - Incoming blood requests with accept/decline functionality
  - Sent blood requests tracking
  - Blood donation tips and health information

#### B. Donor Profile
- **File:** `lib/features/donor/views/donor_profile_screen.dart`
- **Features:**
  - Complete donor information display (name, email, phone, location)
  - Blood type and donation statistics
  - Last donation date tracking
  - Days until next eligible donation (120-day/4-month period)
  - Total donations count
  - Eligibility status with visual indicators

#### C. Donor Discovery
- **File:** `lib/features/donor/views/donor_list_screen.dart`
- **Features:**
  - Browse all registered donors
  - Search by name
  - Filter by blood type
  - View donor contact information (phone, email, location)
  - Send blood request directly to donors
  - Real-time donor availability status

#### D. Donation History
- **File:** `lib/features/donor/views/donation_history_screen.dart`
- **Features:**
  - Complete donation history with timeline view
  - Status indicators (Scheduled, Completed, Cancelled)
  - Done/Cancel actions for scheduled donations
  - Hospital/requester information
  - Donation dates and locations
  - Notes and additional details

#### E. Blood Request Management
- **File:** `lib/features/donor/views/blood_requests_screen.dart`
- **Features:**
  - View all sent blood requests
  - Request status tracking (Pending, Accepted, Declined)
  - Response messages from donors
  - Request timestamps
  - Detailed request information dialog
  - Color-coded status indicators

#### F. Donation Booking
- **File:** `lib/features/donor/views/book_donation_screen.dart`
- **Features:**
  - Schedule blood donation appointments
  - Select hospital/blood bank
  - Choose donation date and time
  - Add notes for special requirements
  - Confirmation and notification system

---

### 3. **Admin Management System**

#### A. Admin Dashboard
- **File:** `lib/features/admin/views/admin_home_screen.dart`
- **Features:**
  - System overview and statistics
  - Total donors, hospitals, and requests tracking
  - Quick access to management sections
  - Real-time data synchronization

#### B. Donor Management (Admin)
- **File:** `lib/features/admin/views/admin_donor_screen.dart`
- **Features:**
  - View all registered donors
  - Donor contact information (phone, email, location)
  - Blood type distribution
  - Search and filter capabilities
  - Donor status management

#### C. Hospital Management (Admin)
- **File:** `lib/features/admin/views/admin_hospital_screen.dart`
- **Features:**
  - View all registered hospitals
  - Hospital verification system
  - Contact information management
  - Location tracking
  - Hospital activity monitoring

#### D. Blood Request Management (Admin)
- **File:** `lib/features/admin/views/admin_request_screen.dart`
- **Features:**
  - Monitor all blood requests
  - Request status tracking
  - Urgency level management
  - Hospital-donor matching oversight

---

### 4. **Hospital Management System**

#### A. Hospital Dashboard
- **File:** `lib/features/hospital/views/hospital_home_screen.dart`
- **Features:**
  - Hospital-specific dashboard
  - Blood inventory overview
  - Active requests monitoring
  - Donation management

#### B. Blood Request Creation
- **Files:**
  - `lib/features/hospital/views/create_request_screen.dart`
  - `lib/features/hospital/controllers/hospital_controller.dart`
- **Features:**
  - Create blood requests with urgency levels
  - Specify blood type and units required
  - Set required-by dates
  - Patient information entry
  - Notify matching donors

#### C. Blood Inventory Management
- **Files:**
  - `lib/features/hospital/views/blood_inventory_screen.dart`
  - `lib/features/hospital/models/inventory.dart`
- **Features:**
  - Track blood units by type
  - Expiration date monitoring
  - Stock level alerts
  - Inventory history

---

### 5. **Blood Request System**

#### A. Models
- **File:** `lib/features/auth/models/blood_models.dart`
- **Key Classes:**
  - `BloodRequest`: Peer-to-peer and hospital blood requests
  - `DonationRecord`: Donation history tracking
  - `BloodInventory`: Hospital blood stock management
  - `BloodType`: Enum with display extensions (A+, B+, O+, etc.)
  - `DonationStatus`: Scheduled, Completed, Cancelled, Rejected

#### B. Request Features
- Peer-to-peer blood requests between donors
- Hospital-initiated blood requests
- Request status tracking (Pending, Accepted, Declined)
- Response messaging system
- Target donor identification (`targetDonorUid`)
- Urgency level system (1-5 scale)
- Units required tracking
- Required-by date scheduling

---

### 6. **Database & Backend**

#### A. Database Service
- **File:** `lib/core/database_service.dart`
- **Key Methods:**
  - User management (CRUD operations)
  - Donor profile operations
  - Hospital profile operations
  - Blood request operations
  - Donation record management
  - Real-time streams for live updates
  - Geolocation-based queries
  - Distance calculations

#### B. Repositories
- **Files:**
  - `lib/features/auth/repository/auth_repository.dart`
  - `lib/features/donor/repository/donor_repository.dart`
  - `lib/features/hospital/repository/hospital_repository.dart`
- **Features:**
  - Firebase Firestore integration
  - Authentication handling
  - Data validation
  - Error handling
  - Caching mechanisms

---

### 7. **Controllers & State Management**

#### A. Riverpod State Management
- **Files:**
  - `lib/features/auth/controllers/auth_controller.dart`
  - `lib/features/donor/controllers/donor_controller.dart`
  - `lib/features/blood/controllers/blood_controller.dart`
  - `lib/features/hospital/controllers/hospital_controller.dart`

- **Features:**
  - Reactive state management
  - Async data handling
  - Error state management
  - Loading states
  - Real-time updates

---

### 8. **UI Components & Widgets**

#### A. Custom Widgets
- **Files:**
  - `lib/widgets/custom_button.dart`
  - `lib/widgets/custom_text_field.dart`
  - `lib/widgets/custom_dropdown.dart`
- **Features:**
  - Consistent UI design
  - Reusable components
  - Form validation
  - Loading states

#### B. Constants & Utilities
- **Files:**
  - `lib/core/constants.dart`
  - `lib/core/utils.dart`
- **Features:**
  - App-wide constants (colors, padding, roles)
  - Validation functions
  - Date formatting
  - Snackbar utilities
  - Blood type definitions

---

### 9. **Navigation & Routing**

- **File:** `lib/routes/app_routes.dart`
- **Routes:**
  - `/login` - Login screen
  - `/signup` - Registration screen
  - `/donor/home` - Donor dashboard
  - `/donor/profile` - Donor profile
  - `/donor/history` - Donation history
  - `/donor/book` - Book donation
  - `/admin/home` - Admin dashboard
  - `/hospital/home` - Hospital dashboard

---

### 10. **Firebase Configuration**

#### A. Firebase Setup
- **Files:**
  - `lib/firebase_options.dart`
  - `android/app/google-services.json`
  - `firebase.json`
  - `firestore.rules`
  - `firestore.indexes.json`

#### B. Collections
- **users**: User accounts with roles and contact info
- **donor_profiles**: Donor-specific information (blood type, availability, location, phone)
- **hospital_profiles**: Hospital information and verification
- **blood_requests**: All blood requests (peer-to-peer and hospital)
- **donation_records**: Complete donation history
- **blood_inventory**: Hospital blood stock

---

## Key Technical Features

### 1. **Real-Time Data Synchronization**
- Firebase Firestore streams
- Automatic UI updates
- Live request status changes
- Real-time donor availability

### 2. **Donation Eligibility System**
- 120-day (4-month) waiting period
- Automatic eligibility calculation
- Visual status indicators
- Days remaining display

### 3. **Geolocation Features**
- UserGeoPoint model for location storage
- Distance calculation between donors/hospitals
- Location-based donor search
- Address management

### 4. **Request Workflow**
1. Donor/Hospital sends blood request
2. Target donor receives in "Incoming Requests"
3. Donor can Accept or Decline
4. Acceptance creates scheduled donation
5. Scheduled donation appears in "Upcoming Appointments"
6. Donor marks as "Done" or "Cancel"
7. Completion updates profile and eligibility
8. Requester receives notification of response

### 5. **Security & Validation**
- Phone number required during signup
- Email validation
- Password strength requirements (min 6 characters)
- Phone number validation (min 10 digits)
- Firebase security rules
- Role-based access control

---

## Project Structure

```
lib/
├── core/
│   ├── constants.dart
│   ├── database_service.dart
│   └── utils.dart
├── features/
│   ├── auth/
│   │   ├── controllers/
│   │   ├── models/
│   │   ├── repository/
│   │   ├── services/
│   │   └── views/
│   ├── donor/
│   │   ├── controllers/
│   │   ├── repository/
│   │   └── views/
│   ├── admin/
│   │   ├── models/
│   │   └── views/
│   ├── hospital/
│   │   ├── controllers/
│   │   ├── models/
│   │   ├── repository/
│   │   └── views/
│   └── blood/
│       └── controllers/
├── routes/
│   └── app_routes.dart
├── widgets/
│   ├── custom_button.dart
│   ├── custom_dropdown.dart
│   └── custom_text_field.dart
├── firebase_options.dart
└── main.dart
```

---

## Database Schema

### Users Collection
```
{
  uid: string
  email: string
  name: string
  phone: string
  roles: [string]
  primaryRole: string
  bloodType: string (for donors)
  createdAt: timestamp
  updatedAt: timestamp
  isActive: boolean
}
```

### Donor Profiles Collection
```
{
  uid: string
  bloodType: string
  age: number
  phone: string
  location: {latitude, longitude, address}
  isAvailable: boolean
  lastDonation: timestamp
  medicalConditions: [string]
  weight: number
}
```

### Blood Requests Collection
```
{
  id: string
  hospitalUid: string (requester)
  hospitalName: string
  targetDonorUid: string
  bloodType: string
  unitsRequired: number
  urgencyLevel: number
  patientName: string
  contactNumber: string
  address: string
  location: GeoPoint
  requestedAt: timestamp
  requiredBy: timestamp
  status: string
  responseStatus: string (pending/accepted/declined)
  responseMessage: string
  respondedAt: timestamp
  notes: string
}
```

### Donation Records Collection
```
{
  id: string
  donorUid: string
  donorName: string
  hospitalUid: string
  hospitalName: string
  requestId: string
  bloodType: string
  donatedAt: timestamp
  donationLocation: GeoPoint
  status: string (scheduled/completed/cancelled)
  notes: string
  healthMetrics: object
}
```

---

## Installation & Setup

1. **Flutter SDK**: Ensure Flutter is installed
2. **Firebase Project**: Create and configure Firebase project
3. **Dependencies**: Run `flutter pub get`
4. **Google Services**: Add `google-services.json` for Android
5. **Firebase Config**: Run `flutterfire configure`
6. **Run App**: `flutter run`

---

## Dependencies (pubspec.yaml)

- `flutter`: SDK
- `firebase_core`: Firebase initialization
- `firebase_auth`: Authentication
- `cloud_firestore`: Database
- `firebase_storage`: File storage
- `firebase_analytics`: Analytics
- `flutter_riverpod`: State management
- Additional UI and utility packages

---

## Future Enhancement Opportunities

1. Push notifications for blood requests
2. Chat system between donors and hospitals
3. Blood donation certificates generation
4. Emergency blood request alerts
5. Donor rewards/badges system
6. Integration with blood banks
7. Medical report uploads
8. Multi-language support
9. Dark mode theme
10. Export donation history as PDF

---

## Project Status: ✅ Complete & Functional

All core features implemented and tested:
- ✅ Multi-role authentication
- ✅ Donor management and discovery
- ✅ Peer-to-peer blood requests
- ✅ Hospital blood request system
- ✅ Donation scheduling and tracking
- ✅ Request accept/decline workflow
- ✅ Real-time Firebase synchronization
- ✅ 4-month eligibility tracking
- ✅ Admin dashboard and management
- ✅ Phone number requirement in signup

---

**Project Type**: Mobile Application (Flutter)  
**Platform**: Android, iOS  
**Backend**: Firebase (Firestore, Auth, Storage, Analytics)  
**State Management**: Riverpod  
**Architecture**: Feature-based modular structure  
**Last Updated**: November 19, 2025
