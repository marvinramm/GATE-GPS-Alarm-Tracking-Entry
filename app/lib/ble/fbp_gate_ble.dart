import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'device_store.dart';
import 'gate_ble.dart';
import 'models.dart';
import 'protocol.dart';
import 'settings.dart';

/// [GateBle] on top of flutter_blue_plus.
class FbpGateBle extends GateBle {
  FbpGateBle({DeviceStore? store}) : store = store ?? DeviceStore();

  final DeviceStore store;

  static final _service = Guid(GateUuids.service);

  BluetoothDevice? _device;
  final Map<String, BluetoothCharacteristic> _chars = {};
  final List<StreamSubscription<dynamic>> _subs = [];
  StreamSubscription<BluetoothConnectionState>? _connSub;
  Timer? _poll;
  bool _polling = false;
  bool _userDisconnect = false;
  bool _reconnecting = false;
  bool _otaNotify = false;
  int _mtu = 23;

  @override
  int get mtu => _mtu;

  @override
  bool get statusPolling => _polling;

  // ---- scanning ----

  @override
  Stream<List<ScanHit>> get scanResults => FlutterBluePlus.scanResults.map((
    list,
  ) {
    final hits = <ScanHit>[];
    for (final r in list) {
      final name = r.advertisementData.advName.isNotEmpty
          ? r.advertisementData.advName
          : r.device.platformName;
      if (!name.startsWith(gateNamePrefix)) continue;
      hits.add(ScanHit(id: r.device.remoteId.str, name: name, rssi: r.rssi));
    }
    hits.sort((a, b) => b.rssi.compareTo(a.rssi));
    return hits;
  });

