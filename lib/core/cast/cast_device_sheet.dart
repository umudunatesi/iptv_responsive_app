import 'dart:io';

import 'package:flutter/material.dart';

import 'cast_service.dart';

class CastDeviceSheet extends StatefulWidget {
  final VoidCallback? onConnected;

  const CastDeviceSheet({
    super.key,
    this.onConnected,
  });

  @override
  State<CastDeviceSheet> createState() => _CastDeviceSheetState();
}

class _CastDeviceSheetState extends State<CastDeviceSheet> {
  @override
  void initState() {
    super.initState();
    CastService.startDiscovery();
  }

  @override
  void dispose() {
    CastService.stopDiscovery();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!(Platform.isAndroid || Platform.isIOS)) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: StreamBuilder<List<CastDeviceInfo>>(
          stream: CastService.devicesStream,
          builder: (context, snapshot) {
            final devices = snapshot.data ?? const <CastDeviceInfo>[];

            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ekran Yansıtma',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: devices.isEmpty
                      ? const Center(
                          child: Text(
                            'Cast cihazı bulunamadı.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.separated(
                          itemCount: devices.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final device = devices[index];
                            return ListTile(
                              leading: const Icon(Icons.cast),
                              title: Text(device.friendlyName),
                              subtitle: Text(device.modelName ?? ''),
                              onTap: () async {
                                await CastService.connectToDevice(device);
                                if (!mounted) return;
                                Navigator.of(context).pop();
                                widget.onConnected?.call();
                              },
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Kapat'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}