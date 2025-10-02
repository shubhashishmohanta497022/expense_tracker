import 'package:flutter/material.dart';
import 'package:expense_tracker/services/sync_service.dart';

class LanSyncScreen extends StatefulWidget {
  final int userId;

  const LanSyncScreen({super.key, required this.userId});

  @override
  State<LanSyncScreen> createState() => _LanSyncScreenState();
}

class _LanSyncScreenState extends State<LanSyncScreen> {
  final SyncService _syncService = SyncService();
  List<String> _discoveredPeers = [];
  bool _isScanning = false;
  String? _localIp;

  @override
  void initState() {
    super.initState();
    _startServer();
    _getLocalIp();
  }

  void _startServer() async {
    await _syncService.startServer(widget.userId);
  }

  void _getLocalIp() async {
    final ip = await _syncService.getLocalIp();
    if(mounted) setState(() => _localIp = ip);
  }

  @override
  void dispose() {
    _syncService.stopServer();
    super.dispose();
  }

  Future<void> _scanAndSync() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _discoveredPeers = [];
    });

    _showSnackbar('Scanning for devices on the network...');

    final peers = await _syncService.discoverPeers();

    if (peers.isEmpty) {
      _showSnackbar('No other devices found.', isError: true);
    } else {
      _showSnackbar('${peers.length} device(s) found. Starting sync...');
      await _syncService.syncWithPeers(peers, widget.userId);
      _showSnackbar('Sync complete!');
    }

    if(mounted) {
      setState(() {
        _isScanning = false;
        _discoveredPeers = peers;
      });
    }
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('LAN Sync'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoCard(),
            const SizedBox(height: 24),
            _buildDiscoveryCard(),
            const SizedBox(height: 24),
            _buildManualConnectionCard(),
            const SizedBox(height: 24),
            _buildInstructionsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.blue.withAlpha(25), // Correct way to set opacity
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.wifi_tethering, color: Colors.blue),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Local WiFi Sync', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Your IP: ${_localIp ?? "Loading..."}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoveryCard() {
    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withAlpha(26), // Correct way to set opacity
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Discover Devices', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _scanAndSync,
              icon: _isScanning
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.radar_outlined),
              label: Text(_isScanning ? 'Scanning...' : 'Scan for Devices'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            if (_discoveredPeers.isNotEmpty && !_isScanning)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Found Devices:', style: TextStyle(fontWeight: FontWeight.bold)),
                  ..._discoveredPeers.map((peer) => Text(peer)).toList()
                ],
              )
          ],
        ),
      ),
    );
  }

  Widget _buildManualConnectionCard() {
    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withAlpha(26), // Correct way to set opacity
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: const Padding(
        padding: EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Manual Connection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('If automatic discovery does not work, enter the device IP manually.', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Device IP Address (e.g., 192.168.1.5)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: null, // Placeholder
              child: Text('Add Device'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return const Card(
      elevation: 0,
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How LAN Sync Works', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 12),
            Text('1. All devices must be on the same WiFi network.'),
            SizedBox(height: 8),
            Text('2. Each device needs to have this app open.'),
            SizedBox(height: 8),
            Text('3. Tap "Scan for Devices" on one device to find and sync with others.'),
            SizedBox(height: 8),
            Text('4. The app uses mDNS for discovery. If your network blocks it, use the manual IP connection.'),
          ],
        ),
      ),
    );
  }
}

