import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class VotoBle {
  final int eleitor;
  final int candidato;

  const VotoBle({required this.eleitor, required this.candidato});
}

class BitDogBleService extends ChangeNotifier {
  static final Guid _serviceUuid = Guid('6e400001-b5a3-f393-e0a9-e50e24dcca9e');
  static final Guid _rxUuid = Guid('6e400002-b5a3-f393-e0a9-e50e24dcca9e');
  static final Guid _txUuid = Guid('6e400003-b5a3-f393-e0a9-e50e24dcca9e');

  final StreamController<VotoBle> _votos =
      StreamController<VotoBle>.broadcast();
  final StreamController<int> _proximos = StreamController<int>.broadcast();
  BluetoothDevice? _device;
  BluetoothCharacteristic? _rx;
  StreamSubscription<List<int>>? _notificationSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _busy = false;
  bool _connected = false;
  bool _keepConnected = false;
  String _status = 'Placa ainda nao conectada.';

  Stream<VotoBle> get votos => _votos.stream;
  Stream<int> get proximos => _proximos.stream;
  bool get busy => _busy;
  bool get connected => _connected;
  String get status => _status;

  void _update({String? status, bool? busy, bool? connected}) {
    if (status != null) _status = status;
    if (busy != null) _busy = busy;
    if (connected != null) _connected = connected;
    if (!_disposed) notifyListeners();
  }

