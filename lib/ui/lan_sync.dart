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
  String? _localIp;
  bool _isServerRunning = false;
  bool _isScanning = false;
  List<String> _foundPeers = [];
  String _statusMessage = 'Server is stopped. Start server to be discoverable.';

  @override
  void initState() {
    super.initState();
    _fetchLocalIp();
  }

  @override
  void dispose() {
    _syncService.stopServer();
    super.dispose();
  }

  void _fetchLocalIp() async {
    final ip = await _syncService.getLocalIp();
    setState(() {
      _localIp = ip;
    });
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleServer() async {
    if (_isServerRunning) {
      _syncService.stopServer();
      setState(() {
        _isServerRunning = false;
        _statusMessage = 'Server is stopped.';
      });
      _showSnackbar('Server stopped.');
    } else {
      await _syncService.startServer(widget.userId);
      setState(() {
        _isServerRunning = true;
        _statusMessage = 'Server is running. This device is now discoverable.';
      });
      _showSnackbar('Server started and is discoverable on the network.');
    }
  }

  Future<void> _scanAndSync() async {
    if (!_isServerRunning) {
      _showSnackbar('Please start the server first to enable syncing.');
      return;
    }

    setState(() {
      _isScanning = true;
      _statusMessage = 'Scanning for other devices...';
      _foundPeers.clear();
    });

    final peers = await _syncService.discoverPeers();

    if (peers.isEmpty) {
      _statusMessage = 'No other devices found on the network.';
    } else {
      _statusMessage = 'Found ${peers.length} device(s). Syncing...';
      setState(() => _foundPeers = peers);
      await _syncService.syncWithPeers(peers, widget.userId);
      _statusMessage = 'Sync complete with ${peers.length} device(s).';
    }

    setState(() {
      _isScanning = false;
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LAN Sync'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusCard(),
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

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.wifi, color: Colors.blue),
              title: const Text('Local WiFi IP'),
              subtitle: Text(_localIp ?? 'Not connected to WiFi'),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Broadcast on LAN'),
              subtitle: const Text('Make this device discoverable'),
              value: _isServerRunning,
              onChanged: (value) => _toggleServer(),
            ),
            const SizedBox(height: 8),
            Text(_statusMessage, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoveryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Discover Devices', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _scanAndSync,
              icon: _isScanning ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search),
              label: Text(_isScanning ? 'Scanning...' : 'Scan for Devices'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            if (_foundPeers.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Found Devices:', style: TextStyle(fontWeight: FontWeight.bold)),
              ..._foundPeers.map((peer) => ListTile(title: Text(peer))),
            ]
          ],
        ),
      ),
    );
  }
  Widget _buildManualConnectionCard() {
    // This is a placeholder for future implementation
    return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Manual Connection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('If a device is not found, enter its IP address below.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Device IP Address (e.g. 192.168.1.5)',
                ),
              ),
              const SizedBox(height: 8),
              Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(onPressed: (){
                    _showSnackbar('Manual connection not implemented yet.');
                  }, child: const Text('Add Device')))
            ],
          ),
        )
    );
  }

  Widget _buildInstructionsCard() {
    return const Card(
      color: Color(0xFFFFFBE6), // Light yellow
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How LAN Sync Works:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('1. All devices must be on the same WiFi network.'),
            SizedBox(height: 4),
            Text('2. Each device must have this app open.'),
            SizedBox(height: 4),
            Text('3. Turn on "Broadcast on LAN" on all devices.'),
            SizedBox(height: 4),
            Text('4. Tap "Scan for Devices" on one device to find and sync with others.'),
          ],
        ),
      ),
    );
  }
}


