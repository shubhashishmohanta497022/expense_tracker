import 'dart:async'; // <-- Fixes Completer and StreamSubscription errors
import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:nsd/nsd.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';

class SyncService {
  HttpServer? _server;
  Registration? _registration;
  Discovery? _discovery;

  final int _port = 8080;
  final String _deviceId = 'device-${DateTime.now().millisecondsSinceEpoch}';
  int _currentUserId = 1;

  late final Router _router;

  SyncService() {
    _router = Router()
      ..get('/ping', _pingHandler)
      ..get('/sync_data', _syncDataHandler)
      ..post('/receive_data', _receiveDataHandler);
  }

  // --- HTTP Handlers ---
  Response _pingHandler(Request request) {
    return Response.ok(jsonEncode({'ok': true, 'device_id': _deviceId}),
        headers: {'Content-Type': 'application/json'});
  }

  Future<Response> _syncDataHandler(Request request) async {
    final expenses = await DbService.instance.getAllExpenses();
    final payload = {
      'device_id': _deviceId,
      'user_id': _currentUserId,
      'expenses': expenses.map((e) => e.toMap()).toList(),
    };
    return Response.ok(jsonEncode(payload),
        headers: {'Content-Type': 'application/json'});
  }

  Future<Response> _receiveDataHandler(Request request) async {
    try {
      final payload = await request.readAsString();
      final decoded = jsonDecode(payload);
      final List<dynamic> expenseList = decoded['expenses'];
      final remoteExpenses = expenseList.map((e) => Expense.fromMap(e)).toList();
      await DbService.instance.mergeExpenses(remoteExpenses);
      return Response.ok(jsonEncode({'status': 'merged'}),
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(body: 'Error processing data: $e');
    }
  }

  // --- Server & Discovery Lifecycle ---
  Future<void> startServer(int userId) async {
    _currentUserId = userId;
    if (_server != null) {
      print("Server already running.");
      return;
    }
    try {
      final ip = await NetworkInfo().getWifiIP();
      if (ip != null) {
        _server = await shelf_io.serve(_router.call, ip, _port);
        print('Server running on http://${_server?.address.host}:${_server?.port}');

        // Advertise service using nsd
        const String serviceType = '_expensetracker._tcp';
        final service = Service(
          name: 'ExpenseTracker-${_deviceId.substring(0, 6)}',
          type: serviceType,
          port: _port,
          host: ip,
        );
        _registration = await register(service);
        print("Service advertised on the network.");

      } else {
        print("Could not get WiFi IP. Server not started. Make sure you are connected to WiFi.");
      }
    } catch (e) {
      print("Error starting server: $e");
    }
  }

  Future<void> stopServer() async {
    if (_registration != null) {
      await unregister(_registration!);
      _registration = null;
    }
    await _server?.close(force: true);
    _server = null;
    print("Server and advertisement stopped.");
  }

  Future<List<String>> discoverPeers() async {
    final Set<String> peerAddresses = {};
    const String serviceType = '_expensetracker._tcp';

    try {
      _discovery = await startDiscovery(serviceType);
      print('Discovery started...');

      final Completer<void> completer = Completer();
      final StreamSubscription subscription = _discovery!.services.listen((service) {
        if (service.name != null && service.name!.contains('ExpenseTracker')) {
          if (service.host != null) {
            peerAddresses.add('${service.host}:${service.port}');
            print('Discovered peer: ${service.host}:${service.port}');
          }
        }
      });

      // Let discovery run for 3 seconds to find peers
      Future.delayed(const Duration(seconds: 3)).then((_) {
        subscription.cancel();
        if (!completer.isCompleted) completer.complete();
      });

      await completer.future;
      await stopDiscovery(_discovery!);
      _discovery = null;
      print("Discovery finished. Peers found: $peerAddresses");

    } catch (e) {
      print("Error discovering peers: $e");
      if (_discovery != null) {
        await stopDiscovery(_discovery!);
      }
    }

    return peerAddresses.toList();
  }

  Future<void> syncWithPeers() async {
    print("Starting sync with peers...");
    final peers = await discoverPeers();
    if (peers.isEmpty) {
      print("No peers found.");
      return;
    }

    for (final peerAddress in peers) {
      // Avoid syncing with self if server is running on the same device
      if (_server != null && peerAddress.contains(_server!.address.host)) {
        continue;
      }
      try {
        // 1. Get remote data
        final response = await http.get(Uri.parse('http://$peerAddress/sync_data'));
        if(response.statusCode == 200) {
          final remoteData = jsonDecode(response.body);
          final List<dynamic> remoteExpenseList = remoteData['expenses'];
          final remoteExpenses = remoteExpenseList.map((data) => Expense.fromMap(data)).toList();
          await DbService.instance.mergeExpenses(remoteExpenses);
          print("Successfully merged data from $peerAddress");
        }

        // 2. Send our data
        final ourExpenses = await DbService.instance.getAllExpenses();
        final ourPayload = jsonEncode({
          'device_id': _deviceId,
          'user_id': _currentUserId,
          'expenses': ourExpenses.map((e) => e.toMap()).toList()
        });
        await http.post(
          Uri.parse('http://$peerAddress/receive_data'),
          headers: {'Content-Type': 'application/json'},
          body: ourPayload,
        );
        print("Successfully sent data to $peerAddress");
      } catch (e) {
        print("Failed to sync with $peerAddress: $e");
      }
    }
    print("Sync process finished.");
  }
}