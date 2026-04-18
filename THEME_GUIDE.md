# DonorLink Theme System

## How to Switch Between Themes

The app now supports two color schemes:

### 1. **Original Theme** (Blue and Red)
- Primary: Bright Red (#E53935)
- Secondary: Blue (#1976D2)
- Background: Light Grey (#F5F5F5)

### 2. **Blood Theme** (Deep Red Tones) ✨ **CURRENTLY ACTIVE**
- Primary: Deep Blood Red (#C62828)
- Secondary: Dark Red (#8B0000)
- Accent: Light Coral (#FF6B6B)
- Background: Light Rose/Cream (#FFF5F5)
- More medical/blood bank aesthetic

## To Switch Themes:

1. Open `lib/core/app_theme.dart`
2. Find line 6: `static const bool useBloodTheme = true;`
3. Change to:
   - `true` → Blood-themed design (medical/blood bank colors)
   - `false` → Original design (blue and red)
4. Save and hot reload the app

## Theme Features:

- **Centralized Management**: All colors are managed from one place
- **Easy Toggle**: Single boolean flag to switch entire app theme
- **Consistent**: All screens automatically use the selected theme
- **Reversible**: No need to manually change colors back if you don't like the new theme

## Color Meanings in Blood Theme:

- **Deep Red**: Primary actions, headers, important elements
- **Dark Red**: Secondary elements, accents on white backgrounds
- **Light Coral**: Hover states, selected items, active indicators
- **Light Rose Background**: Warm, medical-friendly background
- **Medical Green**: Success states (donations completed, approvals)
- **Warm Orange**: Warning states (expiring inventory, pending items)

## Files Modified:

- `lib/core/app_theme.dart` - Theme configuration (NEW)
- `lib/core/constants.dart` - Updated to use theme system
- `lib/main.dart` - Added theme documentation comment

All other files remain unchanged and will automatically reflect the selected theme!
