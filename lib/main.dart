import 'package:flutter/material.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:ndef/ndef.dart' as ndef;

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter NFC Demo',
      theme: ThemeData(useMaterial3: true),
      home: const NfcHomePage(),
    );
  }
}

class NfcHomePage extends StatefulWidget {
  const NfcHomePage({super.key});
  @override
  State<NfcHomePage> createState() => _NfcHomePageState();
}

class _NfcHomePageState extends State<NfcHomePage> {
  final TextEditingController _textController =
      TextEditingController(text: 'Hello from Flutter NFC!');
  String _log = '';
  bool _isBusy = false;

  void _appendLog(String msg) {
    setState(() {
      _log = '${DateTime.now().toIso8601String()} — $msg\n\n$_log';
    });
  }

  Future<void> _checkAvailability() async {
    try {
      final availability = await FlutterNfcKit.nfcAvailability;
      _appendLog('NFC availability: $availability');
    } catch (e) {
      _appendLog('Error checking NFC availability: $e');
    }
  }

  // WRITE: using ndef.TextRecord
  Future<void> _writeNdefText() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    _appendLog('Tap an NFC tag to WRITE...');

    try {
      final availability = await FlutterNfcKit.nfcAvailability;
      if (availability != NFCAvailability.available) {
        _appendLog('NFC is not available: $availability');
        setState(() => _isBusy = false);
        return;
      }

      final tag = await FlutterNfcKit.poll();
      _appendLog('Tag polled: type=${tag.type}, id=${tag.id}');

      final text = _textController.text;

      final ndefRecord = ndef.TextRecord(
        text: text,
        language: 'en', // correct param name
      );

      await FlutterNfcKit.writeNDEFRecords(<ndef.NDEFRecord>[ndefRecord]);
      _appendLog('Wrote text to tag: "$text"');

      await FlutterNfcKit.finish();
      _appendLog('NFC session finished (write).');
    } catch (e) {
      _appendLog('Write error: $e');
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
    } finally {
      setState(() => _isBusy = false);
    }
  }

  // READ: no more typeNameFormat / type access
  Future<void> _readNdef() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    _appendLog('Tap an NFC tag to READ...');

    try {
      final availability = await FlutterNfcKit.nfcAvailability;
      if (availability != NFCAvailability.available) {
        _appendLog('NFC is not available: $availability');
        setState(() => _isBusy = false);
        return;
      }

      final tag = await FlutterNfcKit.poll();
      _appendLog('Tag polled: type=${tag.type}, id=${tag.id}');

      final records = await FlutterNfcKit.readNDEFRecords();
      if (records.isEmpty) {
        _appendLog('No NDEF records found.');
      } else {
        int i = 0;
        for (final r in records) {
          i++;
          // r is already an NDEFRecord of the plugin’s type
          // We just print its toString() for now
          _appendLog('Record $i:\n$r');
        }
      }

      await FlutterNfcKit.finish();
      _appendLog('NFC session finished (read).');
    } catch (e) {
      _appendLog('Read error: $e');
      try {
        await FlutterNfcKit.finish();
      } catch (_) {}
    } finally {
      setState(() => _isBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _checkAvailability();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isBusy;
    return Scaffold(
      appBar: AppBar(title: const Text('flutter_nfc_kit — Read/Write')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                labelText: 'Text to write',
                border: OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: busy ? null : _writeNdefText,
                    icon: const Icon(Icons.edit),
                    label: const Text('Write to Tag'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: busy ? null : _readNdef,
                    icon: const Icon(Icons.nfc),
                    label: const Text('Read from Tag'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8)),
                child: SingleChildScrollView(
                  reverse: true,
                  child: Text(
                    _log,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
