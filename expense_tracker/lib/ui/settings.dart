import 'package:flutter/material.dart';
import 'package:expense_tracker/services/sms_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io' show Platform;

// Assuming a new LAN Sync screen will be created
// import 'package:expense_tracker/ui/lan_sync.dart';

class SettingsScreen extends StatefulWidget {
  final int userId;

  const SettingsScreen({super.key, required this.userId});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SmsService _smsService = SmsService();
  bool _isSmsSyncEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkSmsPermission();
  }

  Future<void> _checkSmsPermission() async {
    if (Platform.isAndroid) {
      var status = await Permission.sms.status;
      if(mounted) {
        setState(() {
          _isSmsSyncEnabled = status.isGranted;
        });
      }
    }
  }

  Future<void> _toggleSmsSync(bool value) async {
    if (Platform.isAndroid) {
      if (value) {
        var status = await Permission.sms.request();
        if (status.isGranted) {
          if(mounted) setState(() => _isSmsSyncEnabled = true);
          _smsService.startListening(widget.userId); // Pass userId here
        } else {
          _showPermissionDeniedDialog();
        }
      } else {
        if(mounted) setState(() => _isSmsSyncEnabled = false);
        _smsService.stopListening(); // This method now exists
      }
    } else {
      _showIosInfoDialog();
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Denied'),
        content: const Text('SMS permission is required to automatically read bank transactions. Please enable it in your phone settings.'),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          )
        ],
      ),
    );
  }

  void _showIosInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Feature Not Available'),
        content: const Text('Due to iOS security policies, apps cannot read SMS messages automatically. Please use the manual copy-paste method to add expenses from SMS.'),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(8.0),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.sync_alt_outlined),
              title: const Text('LAN Sync'),
              subtitle: const Text('Sync expenses with other devices on your WiFi.'),
              onTap: () {
                // This is where you would navigate to the new LAN Sync screen
                // Navigator.of(context).push(MaterialPageRoute(builder: (_) => LanSyncScreen()));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('LAN Sync screen not yet implemented.'))
                );
              },
            ),
          ),
          Card(
            child: SwitchListTile(
              title: const Text('SMS Auto-Sync'),
              subtitle: const Text('Detect expenses from SMS (Android only).'),
              value: _isSmsSyncEnabled,
              onChanged: _toggleSmsSync,
              secondary: const Icon(Icons.sms_outlined),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.perm_device_info_outlined),
            title: const Text('Device ID'),
            subtitle: const Text('c4dc1890-3a22-4bbe-b696-940fe8278b01'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('App Version'),
            subtitle: const Text('1.0.0'),
          ),
        ],
      ),
    );
  }
}