  Future<bool> connect({bool automatic = false}) async {
    if (_connected) return true;
    if (_busy) return false;
    if (!automatic) _reconnectTimer?.cancel();
    _update(status: 'Preparando o Bluetooth...', busy: true);
    try {
      if (!await FlutterBluePlus.isSupported) {
        throw StateError('Este celular nao oferece Bluetooth Low Energy.');
      }
      await _requestPermissions();

      var adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on && Platform.isAndroid) {
        _update(status: 'Ativando o Bluetooth...');
        await FlutterBluePlus.turnOn();
        adapterState = await FlutterBluePlus.adapterState
            .where((state) => state == BluetoothAdapterState.on)
            .first
            .timeout(const Duration(seconds: 15));
      }
      if (adapterState != BluetoothAdapterState.on) {
        throw StateError('Ligue o Bluetooth do celular e tente novamente.');
      }

      BluetoothDevice device;
      if (automatic && _device != null) {
        _update(status: 'Reconectando a BitDogLab...');
        device = _device!;
      } else {
        _update(status: 'Procurando BitDogVote...');
        device = await _findDevice();
      }
      await FlutterBluePlus.stopScan();
      _update(status: 'Conectando a BitDogLab...');
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 20),
        mtu: 64,
      );

      final services = await device.discoverServices();
      final uartService = services
          .where((service) => service.uuid == _serviceUuid)
          .firstOrNull;
      if (uartService == null) {
        throw StateError('Servico de votacao nao encontrado na placa.');
      }
      _rx = uartService.characteristics
          .where((characteristic) => characteristic.uuid == _rxUuid)
          .firstOrNull;
      final tx = uartService.characteristics
          .where((characteristic) => characteristic.uuid == _txUuid)
          .firstOrNull;
      if (_rx == null || tx == null) {
        throw StateError('Canais de votacao incompletos na placa.');
      }

      await _notificationSubscription?.cancel();
      _notificationSubscription = tx.onValueReceived.listen(_handleMessage);
      await tx.setNotifyValue(true);
      await _connectionSubscription?.cancel();
      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected && _connected) {
          _rx = null;
          _update(
            status: _keepConnected
                ? 'BitDogLab desconectada. Reconectando...'
                : 'A BitDogLab foi desconectada.',
            connected: false,
            busy: false,
          );
          _scheduleReconnect();
        }
      });
      _device = device;
      _keepConnected = true;
      _update(
        status: 'BitDogLab conectada por Bluetooth.',
        connected: true,
        busy: false,
      );
      await _send('PING');
      return true;
    } catch (error) {
      await FlutterBluePlus.stopScan();
      if (automatic) _device = null;
      _update(
        status: automatic
            ? 'Reconexao pendente. A placa sera procurada novamente.'
            : _friendlyError(error),
        connected: false,
        busy: false,
      );
      if (automatic) _scheduleReconnect();
      return false;
    }
  }

  void _scheduleReconnect() {
    if (_disposed || !_keepConnected || _connected || _busy) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_disposed && _keepConnected && !_connected) {
        unawaited(connect(automatic: true));
      }
    });
  }

  Future<void> disconnect() async {
    _keepConnected = false;
    _reconnectTimer?.cancel();
    await _notificationSubscription?.cancel();
    await _connectionSubscription?.cancel();
    _notificationSubscription = null;
    _connectionSubscription = null;
    _rx = null;
    final device = _device;
    _device = null;
    if (device != null) await device.disconnect();
    _update(
      status: 'BitDogLab desconectada pelo usuario.',
      connected: false,
      busy: false,
    );
  }

  Future<void> _requestPermissions() async {
    if (!Platform.isAndroid) return;
    final statuses = await <Permission>[
      Permission.locationWhenInUse,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    final locationOk =
        statuses[Permission.locationWhenInUse]?.isGranted ?? false;
    final modernBluetoothOk =
        (statuses[Permission.bluetoothScan]?.isGranted ?? false) &&
        (statuses[Permission.bluetoothConnect]?.isGranted ?? false);
    if (!locationOk && !modernBluetoothOk) {
      throw StateError(
        'Permita Bluetooth e Localizacao para encontrar a placa.',
      );
    }
  }

  Future<BluetoothDevice> _findDevice() async {
    final completer = Completer<BluetoothDevice>();
    late StreamSubscription<List<ScanResult>> subscription;
    subscription = FlutterBluePlus.onScanResults.listen((results) {
      for (final result in results) {
        final name = result.advertisementData.advName;
        if (name == 'BitDogVote' && !completer.isCompleted) {
          completer.complete(result.device);
          break;
        }
      }
    }, onError: completer.completeError);
    try {
      await FlutterBluePlus.startScan(
        withNames: const ['BitDogVote'],
        timeout: const Duration(seconds: 12),
        androidUsesFineLocation: true,
        androidCheckLocationServices: true,
      );
      return await completer.future.timeout(
        const Duration(seconds: 13),
        onTimeout: () => throw TimeoutException(
          'BitDogVote nao apareceu. Confirme se a placa esta ligada.',
        ),
      );
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> configurePlayers(List<String> players) async {
    await _send('X');
    for (var index = 0; index < players.length; index++) {
      await _send('C|$index|${_boardText(players[index])}');
      await Future<void>.delayed(const Duration(milliseconds: 70));
    }
    _update(status: '${players.length} candidatos enviados para a placa.');
  }

  Future<void> beginVote({
    required int voter,
    required int total,
    required String voterName,
  }) async {
    await _send('B|$voter|$total|${_boardText(voterName)}');
    _update(status: 'Aguardando $voterName votar (${voter + 1} de $total).');
  }

  Future<void> showVotingResult({
    required bool correct,
    required String impostorName,
  }) async {
    await _send('R|${correct ? 1 : 0}|${_boardText(impostorName)}');
    _update(
      status: correct
          ? 'A votacao encontrou o impostor.'
          : 'O impostor escapou da votacao.',
    );
  }

  Future<void> _send(String command) async {
    final characteristic = _rx;
    if (!_connected || characteristic == null) {
      throw StateError('A BitDogLab nao esta conectada.');
    }
    await characteristic.write(utf8.encode('$command\n'));
  }

  void _handleMessage(List<int> bytes) {
    final messages = utf8.decode(bytes, allowMalformed: true).split('\n');
    for (final rawMessage in messages) {
      final message = rawMessage.trim();
      final parts = message.split('|');
      if (parts.length == 3 && parts.first == 'VOTE') {
        final voter = int.tryParse(parts[1]);
        final candidate = int.tryParse(parts[2]);
        if (voter != null && candidate != null) {
          _votos.add(VotoBle(eleitor: voter, candidato: candidate));
        }
      } else if (parts.length == 2 && parts.first == 'NEXT') {
        final voter = int.tryParse(parts[1]);
        if (voter != null) _proximos.add(voter);
      } else if (message == 'READY') {
        _update(status: 'Placa pronta para receber a votacao.');
      }
    }
  }

  String _boardText(String value) {
    const replacements = <String, String>{
      'á': 'a',
      'à': 'a',
      'ã': 'a',
      'â': 'a',
      'ä': 'a',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'õ': 'o',
      'ô': 'o',
      'ö': 'o',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    var result = value.toLowerCase();
    replacements.forEach((from, to) => result = result.replaceAll(from, to));
    result = result.replaceAll(RegExp(r'[^a-z0-9 _-]'), '');
    result = result.trim();
    if (result.length > 12) result = result.substring(0, 12);
    return result.isEmpty ? 'jogador' : result;
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Bad state: ', '');
    if (message.contains('LOCATION_SERVICES_DISABLED')) {
      return 'Ative a Localizacao do celular para procurar a placa.';
    }
    if (message.contains('permission')) {
      return 'Autorize Bluetooth e Localizacao e tente novamente.';
    }
    return message;
  }

  @override
  void dispose() {
    _disposed = true;
    _keepConnected = false;
    _reconnectTimer?.cancel();
    _notificationSubscription?.cancel();
    _connectionSubscription?.cancel();
    _votos.close();
    _proximos.close();
    _device?.disconnect();
    super.dispose();
  }
}