  @override
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    await _ensureAdapter();
    try {
      await FlutterBluePlus.startScan(
        withServices: [_service],
        timeout: timeout,
        androidUsesFineLocation: false,
      );
    } on FlutterBluePlusException catch (e) {
      throw GateBleException(_mapError(e), e.description);
    }
  }

  @override
  Future<void> stopScan() => FlutterBluePlus.stopScan();

  Future<void> _ensureAdapter() async {
    if (!await FlutterBluePlus.isSupported) {
      throw GateBleException(LinkError.unsupported);
    }
    var s = await FlutterBluePlus.adapterState
        .where((s) => s != BluetoothAdapterState.unknown)
        .first
        .timeout(
          const Duration(seconds: 3),
          onTimeout: () => BluetoothAdapterState.unknown,
        );
    if (s == BluetoothAdapterState.unauthorized) {
      throw GateBleException(LinkError.permission);
    }
    if (s != BluetoothAdapterState.on && Platform.isAndroid) {
      try {
        await FlutterBluePlus.turnOn();
        s = BluetoothAdapterState.on;
      } catch (_) {
        throw GateBleException(LinkError.bluetoothOff);
      }
    }
    if (s != BluetoothAdapterState.on) {
      throw GateBleException(LinkError.bluetoothOff);
    }
  }

  // ---- connecting ----

  @override
  Future<void> connect(String id, {String? name}) async {
    _userDisconnect = false;
    _reconnecting = false;
    await _teardown();
    final dev = BluetoothDevice.fromId(id);
    _device = dev;
    final n = name ?? (dev.platformName.isEmpty ? null : dev.platformName);
    setState(LinkState(LinkPhase.connecting, deviceId: id, name: n));
    try {
      await _ensureAdapter();
      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {}
      await _open(dev, n, firstTime: true);
      await store.save(id, n ?? '');
    } on GateBleException catch (e) {
      await _drop(dev);
      setState(
        LinkState(
          LinkPhase.idle,
          deviceId: id,
          name: n,
          error: e.error,
          detail: e.detail,
        ),
      );
      rethrow;
    } catch (e) {
      await _drop(dev);
      final err = e is FlutterBluePlusException
          ? _mapError(e)
          : (e is TimeoutException ? LinkError.timeout : LinkError.failed);
      setState(
        LinkState(
          LinkPhase.idle,
          deviceId: id,
          name: n,
          error: err,
          detail: '$e',
        ),
      );
      throw GateBleException(err, '$e');
    }
  }

  /// Connect, MTU, bond, discover, subscribe.
  Future<void> _open(
    BluetoothDevice dev,
    String? name, {
    required bool firstTime,
  }) async {
    await dev.connect(timeout: const Duration(seconds: 15), mtu: null);
    if (_userDisconnect) throw GateBleException(LinkError.failed, 'cancelled');

    try {
      _mtu = await dev.requestMtu(gateRequestedMtu);
    } catch (_) {
      _mtu = dev.mtuNow;
    }

    setState(
      LinkState(
        firstTime ? LinkPhase.pairing : LinkPhase.reconnecting,
        deviceId: dev.remoteId.str,
        name: name,
        mtu: _mtu,
      ),
    );
    if (Platform.isAndroid) await _bond(dev);

    await _discover(dev);

    // The first read proves the link is authenticated. Right after a fresh
    // pairing Android may still be switching the link to the new keys, and
    // GATE answers "insufficient authentication" for a moment. So retry a
    // few times before treating it as a missing bond.
    FlutterBluePlusException? lastAuth;
    for (var i = 0; i < 4; i++) {
      try {
        await _readStatusOnce();
        lastAuth = null;
        break;
      } on FlutterBluePlusException catch (e) {
        if (!_isAuthError(e)) rethrow;
        lastAuth = e;
        await Future<void>.delayed(const Duration(milliseconds: 800));
      }
    }
    if (lastAuth != null) {
      if (!Platform.isAndroid) {
        throw GateBleException(LinkError.auth, 'read: ${lastAuth.description}');
      }
      // A bond deleted on GATE (BLE FORGET) shows up here: pair once more.
      try {
        await dev.removeBond();
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await _bond(dev);
        await Future<void>.delayed(const Duration(milliseconds: 800));
        await _readStatusOnce();
      } on FlutterBluePlusException catch (e2) {
        throw GateBleException(LinkError.auth, 're-pair: ${e2.description}');
      }
    }

    await _subscribe(dev);

    _connSub?.cancel();
    _connSub = dev.connectionState.listen((s) {
      if (s == BluetoothConnectionState.disconnected) _onLinkLost(dev, name);
    });

    setState(
      LinkState(
        LinkPhase.connected,
        deviceId: dev.remoteId.str,
        name: name,
        mtu: _mtu,
      ),
    );
  }

  /// Pairs with the passkey dialog of Android. createBond can report an
  /// error although the bond was made (for example when Android finished the
  /// pairing on its own), so the bond state decides, not the exception.
  Future<void> _bond(BluetoothDevice dev) async {
    if (await _isBonded(dev)) return;
    Object? err;
    try {
      await dev.createBond(timeout: 90);
    } on FlutterBluePlusException catch (e) {
      err = e;
    }
    // give Android a moment to store the keys and encrypt the link
    for (var i = 0; i < 10; i++) {
      if (await _isBonded(dev)) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    final d = err is FlutterBluePlusException ? err.description : 'not bonded';
    throw GateBleException(LinkError.auth, 'bond: $d');
  }

  Future<bool> _isBonded(BluetoothDevice dev) async {
    try {
      final s = await dev.bondState.first.timeout(const Duration(seconds: 2));
      return s == BluetoothBondState.bonded;
    } catch (_) {
      return false;
    }
  }

  Future<void> _discover(BluetoothDevice dev) async {
    final services = await dev.discoverServices();
    final svc = services.where((s) => s.uuid == _service).firstOrNull;
    if (svc == null) throw GateBleException(LinkError.notGate);
    _chars.clear();
    for (final c in svc.characteristics) {
      _chars[c.uuid.str128.toLowerCase()] = c;
    }
    for (final u in [
      GateUuids.status,
      GateUuids.command,
      GateUuids.response,
      GateUuids.settings,
      GateUuids.info,
    ]) {
      if (!_chars.containsKey(u)) throw GateBleException(LinkError.notGate, u);
    }
  }

  BluetoothCharacteristic _c(String uuid) {
    final c = _chars[uuid];
    if (c == null) throw GateBleException(LinkError.notGate, uuid);
    return c;
  }

  Future<void> _subscribe(BluetoothDevice dev) async {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _otaNotify = false;

    final resp = _c(GateUuids.response);
    _subs.add(
      resp.onValueReceived.listen((v) {
        try {
          emitResponse(GateResponse.fromBytes(v));
        } catch (e) {
          debugPrint('bad RESPONSE: $e');
        }
      }),
    );
    await resp.setNotifyValue(true);

    final log = _chars[GateUuids.log];
    if (log != null) {
      _subs.add(
        log.onValueReceived.listen(
          (v) => emitLog(utf8.decode(v, allowMalformed: true)),
        ),
      );
      try {
        await log.setNotifyValue(true);
      } catch (e) {
        debugPrint('LOG notify failed: $e');
      }
    }

    final ota = _chars[GateUuids.otaControl];
    if (ota != null) {
      _subs.add(
        ota.onValueReceived.listen((v) {
          try {
            emitOta(OtaMessage.fromBytes(v));
          } catch (e) {
            debugPrint('bad OTA message: $e');
          }
        }),
      );
    }

    final st = _c(GateUuids.status);
    _subs.add(st.onValueReceived.listen(_onStatusBytes));
    _poll?.cancel();
    _polling = false;
    try {
      final ok = await st.setNotifyValue(true);
      if (!ok) throw StateError('notify refused');
    } catch (e) {
      debugPrint('STATUS notify failed, polling: $e');
      _polling = true;
      var reading = false;
      _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
        if (reading || !dev.isConnected) return;
        reading = true;
        try {
          await st.read();
        } catch (_) {
        } finally {
          reading = false;
        }
      });
    }
  }

  void _onStatusBytes(List<int> v) {
    try {
      emitStatus(GateStatus.fromBytes(v));
    } catch (e) {
      debugPrint('bad STATUS: $e');
    }
  }

  Future<void> _readStatusOnce() async {
    final v = await _c(GateUuids.status).read();
    _onStatusBytes(v);
  }

  void _onLinkLost(BluetoothDevice dev, String? name) {
    if (_userDisconnect || _reconnecting) return;
    if (state.phase != LinkPhase.connected) return;
    _poll?.cancel();
    _reconnecting = true;
    setState(
      LinkState(
        LinkPhase.reconnecting,
        deviceId: dev.remoteId.str,
        name: name,
        mtu: _mtu,
      ),
    );
    unawaited(_reconnectLoop(dev, name));
  }

  Future<void> _reconnectLoop(BluetoothDevice dev, String? name) async {
    var delay = const Duration(seconds: 1);
    while (_reconnecting && !_userDisconnect && identical(dev, _device)) {
      await Future<void>.delayed(delay);
      if (!_reconnecting || _userDisconnect) return;
      try {
        await _open(dev, name, firstTime: false);
        _reconnecting = false;
        return;
      } catch (e) {
        debugPrint('reconnect failed: $e');
        if (e is GateBleException && e.error == LinkError.auth) {
          // Wrong PIN or bond gone: stop and show the error.
          _reconnecting = false;
          await _drop(dev);
          setState(
            LinkState(
              LinkPhase.idle,
              deviceId: dev.remoteId.str,
              name: name,
              error: LinkError.auth,
              detail: e.detail,
            ),
          );
          return;
        }
        try {
          await dev.disconnect();
        } catch (_) {}
        final next = delay * 2;
        delay = next > const Duration(seconds: 10)
            ? const Duration(seconds: 10)
            : next;
      }
    }
  }

  @override
  Future<void> disconnect() async {
    _userDisconnect = true;
    _reconnecting = false;
    final dev = _device;
    await _teardown();
    if (dev != null) await _drop(dev);
    _device = null;
    setState(LinkState.idle);
  }

  Future<void> _drop(BluetoothDevice dev) async {
    try {
      await dev.disconnect();
    } catch (_) {}
  }

  Future<void> _teardown() async {
    _poll?.cancel();
    _poll = null;
    _polling = false;
    unawaited(_connSub?.cancel());
    _connSub = null;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _chars.clear();
  }

  // ---- reads / writes ----

  Future<T> _guard<T>(Future<T> Function() op) async {
    if (state.phase != LinkPhase.connected) {
      throw GateBleException(LinkError.failed, 'not connected');
    }
    try {
      return await op();
    } on FlutterBluePlusException catch (e) {
      throw GateBleException(_mapError(e), e.description);
    }
  }

  Future<void> _write(String uuid, List<int> bytes) => _guard(() {
    final c = _c(uuid);
    return c.write(bytes, allowLongWrite: bytes.length > _mtu - 3);
  });

  @override
  Future<GateSettings> readSettings() => _guard(
    () async => GateSettings.fromBytes(await _c(GateUuids.settings).read()),
  );

  @override
  Future<GateInfo> readInfo() =>
      _guard(() async => GateInfo.fromBytes(await _c(GateUuids.info).read()));

  @override
  Future<void> writeCommandRaw(List<int> bytes) =>
      _write(GateUuids.command, bytes);

  @override
  Future<void> writeSettingsRaw(List<int> bytes) =>
      _write(GateUuids.settings, bytes);

  @override
  Future<void> prepareOta() => _guard(() async {
    if (_otaNotify) return;
    await _c(GateUuids.otaControl).setNotifyValue(true);
    _otaNotify = true;
  });

  @override
  Future<void> writeOtaControl(String text) =>
      _write(GateUuids.otaControl, utf8.encode(text));

  @override
  Future<void> writeOtaData(Uint8List chunk) =>
      _guard(() => _c(GateUuids.otaData).write(chunk, timeout: 15));

  // ---- errors ----

  static bool _isAuthError(FlutterBluePlusException e) {
    // Android GATT: 5 insufficient authentication, 8 insufficient
    // authorization, 15 insufficient encryption, 137 auth failure.
    const codes = {5, 8, 15, 137};
    if (codes.contains(e.code)) return true;
    final d = (e.description ?? '').toUpperCase();
    return d.contains('AUTHENTICATION') ||
        d.contains('ENCRYPTION') ||
        d.contains('AUTH_FAIL');
  }

  static LinkError _mapError(FlutterBluePlusException e) {
    if (_isAuthError(e)) return LinkError.auth;
    final d = (e.description ?? '').toLowerCase();
    if (d.contains('permission')) return LinkError.permission;
    if (d.contains('timeout') || d.contains('timed out')) {
      return LinkError.timeout;
    }
    if (d.contains('bluetooth must be turned on') || d.contains('adapter')) {
      return LinkError.bluetoothOff;
    }
    return LinkError.failed;
  }

  @override
  void dispose() {
    _userDisconnect = true;
    unawaited(_teardown());
    super.dispose();
  }
}
