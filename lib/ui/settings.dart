import 'package:expense_tracker/ui/lan_sync.dart';
import 'package:flutter/material.dart';
import 'package:expense_tracker/services/sms_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io' show Platform;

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
    // In a real app, you would load this setting from a persistent storage.
    // For now, we'll just initialize it as false.
    _checkSmsPermission();
  }

  Future<void> _checkSmsPermission() async {
    if (Platform.isAndroid) {
      var status = await Permission.sms.status;
      setState(() {
        _isSmsSyncEnabled = status.isGranted;
      });
    }
  }

  Future<void> _toggleSmsSync(bool value) async {
    if (Platform.isAndroid) {
      if (value) {
        var status = await Permission.sms.request();
        if (status.isGranted) {
          setState(() => _isSmsSyncEnabled = true);
          _smsService.startListening(widget.userId);
        } else {
          _showPermissionDeniedDialog();
        }
      } else {
        setState(() => _isSmsSyncEnabled = false);
        _smsService.stopListening();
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
        children: [
          ListTile(
            leading: const Icon(Icons.sync_outlined),
            title: const Text('LAN Sync'),
            subtitle: const Text('Sync expenses with other devices on your WiFi.'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => LanSyncScreen(userId: widget.userId)),
              );
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('SMS Auto-Sync'),
            subtitle: const Text('Automatically detect expenses from bank SMS (Android only).'),
            value: _isSmsSyncEnabled,
            onChanged: _toggleSmsSync,
            secondary: const Icon(Icons.sms_outlined),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.perm_device_info_outlined),
            title: Text('Device ID'),
            subtitle: Text('Unique ID for this device on the network.'),
            // In a real app, you would display the actual device ID from the sync service
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('App Version'),
            subtitle: Text('1.0.0'),
          ),
        ],
      ),
    );
  }
}


