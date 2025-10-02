import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart' as shelf_router;
import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:expense_tracker/models/expense.dart';

class SyncService {
  HttpServer? _server;
  final MDnsClient _mdnsClient = MDnsClient();
  final int _port = 8080;
  final String _serviceName = '_expense-tracker._tcp';

  Future<String?> getLocalIp() async {
    return await NetworkInfo().getWifiIP();
  }

  Future<void> startServer(int currentUserId) async {
    if (_server != null) return;

    final router = shelf_router.Router()
      ..get('/ping', (Request request) {
        return Response.ok(jsonEncode({'ok': true, 'device_id': 'device-${Platform.localHostname}'}));
      })
      ..get('/sync_data', (Request request) async {
        final expenses = await DbService.instance.getAllExpenses();
        final payload = {
          'device_id': 'device-${Platform.localHostname}',
          'user_id': currentUserId,
          'expenses': expenses.map((e) => e.toJson()).toList(),
        };
        return Response.ok(jsonEncode(payload));
      })
      ..post('/receive_data', (Request request) async {
        final payloadString = await request.readAsString();
        final payload = jsonDecode(payloadString);
        final remoteExpenses = (payload['expenses'] as List).map((e) => Expense.fromJson(e)).toList();

        int updatedCount = 0;
        int insertedCount = 0;

        for (final remoteExpense in remoteExpenses) {
          final localExpense = await DbService.instance.getExpenseById(remoteExpense.id);
          if (localExpense == null) {
            await DbService.instance.insertExpense(remoteExpense);
            insertedCount++;
          } else if (remoteExpense.lastUpdated > localExpense.lastUpdated) {
            await DbService.instance.updateExpense(remoteExpense);
            updatedCount++;
          }
        }
        return Response.ok(jsonEncode({'status': 'merged', 'inserted': insertedCount, 'updated': updatedCount}));
      });

    try {
      _server = await shelf_io.serve(router, InternetAddress.anyIPv4, _port);
      await _advertiseService();
    } catch (e) {
      // Handle port in use error, etc.
    }
  }

  void stopServer() {
    _server?.close(force: true);
    _server = null;
    _mdnsClient.stop();
  }

  Future<void> _advertiseService() async {
    await _mdnsClient.start();
    final String hostName = (await getLocalIp()) ?? Platform.localHostname;

    // The service needs to be advertised by responding to queries for it.
    _mdnsClient.lookup<PtrResourceRecord>(ResourceRecordQuery.serverPointer(_serviceName)).listen((PtrResourceRecord ptr) {
      // This device is being discovered. Respond with our details.
    });
  }

  Future<List<String>> discoverPeers() async {
    final List<String> peerIps = [];
    // Use a new client for discovery to not interfere with advertising
    final MDnsClient discoveryClient = MDnsClient();
    await discoveryClient.start();

    await for (final PtrResourceRecord ptr in discoveryClient.lookup<PtrResourceRecord>(ResourceRecordQuery.serverPointer(_serviceName))) {
      await for (final SrvResourceRecord srv in discoveryClient.lookup<SrvResourceRecord>(ResourceRecordQuery.service(ptr.domainName))) {
        final String peerIp = srv.target;
        final localIp = await getLocalIp();
        if (peerIp != localIp && peerIp != '0.0.0.0') {
          peerIps.add('http://$peerIp:$_port');
        }
      }
    }
    discoveryClient.stop();
    return peerIps.toSet().toList(); // Return unique IPs
  }

  Future<void> syncWithPeers(List<String> peerIps, int currentUserId) async {
    final localExpenses = await DbService.instance.getAllExpenses();
    final ourPayload = jsonEncode({
      'device_id': 'device-${Platform.localHostname}',
      'user_id': currentUserId,
      'expenses': localExpenses.map((e) => e.toJson()).toList(),
    });

    for (final peerIp in peerIps) {
      try {
        // Get their data and merge it
        final response = await http.get(Uri.parse('$peerIp/sync_data')).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final remotePayload = jsonDecode(response.body);
          final remoteExpenses = (remotePayload['expenses'] as List).map((e) => Expense.fromJson(e)).toList();
          for (final remoteExpense in remoteExpenses) {
            final localExpense = await DbService.instance.getExpenseById(remoteExpense.id);
            if (localExpense == null) {
              await DbService.instance.insertExpense(remoteExpense);
            } else if (remoteExpense.lastUpdated > localExpense.lastUpdated) {
              await DbService.instance.updateExpense(remoteExpense);
            }
          }
        }

        // Send our data to them
        await http.post(
          Uri.parse('$peerIp/receive_data'),
          headers: {'Content-Type': 'application/json'},
          body: ourPayload,
        ).timeout(const Duration(seconds: 5));

      } catch (e) {
        // Handle timeout or connection error
      }
    }
  }
}

