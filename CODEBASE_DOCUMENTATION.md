# DonorLink - Codebase Documentation

## Project Overview

**DonorLink** is a comprehensive Flutter-based mobile application designed to facilitate blood donation management. It connects blood donors, hospitals, and administrators in a unified platform to streamline blood donation requests, inventory management, and campaign coordination.

### Key Technologies
- **Framework**: Flutter (Dart SDK ^3.8.1)
- **State Management**: Riverpod (flutter_riverpod ^2.4.0)
- **Backend**: Firebase
  - Firebase Core ^3.6.0
  - Firebase Auth ^5.3.1
  - Cloud Firestore ^5.4.3
  - Firebase Analytics ^11.3.3
  - Firebase Storage ^12.3.2
- **Additional Libraries**: UUID, Intl

---

## Architecture & Project Structure

The application follows a **feature-first architecture** with a clean separation of concerns:

```
lib/
├── core/                    # Core utilities and services
├── features/                # Feature-based modules
│   ├── admin/              # Admin functionality
│   ├── auth/               # Authentication
│   ├── blood/              # Blood management
│   ├── campaigns/          # Campaign management
│   ├── donor/              # Donor features
│   ├── hospital/           # Hospital features
│   └── notifications/      # Notification system
├── routes/                 # App routing
└── widgets/                # Reusable widgets
```

---

## Core Components

### 1. Core Module (`lib/core/`)

