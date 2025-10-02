Offline Expense Tracker
A simple, offline-first, and privacy-focused expense tracker designed for family use. The application allows up to three users to manage their expenses locally on their devices and sync data with each other over a local WiFi network without needing an internet connection.

✨ Key Features
Offline-First: All data is stored locally on your device using SQLite. The app works perfectly without an internet connection.

3-User System: Designed for a small group (e.g., a family), with separate tracking for "Person 1", "Person 2", and "Person 3".

Local LAN Sync: Devices on the same WiFi network can discover each other and perform a two-way sync to share and update expense data.

SMS Auto-Entry (Android Only): Optionally, the app can request permission to read bank SMS messages to automatically suggest new expense entries.

Manual Backup & Restore: Easily export your entire database to a JSON file for backup or to share manually with other users.

Charts & Analytics: Visualize your monthly income and expenses with a simple and clear bar chart. Filter data by user or by year.

Clean & Modern UI: A user-friendly and colorful interface that is easy for anyone to use.

100% Free & Private: No ads, no cloud servers, no data collection. Your financial data stays with you.

🚀 Getting Started
To get a local copy up and running, follow these simple steps.

Prerequisites
You must have the Flutter SDK installed on your machine. For installation instructions, see the official Flutter documentation.

Installation & Running
Clone the repository (or download the project files):

git clone https://github.com/shubhashishmohanta497022/expense_tracker.git

Navigate to the project directory:

cd expense-tracker

Install the dependencies:

flutter pub get

Run the application:

flutter run

🔄 How to Test LAN Sync
The LAN sync is the core feature for multi-device use. To test it:

Connect two or more phones to the same WiFi network.

Build and run the app on each device.

On each device, select a different user (e.g., Person 1 on the first phone, Person 2 on the second).

Navigate to Settings -> LAN Sync on each device.

Tap "Scan for Devices". The other phone(s) should appear in the list.

Tap the "Sync" button next to a discovered device to initiate a two-way data merge.