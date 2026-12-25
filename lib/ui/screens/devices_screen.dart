import 'dart:async';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../services/ads.dart';
import '../widgets/common.dart';
import 'login_sheet.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  Timer? _timer;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      final state = AppScope.of(context);
      if (state.settings.autoRefresh && state.isConnected && !state.loadingDevices) {
        state.refreshDevices();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.isConnected) {
      return EmptyState(
        icon: Icons.wifi_off,
        title: context.t('need_login'),
        subtitle: context.t('scan_hint'),
        action: state.hasRouter
            ? FilledButton(onPressed: () => showLoginSheet(context), child: Text(context.t('login')))
            : null,
      );
    }
    final devices = state.devices.where((d) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return d.displayName.toLowerCase().contains(q) ||
          (d.ip ?? '').contains(q) ||
          d.mac.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.t('search'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: context.t('add_mac_to_block'),
                onPressed: () => _addMac(context, state),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                tooltip: context.t('refresh'),
                onPressed: state.loadingDevices ? null : state.refreshDevices,
                icon: state.loadingDevices
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            children: [
              Text(
                '${devices.length} ${context.t('devices_count')}',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                context.t('devices_blocked_note'),
                style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Expanded(
          child: devices.isEmpty
              ? EmptyState(icon: Icons.devices_other, title: context.t('no_devices'))
              : RefreshIndicator(
                  onRefresh: state.refreshDevices,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: devices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _DeviceTile(device: devices[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _addMac(BuildContext context, state) async {
    final controller = TextEditingController();
    final mac = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('add_mac_to_block')),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(hintText: context.t('mac_hint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('cancel'))),
          FilledButton(
            onPressed: () {
              if (!isValidMac(controller.text)) {
                showSnack(context, context.t('invalid_mac'));
                return;
              }
              Navigator.pop(context, normalizeMac(controller.text));
            },
            child: Text(context.t('ok')),
          ),
        ],
      ),
    );
    if (mac == null) return;
    final ok = await state.setBlocked(mac, true);
    if (!context.mounted) return;
    showSnack(context, ok ? context.t('action_done') : errorText(context, state.lastError));
    await AdsService.instance.countAction();
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device});

  final RouterDevice device;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kind = device.kind == DeviceKind.unknown
        ? guessDeviceKind(device.mac, name: device.name)
        : device.kind;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (device.blocked ? scheme.error : scheme.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              deviceKindIcon(kind),
              color: device.blocked ? scheme.error : scheme.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        device.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                    if (device.blocked) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: scheme.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(context.t('blocked'),
                            style: TextStyle(fontSize: 10, color: scheme.error, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${device.ip ?? '-'} • ${device.mac}',
                  style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Text(
                  context.t(deviceKindLabelKey(kind)),
                  style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: device.blocked ? context.t('unblock') : context.t('block'),
            icon: Icon(device.blocked ? Icons.lock_open : Icons.block, size: 20),
            color: device.blocked ? scheme.primary : scheme.error,
            onPressed: () => _toggle(context, device),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, RouterDevice device) async {
    final state = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(device.displayName),
        content: Text(context.t(device.blocked ? 'confirm_unblock' : 'confirm_block')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('confirm'))),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await state.setBlocked(device.mac, !device.blocked);
    if (!context.mounted) return;
    showSnack(context, ok ? context.t('action_done') : errorText(context, state.lastError));
    await AdsService.instance.countAction();
  }
}