#### `constants.dart`
Centralized application constants including:
- **Colors**: Primary (blood red #E53935), Secondary (blue), Accent (green)
- **Text Styles**: Heading, subheading, body text
- **Padding & Border Radius**: Standardized spacing
- **Blood Types**: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
- **User Roles**: donor, hospital, admin

#### `database_service.dart` (852 lines)
Core Firebase Firestore service handling all database operations:

**Collections:**
- `users` - User account information
- `donor_profiles` - Donor-specific data
- `hospital_profiles` - Hospital information
- `admin_profiles` - Admin data
- `blood_requests` - Blood donation requests
- `donation_records` - Historical donation data
- `blood_inventory` - Hospital blood stock
- `campaigns` - Blood donation campaigns

**Key Methods:**
- User profile CRUD operations (create, read, update)
- Blood request management
- Donation record tracking
- Blood inventory management
- Campaign operations
- Firebase connection testing

#### `theme.dart`
Application theming with light and dark mode support using system default fonts.

#### `user_roles.dart`
Enum definition for user roles: `donor`, `hospital`, `admin`

#### `utils.dart`
Utility functions and helper methods.

#### `firebase_data_seeder.dart`
Seed data generator for populating the database with test data.

---

## Features

### 2. Authentication Feature (`features/auth/`)

#### Models
**`user.dart`** - Core user models:
- **AppUser**: Base user with uid, email, name, role, timestamps
- **DonorProfile**: Age, blood type, phone, location, availability, last donation date, medical conditions, weight
- **HospitalProfile**: Hospital name, license number, phone, location, address, website, emergency contact
- **AdminProfile**: Department, permissions
- **UserGeoPoint**: Latitude/longitude for location tracking

**`blood_models.dart`** - Blood-related models:
- **BloodRequest**: Hospital blood requests with urgency levels (1-5), units required, patient details
- **BloodRequestStatus**: active, fulfilled, expired, cancelled
- **DonationRecord**: Complete donation history with health metrics
- **DonationStatus**: scheduled, completed, cancelled
- **BloodInventory**: Hospital blood stock with expiry tracking

#### Controllers
**`auth_controller.dart`** - Authentication state management using Riverpod:
- Sign up with email/password
- Sign in with email/password
- Sign out
- Password reset
- Account deletion
- Profile updates
- Role-based profile creation

**`profile_controller.dart`** - User profile management

#### Repository
**`auth_repository.dart`** - Firebase Auth abstraction layer

#### Services
**`user_profile_service.dart`** - User profile data operations

#### Views
- **`auth_wrapper.dart`**: Authentication state handler with auto-navigation based on user role (supports multi-role users)
- **`login_screen.dart`**: Email/password login interface
- **`sign_up_screen.dart`**: User registration with role selection
- **`role_selection_screen.dart`**: Multi-role user role switcher
- **`forgot_password_screen.dart`**: Password reset functionality
- **`firebase_test_screen.dart`**: Firebase connection testing UI

---

### 3. Donor Feature (`features/donor/`)

#### Views
**`donor_home_screen.dart`** (438 lines) - Main donor dashboard with bottom navigation:
- **Home Dashboard**: Profile overview, upcoming donations, statistics
- **Donation History**: Past donation records
- **Book Donation**: Schedule new donation appointments
- **Campaigns**: View and participate in blood donation campaigns
- **Notifications**: Alerts and updates

**`donation_history_screen.dart`** - Complete donation history with filtering

**`book_donation_screen.dart`** - Appointment booking interface

**`donor_profile_screen.dart`** - Donor profile management

#### Models
**`donation.dart`** - Donation record model

---

### 4. Hospital Feature (`features/hospital/`)

#### Views
**`hospital_home_screen_fixed.dart`** (823 lines) - Hospital dashboard with 4 main sections:
1. **Dashboard**: Overview statistics, recent requests, inventory status
2. **Inventory Management**: Blood stock levels, expiry tracking, restock alerts
3. **Request Management**: Create and manage blood requests with urgency levels
4. **Campaigns**: Organize blood donation drives

**`hospital_inventory_management_screen.dart`** - Detailed inventory control

**`hospital_request_management_screen.dart`** - Blood request creation and tracking

#### Models
**`inventory.dart`** - Blood inventory model with expiry tracking
**`request.dart`** - Blood request model

---

### 5. Admin Feature (`features/admin/`)

#### Views
**`admin_home_screen.dart`** (522 lines) - Comprehensive admin dashboard:
- **Dashboard**: System-wide statistics and monitoring
- **Donor Management**: View, approve, and manage donor accounts
- **Hospital Management**: Hospital verification and oversight
- **Blood Request Management**: System-wide request monitoring
- **Campaign Management**: Approve and coordinate campaigns
- **Data Seeder**: Populate database with test data

Additional admin screens:
- `admin_donor_screen.dart`
- `admin_hospital_screen.dart`
- `admin_blood_request_screen.dart`
- `admin_campaign_screen.dart`
- `admin_data_seeder_screen.dart`

#### Models
**`admin_models.dart`** - Admin-specific data structures

---

### 6. Blood Management Feature (`features/blood/`)

#### Controllers
**`blood_controller.dart`** - Blood request and inventory state management

---

### 7. Campaigns Feature (`features/campaigns/`)

#### Models
**`campaign.dart`** - Campaign model with:
- Title, date, location
- Participant list
- Campaign status

#### Views
**`campaign_list_screen.dart`** - Display and filter campaigns

---

### 8. Notifications Feature (`features/notifications/`)

#### Models
**`notification.dart`** - Notification model

#### Views
**`notification_screen.dart`** - User notifications interface

---

### 9. Debug Feature (`features/debug/`)

**`firebase_debug_screen.dart`** - Firebase connection and permission debugging tool

---

## Routing

### `app_router.dart`
Centralized routing configuration with error boundaries wrapping each route:
- `/login` - Login screen
- `/signup` - Registration
- `/forgot-password` - Password reset
- `/role-selection` - Multi-role switcher
- `/donor-home` - Donor dashboard
- `/hospital-home` - Hospital dashboard
- `/admin-home` - Admin dashboard
- `/firebase-test` - Firebase testing
- `/firebase-connection-test` - Connection diagnostics

---

## Reusable Widgets (`widgets/`)

- **`blood_group_selector.dart`** - Blood type selection dropdown
- **`custom_button.dart`** - Styled button component
- **`custom_dropdown.dart`** - Generic dropdown widget
- **`custom_text_field.dart`** - Styled input field
- **`donation_status_badge.dart`** - Visual status indicators
- **`error_boundary.dart`** - Error handling wrapper for graceful degradation

---

## Main Application Entry

### `main.dart` (110 lines)
Application initialization:
1. Initialize Firebase with platform-specific configuration
2. Set up Firebase Analytics
3. Wrap app in `ProviderScope` for Riverpod state management
4. Configure material app with custom theme
5. Set `AuthWrapper` as home screen
6. Define all named routes with error boundaries

### Other Entry Points
- **`data_seeder_main.dart`** - Database seeding utility
- **`firebase_connection_test.dart`** - Connection testing utility
- **`firebase_options.dart`** - Auto-generated Firebase configuration

---

## Key Features & Functionality

### Multi-Role Support
The application supports users having multiple roles (e.g., a donor who is also an admin). The `AuthWrapper` detects multi-role users and presents a role selection screen, while single-role users are routed directly to their dashboard.

### Real-time Data Sync
Using Firestore's real-time capabilities, the app provides live updates for:
- Blood requests
- Inventory levels
- Campaign participation
- Notifications

### Location-Based Services
The `UserGeoPoint` model enables:
- Finding nearby donors
- Mapping hospital locations
- Distance-based donor matching

### Blood Request Urgency
5-level urgency system (1=routine, 5=critical) helps prioritize requests and notify appropriate donors.

### Inventory Management
Hospitals can:
- Track blood units by type
- Monitor expiration dates
- Receive low-stock alerts
- Record incoming and outgoing units

### Campaign Management
Organize blood donation drives with:
- Date and location tracking
- Participant registration
- Admin approval workflow

### Error Handling
Comprehensive error boundaries throughout the app ensure graceful degradation when components fail, showing user-friendly error messages instead of crashes.

---

## Firebase Security

The application implements comprehensive Firebase security rules for all collections:

### Collections & Permissions:

1. **`users`**: User account information
   - Create: Authenticated users can create their own document
   - Read: Users can read their own data; admins can read all
   - Update/Delete: Users can modify their own data

2. **`donor_profiles`**: Donor-specific data
   - Create: Donors can create their own profile
   - Read: Donors (own), hospitals (all), admins (all)
   - Update/Delete: Donors (own only)

3. **`hospital_profiles`**: Hospital information
   - Create: Hospitals can create their own profile
   - Read: All authenticated users
   - Update/Delete: Hospitals (own only)

4. **`admin_profiles`**: Admin data
   - Create: Admins can create their own profile
   - Read: Admins only
   - Update/Delete: Admins (own only)

5. **`blood_requests`**: Blood donation requests
   - Create: Hospitals only (must match hospitalId)
   - Read: All authenticated users
   - Update/Delete: Hospital owner or admins

6. **`donation_records`**: Historical donation data
   - Create: Donors or hospitals involved
   - Read: Donor (own), hospital (own), admins (all)
   - Update: Hospital owner or admins
   - Delete: Admins only (data integrity)

7. **`blood_inventory`**: Hospital blood stock
   - Create: Hospitals (own only, must match hospitalId)
   - Read: All authenticated users
   - Update/Delete: Hospital owner only

8. **`campaigns`**: Blood donation campaigns
   - Create: Hospitals or admins
   - Read: All authenticated users
   - Update/Delete: Campaign organizer or admins

9. **`notifications`**: User notifications
   - Create: System/authenticated users
   - Read/Update/Delete: User's own notifications only

### Security Rules File:
- **`firestore.rules`**: Production rules (should be deployed)
- **`firestore.rules.complete`**: Comprehensive rules with all collections
- **`firestore.indexes.json`**: Firestore composite indexes

### Common Issues:
- **Permission Denied on Signup**: Ensure `users` collection has create rule for authenticated users
- **Role-based Access**: Helper functions check user role from `users` collection
- **Owner Verification**: Most operations restricted to document owner or admin

---

## Development Utilities

### Debug Tools
- **Firebase Debug Screen**: Test Firestore connectivity and permissions
- **Connection Test**: Verify read/write access for authenticated users
- **Data Seeder**: Populate database with realistic test data

### Testing
- `test/widget_test.dart` - Widget testing setup

---

## Platform Support

The application is configured for multi-platform deployment:
- **Android** (`android/`) - Gradle-based build with google-services.json
- **iOS** (`ios/`) - Xcode project with Firebase configuration
- **Web** (`web/`) - Progressive web app support
- **Windows** (`windows/`) - Desktop application
- **Linux** (`linux/`) - Desktop application
- **macOS** (`macos/`) - Desktop application

---

## Build & Assets

### Assets (`assets/`)
- `images/` - Application images and icons

### Build Output (`build/`)
Generated files including:
- Compiled assets
- Plugin registrant
- Localizations
- Font manifests

---

## State Management Architecture

The app uses **Riverpod** for state management with several provider types:

1. **StateNotifierProvider**: For complex state (AuthController)
2. **StreamProvider**: For real-time Firebase data (authStateProvider)
3. **FutureProvider**: For async data fetching (currentAppUserProvider)
4. **Provider**: For simple dependencies (authRepositoryProvider, databaseServiceProvider)

---

## Data Flow

```
User Action → Controller → Repository → Firebase
                ↓
            State Update
                ↓
          UI Re-render
```

1. User interacts with UI
2. Controller processes action
3. Repository handles Firebase operations
4. State updates via Riverpod
5. UI automatically reflects changes

---

## Code Organization Principles

1. **Feature-First**: Related code grouped by feature, not by type
2. **Separation of Concerns**: Models, views, controllers, repositories separated
3. **Single Responsibility**: Each class has one clear purpose
4. **Dependency Injection**: Services injected via Riverpod providers
5. **Error Handling**: Comprehensive try-catch with user-friendly messages
6. **Code Reusability**: Shared widgets and utilities

---

## Future Enhancement Opportunities

Based on the codebase structure, potential enhancements include:

1. **Push Notifications**: Real-time alerts for urgent blood requests
2. **Chat System**: Direct messaging between donors and hospitals
3. **Blood Donation Badges**: Gamification for regular donors
4. **Analytics Dashboard**: Advanced reporting for admins
5. **Multi-language Support**: Internationalization (i18n)
6. **Offline Mode**: Local data caching with sync
7. **QR Code Scanning**: Quick donor verification
8. **API Integration**: Connect with blood bank networks

---

## Getting Started

### Prerequisites
- Flutter SDK (>=3.8.1)
- Firebase project with Authentication and Firestore enabled
- Platform-specific development tools (Xcode, Android Studio, etc.)

### Setup
1. Clone the repository
2. Run `flutter pub get` to install dependencies
3. Configure Firebase (`firebase_options.dart`)
4. Add `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
5. Run `flutter run` to launch the app

### Test Data
Use the Data Seeder screen (admin only) to populate the database with sample donors, hospitals, requests, and campaigns.

---

## Key Files to Start With

For developers new to the codebase:

1. **`main.dart`** - Application entry point and routing
2. **`auth_wrapper.dart`** - Authentication flow
3. **`database_service.dart`** - Database operations
4. **`user.dart`** - Core data models
5. **`auth_controller.dart`** - Authentication logic
6. **`donor_home_screen.dart`** - Example feature implementation

---

## Documentation Files

- **`README.md`** - Project overview
- **`FIREBASE_DEBUG_STEPS.md`** - Firebase debugging guide
- **`FIREBASE_FIX_INSTRUCTIONS.md`** - Firebase issue resolution
- **`LOGIN_IMPROVEMENTS.md`** - Login feature enhancements
- **`MULTI_ROLE_IMPLEMENTATION.md`** - Multi-role system documentation

---

## License & Contact

This is a private project (`publish_to: 'none'` in pubspec.yaml).

---

*Last Updated: November 18, 2025*
