# SilvaHub - Shared Calendar & Finance Tracker

A SwiftUI iOS app combining TimeTree-like calendar features with family finance tracking.

## Features

### 📅 Calendar
- **Shared Family Calendar** - All family members see the same events
- **Event Categories** - Work, Personal, Family, Kids, Health, Appointments, Holidays
- **Event Details** - Title, description, location, attendees, notes
- **All-Day & Timed Events** - Flexible scheduling
- **Recurring Events** - Daily, weekly, monthly, yearly repeats
- **Reminders** - Customizable notifications (5 min to 1 day before)
- **Event Comments** - Family members can comment on events
- **Color-Coded** - Visual categorization
- **Monthly View** - Easy navigation

### 💰 Finance
- **Income & Expense Tracking** - Record all family transactions
- **Categories** - 14 expense categories, 7 income categories
- **Budget Management** - Set monthly budgets per category
- **Budget Alerts** - Visual warnings when approaching/over budget
- **Monthly Summaries** - See income, expenses, and balance
- **Category Breakdown** - Pie chart-style percentage views
- **Real-Time Sync** - All family members see updates instantly

### 👨‍👩‍👧‍👦 Family Management
- **Create Family** - Set up your family group
- **Invite System** - 6-digit invite codes to add members
- **Member Profiles** - Color-coded avatars
- **4 Members** - Perfect for a family of 4

### 🔔 Notifications
- Event reminders
- Budget alerts
- New comment notifications

## Tech Stack

- **SwiftUI** - Modern iOS UI framework
- **Firebase Authentication** - Secure user login
- **Firestore** - Real-time cloud database
- **Firebase SDK** - Backend services
- **UserNotifications** - Local reminders

## Project Structure

```
SilvaHub/
├── SilvaHubApp.swift           # App entry point
├── ContentView.swift           # Main navigation
├── Models/
│   ├── User.swift              # User & Family models
│   ├── Event.swift             # Calendar event models
│   └── Finance.swift           # Transaction & Budget models
├── ViewModels/
│   ├── AuthViewModel.swift     # Authentication logic
│   ├── CalendarViewModel.swift # Calendar business logic
│   ├── FamilyViewModel.swift   # Family management logic
│   └── FinanceViewModel.swift  # Finance business logic
├── Views/
│   ├── Auth/
│   │   └── LoginView.swift     # Login & signup
│   ├── Calendar/
│   │   ├── CalendarView.swift       # Main calendar
│   │   ├── AddEventView.swift       # Create events
│   │   └── EventDetailView.swift    # Event details & comments
│   ├── Finance/
│   │   ├── FinanceView.swift        # Main finance view
│   │   ├── AddTransactionView.swift # Add income/expense
│   │   └── BudgetView.swift         # Budget management
│   └── Settings/
│       └── SettingsView.swift  # Settings & family setup
├── Services/
│   └── FirebaseService.swift   # Database operations
└── Utils/
    └── NotificationManager.swift # Push notifications
```

## Getting Started

1. Clone this repository
2. Open `SilvaHub.xcodeproj` in Xcode
3. Set up Firebase and add your `GoogleService-Info.plist`
4. Add Firebase SDK via Swift Package Manager
5. Run the app!

## Usage Guide

### First Time Setup

1. **Sign Up** - Create your account with email/password
2. **Create Family** - Go to Settings → Set Up Family → Create
3. **Share Invite Code** - Give the code to family members
4. **They Join** - Other members use the code to join your family

### Adding Calendar Events

1. Go to Calendar tab
2. Tap **+** button
3. Fill in details:
   - Title (required)
   - Description
   - Category
   - Date/time or all-day
   - Location (optional)
   - Recurring pattern
   - Reminder time
   - Attendees (family members)
   - Notes
4. Tap **Save**

### Tracking Finances

1. Go to Finance tab
2. Tap **+** → Add Transaction
3. Choose Income or Expense
4. Enter amount and details
5. Select category
6. Tap **Save**

### Setting Budgets

1. Finance tab → **+** → Set Budgets
2. Enter monthly limit for each category
3. Tap **Save**
4. View progress in Budget tab

## Security

- User authentication required
- Firestore security rules ensure users only access their family's data
- Email/password authentication
- All data encrypted in transit

## Firestore Collections

```
users/
  - id (auto)
  - email
  - name
  - familyId
  - profileColor
  - createdAt

families/
  - id (auto)
  - name
  - memberIds[]
  - inviteCode
  - createdBy
  - createdAt

events/
  - id (auto)
  - title
  - description
  - startDate
  - endDate
  - category
  - familyId
  - attendeeIds[]
  - recurrence
  - reminderMinutes
  - location
  - notes

eventComments/
  - id (auto)
  - eventId
  - userId
  - comment
  - createdAt

transactions/
  - id (auto)
  - familyId
  - type (income/expense)
  - amount
  - category
  - description
  - date
  - createdBy

budgets/
  - id (auto)
  - familyId
  - category
  - monthlyLimit
  - month
  - year
```

## Requirements

- iOS 16.0+
- Xcode 15.0+
- Swift 5.9+
- Active internet connection
- Firebase project

## Limitations

- No premium features needed (free Firebase tier works)
- Requires internet for real-time sync
- iOS only (no Android version)
- Maximum 4-5 family members recommended (can support more)

## Future Enhancement Ideas

- [ ] Photo attachments for events and transactions
- [ ] Receipt scanning with OCR
- [ ] Export data to CSV/PDF
- [ ] Dark mode customization
- [ ] Widgets for iOS home screen
- [ ] Apple Watch app
- [ ] Shared shopping lists
- [ ] Bill splitting calculator
- [ ] Savings goals tracker
- [ ] Financial reports and charts

## License

This project is created for personal use. Feel free to modify and use for your family.

## Credits

Built with SwiftUI and Firebase
Inspired by TimeTree calendar app
