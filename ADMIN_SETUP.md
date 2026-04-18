# Admin Account Setup

This document explains how to set up and use the admin account in DonorLink.

## Admin Credentials

The admin account uses hardcoded credentials as per the requirements:

- **Email**: `admin@gmail.com`
- **Password**: `admin123`

**Note**: Only one admin account exists in the system.

## Setup Methods

### Method 1: Using the App Setup Screen (Recommended)

1. Run the DonorLink app
2. Navigate to the Admin Setup Screen by going to the URL route: `/admin-setup`
3. Click **"Create Admin Account"** button
4. The app will create the Firebase Authentication account and Firestore document automatically
5. You can verify the setup by clicking **"Verify Admin Account"**

### Method 2: Via Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your DonorLink project
3. Navigate to **Authentication** > **Users**
4. Click **"Add user"** button
5. Enter the admin credentials:
   - Email: `admin@gmail.com`
   - Password: `admin123`
6. Click **"Add user"**
7. The Firestore user document will be automatically created on first login through the app

### Method 3: Automatic Creation on First Login

The admin account will be automatically created when you:
1. Open the login screen
2. Select **"Admin"** role from the dropdown
3. Enter email: `admin@gmail.com`
4. Enter password: `admin123`
5. Click **Login**

If the account doesn't exist in Firebase Auth, you'll need to create it using Method 1 or 2 first.

## Login Process

To log in as admin:

1. Open the DonorLink app
2. Navigate to the login screen
3. Select **"Admin"** from the role dropdown (required)
4. Enter email: `admin@gmail.com`
5. Enter password: `admin123`
6. Click **Login**

### Security Features

- Admin login validates credentials against the hardcoded values
- Only `admin@gmail.com` with password `admin123` can access admin role
- Attempting to login as admin with incorrect credentials will be rejected
- The Firestore document is automatically created/updated with admin role

## Admin Functionality

Once logged in as admin, you can access:

- **Admin Dashboard**: Overview of system statistics
- **Donor Management**: View and manage all donors
- **Hospital Management**: View and manage all hospitals
- **Blood Request Management**: Monitor and manage blood requests
- **Campaign Management**: Oversee blood donation campaigns

## Troubleshooting

### "Invalid admin credentials" error
- Ensure you're using exactly: `admin@gmail.com` / `admin123`
- Check that "Admin" role is selected in the dropdown

### "User not found" error
- The Firebase Auth account doesn't exist yet
- Use Method 1 or 2 above to create the account

### Firestore permission errors
- Check that Firestore security rules allow admin operations
- Verify the admin user document exists in `/users/{uid}` collection

## Security Considerations

⚠️ **Important**: In a production environment, you should:
- Change the admin password from the default `admin123`
- Implement proper admin user management
- Add multi-factor authentication
- Use environment variables for credentials
- Implement role-based access control (RBAC)
- Add audit logging for admin actions

This hardcoded approach is only suitable for development/demo purposes.

## File Locations

- Admin setup utility: `lib/features/admin/setup_admin.dart`
- Admin setup screen: `lib/features/admin/views/admin_setup_screen.dart`
- Login validation: `lib/features/auth/views/login_screen.dart`
- Admin home screen: `lib/features/admin/views/admin_home_screen.dart`
