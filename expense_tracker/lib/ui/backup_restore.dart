import 'package:flutter/material.dart';
import 'package:expense_tracker/services/export_import_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final ExportImportService _exportImportService = ExportImportService();
  bool _isLoading = false;

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _exportData() async {
    setState(() => _isLoading = true);
    final path = await _exportImportService.exportAllData();
    setState(() => _isLoading = false);
    if (path != null) {
      _showSnackbar('Backup successfully created at: $path');
    } else {
      _showSnackbar('Backup failed.', isError: true);
    }
  }

  Future<void> _importData(bool merge) async {
    // A confirmation dialog before destructive actions
    if (!merge) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore from Backup'),
          content: const Text('This will ERASE all current data and replace it with the backup. Are you sure you want to continue?'),
          actions: [
            TextButton(child: const Text('Cancel'), onPressed: () => Navigator.pop(context, false)),
            TextButton(
              child: const Text('Overwrite', style: TextStyle(color: Colors.red)),
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() => _isLoading = true);
    bool success = merge ? await _exportImportService.importData() : await _exportImportService.restoreFromBackup();
    setState(() => _isLoading = false);

    if (success) {
      _showSnackbar('Data restored successfully!');
    } else {
      _showSnackbar('Restore failed. Please check the file.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildDeviceIdCard(),
            const SizedBox(height: 24),
            _buildExportCard(),
            const SizedBox(height: 24),
            _buildImportCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceIdCard() {
    // In a real app, this ID would be fetched from a service.
    const deviceId = 'c4dc1890-3a22-4bbe-b696-940fe8278b01';
    return Card(
      elevation: 0,
      color: Colors.blue.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(Icons.perm_device_info_outlined, color: Colors.blue),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Device ID', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(deviceId, style: TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildExportCard() {
    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.cloud_upload_outlined, color: Colors.blue, size: 32),
              title: Text('Export / Backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            const Text('• Export my expenses only (Person 1)'),
            const SizedBox(height: 8),
            const Text('• Export all users (Full backup)'),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _exportData,
              icon: const Icon(Icons.download_for_offline_outlined),
              label: const Text('Download Backup JSON'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Share this file via WhatsApp, Bluetooth, or email to sync with other devices manually.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportCard() {
    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.cloud_download_outlined, color: Colors.green, size: 32),
              title: Text('Import / Restore', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            const Text('• Merge with existing data (recommended)'),
            const SizedBox(height: 8),
            const Text('• Replace all data (destructive)'),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _importData(true), // Merge
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('Select Backup File'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Merging will keep newer entries based on last_updated timestamp. Replacing will delete all existing data first.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

