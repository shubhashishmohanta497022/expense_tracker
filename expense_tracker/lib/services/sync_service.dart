import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';

class SyncService {
  HttpServer? _server;
  final int _port = 8080;
  final String _deviceId = 'device-${DateTime.now().millisecondsSinceEpoch}';
  int _currentUserId = 1;

  final _router = Router()
    ..get('/ping', _pingHandler)
    ..get('/sync_data', _syncDataHandler)
    ..post('/receive_data', _receiveDataHandler);

  static Response _pingHandler(Request request) {
    return Response.ok(jsonEncode({'ok': true, 'device_id': SyncService()._deviceId}),
        headers: {'Content-Type': 'application/json'});
  }

  static Future<Response> _syncDataHandler(Request request) async {
    final expenses = await DbService.instance.getAllExpenses();
    final payload = {
      'device_id': SyncService()._deviceId,
      'user_id': SyncService()._currentUserId,
      'expenses': expenses.map((e) => e.toMap()).toList(),
    };
    return Response.ok(jsonEncode(payload),
        headers: {'Content-Type': 'application/json'});
  }

  static Future<Response> _receiveDataHandler(Request request) async {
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

  Future<void> startServer(int userId) async {
    _currentUserId = userId;
    if (_server != null) {
      print("Server already running.");
      return;
    }
    try {
      final ip = await NetworkInfo().getWifiIP();
      if (ip != null) {
        _server = await shelf_io.serve(_router, ip, _port);
        print('Server running on http://${_server?.address.host}:${_server?.port}');
        _advertiseService();
      } else {
        print("Could not get WiFi IP. Server not started. Make sure you are connected to WiFi.");
      }
    } catch (e) {
      print("Error starting server: $e");
    }
  }

  Future<void> stopServer() async {
    await _server?.close(force: true);
    _server = null;
    print("Server stopped.");
  }

  void _advertiseService() async {
    // This is a placeholder for mDNS advertisement.
    // The multicast_dns package is more for discovery.
    // For advertising, a native solution or a different package might be needed.
    // For this example, we rely on discovery.
    print("Advertising service on the network (simulation).");
  }

  Future<List<String>> discoverPeers() async {
    const String name = '_expensetracker._tcp.local';
    final MDnsClient client = MDnsClient();
    await client.start();

    final Set<String> peerIps = {};

    await for (final PtrResourceRecord ptr in client.lookup<PtrResourceRecord>(
        ResourceRecordQuery.serverPointer(name))) {
      await for (final SrvResourceRecord srv in client.lookup<SrvResourceRecord>(
          ResourceRecordQuery.service(ptr.domainName))) {
        await for (final IPAddressResourceRecord ip
        in client.lookup<IPAddressResourceRecord>(
            ResourceRecordQuery.addressIPv4(srv.target))) {
          if (!ip.address.isLoopback) {
            peerIps.add("${ip.address.address}:$_port");
          }
        }
      }
    }
    client.stop();
    return peerIps.toList();
  }

  Future<void> syncWithPeers() async {
    final peers = await discoverPeers();
    if (peers.isEmpty) {
      print("No peers found.");
      return;
    }

    for (final peerAddress in peers) {
      try {
        // 1. Get remote data
        final response = await http.get(Uri.parse('http://$peerAddress/sync_data'));
        if(response.statusCode == 200) {
          final remoteData = jsonDecode(response.body);
          final List<dynamic> remoteExpenseList = remoteData['expenses'];
          final remoteExpenses = remoteExpenseList.map((data) => Expense.fromMap(data)).toList();
          await DbService.instance.mergeExpenses(remoteExpenses);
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
      } catch (e) {
        print("Failed to sync with $peerAddress: $e");
      }
    }
  }
}

