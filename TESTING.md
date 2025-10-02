Expense Tracker - Testing Plan & QA Checklist
This document outlines the manual testing steps to ensure the application meets all functional and non-functional requirements.

1. Core Functionality (Single Device)
   [ ] User Selection:

[ ] App opens to the User Selection screen.

[ ] Tapping "Person 1" navigates to the Home Screen for Person 1.

[ ] Tapping "Person 2" navigates to the Home Screen for Person 2.

[ ] Tapping "Person 3" navigates to the Home Screen for Person 3.

[ ] Add Expense:

[ ] Tap the Floating Action Button (+) on the Home Screen.

[ ] Enter an amount (e.g., 500.00).

[ ] Select 'Debit'.

[ ] Enter a description (e.g., "Groceries").

[ ] Select a date and time.

[ ] Tap "Add Expense".

[ ] Verify: The new expense appears correctly on the Home Screen.

[ ] Add Income (Credit):

[ ] Tap the FAB (+).

[ ] Enter an amount (e.g., 1000.00).

[ ] Select 'Credit'.

[ ] Enter a description (e.g., "Salary").

[ ] Tap "Add Expense".

[ ] Verify: The new income entry appears correctly with a '+' sign.

[ ] Edit Expense:

[ ] Tap on an existing expense in the list.

[ ] The "Edit Expense" screen appears with pre-filled data.

[ ] Change the amount and description.

[ ] Tap "Update Expense".

[ ] Verify: The expense is updated on the Home Screen.

[ ] Delete Expense:

[ ] Tap on an existing expense.

[ ] On the "Edit Expense" screen, tap the delete (trash can) icon.

[ ] A confirmation dialog appears.

[ ] Tap "Delete".

[ ] Verify: The expense is removed from the Home Screen.

[ ] Home Screen Summary:

[ ] Verify: The "This Month" summary card correctly calculates and displays the total credit, debit, and net balance for the current month.

2. Backup & Restore (Manual Sync)
   [ ] Full Backup (Export):

[ ] Navigate to the "Backup & Restore" screen.

[ ] Tap "Download Backup JSON".

[ ] Verify: A JSON file is saved to the device's downloads folder. The file should contain all expenses for all users.

[ ] Full Restore (Overwrite):

[ ] On a second device (or after deleting some local data), navigate to "Backup & Restore".

[ ] Tap "Select Backup File to Overwrite".

[ ] Select the previously exported JSON file.

[ ] A warning dialog about deleting data appears. Confirm it.

[ ] Verify: All local data is replaced with the data from the backup file.

[ ] Import (Merge):

[ ] Add a new, unique expense on Device B.

[ ] On Device B, navigate to "Backup & Restore" and select "Select Backup File to Merge".

[ ] Select the JSON file exported from Device A.

[ ] Verify: The data from Device A is added to Device B without deleting the new expense created on Device B.

[ ] Verify: If an expense exists on both, the one with the newer last_updated timestamp is kept.

3. LAN Sync (Automatic)
   Setup: Requires 2 or 3 devices on the same WiFi network with the app running.

[ ] Device Discovery:

[ ] On each device, navigate to the "LAN Sync" screen (via Settings).

[ ] On each device, tap "Scan for Devices".

[ ] Verify: Each device discovers and lists the other devices on the network.

[ ] Two-Way Sync:

[ ] Device A: Add an expense "Test A".

[ ] Device B: Add an expense "Test B".

[ ] On Device A, tap the "Sync" button next to Device B in the discovered list.

[ ] Verify: Expense "Test B" appears on Device A.

[ ] Verify: Expense "Test A" appears on Device B.

[ ] Conflict Resolution Test:

[ ] Sync both devices so they have the same data.

[ ] On Device A, edit an expense amount to 100.

[ ] On Device B, edit the same expense amount to 200.

[ ] Perform a sync.

[ ] Verify: Both devices should now show the amount as 200 (since it was the last update).

4. Charts & Analytics
   [ ] Data Display:

[ ] Navigate to the "Charts & Analytics" screen.

[ ] Verify: The chart shows correct credit (green) and debit (red) bars for each month.

[ ] Verify: The summary cards for "Total Credit", "Total Debit", and "Net Balance" are accurate for the selected filters.

[ ] Filtering:

[ ] Use the dropdown to filter by "Person 2".

[ ] Verify: The chart and summaries only show data for Person 2.

[ ] Use the dropdown to change the year.

[ ] Verify: The chart and summaries update to show data for the selected year.

5. SMS Auto-Update (Android Only)
   [ ] Permission Flow:

[ ] Navigate to Settings.

[ ] Toggle "SMS Auto-Sync" to ON.

[ ] Verify: The app correctly prompts for SMS read permission.

[ ] Deny the permission. Verify: The toggle turns back off.

[ ] Grant the permission. Verify: The toggle stays on.

[ ] SMS Parsing:

[ ] With the listener active, send a test SMS to the device containing a phrase like You have spent Rs. 50.00.

[ ] Verify: The app correctly parses the amount and prompts the user to add a new debit transaction of 50.00. (Note: This may require a dialog to be implemented or will be added directly as per the code).