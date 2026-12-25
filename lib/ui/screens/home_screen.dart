import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../../core/utils.dart';
import '../widgets/common.dart';
import 'diagnostics_screen.dart';
import 'login_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _StatusCard(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiagnosticsScreen())),
                child: Row(
                  children: [
                    Icon(Icons.medical_information_outlined, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('diagnostics_title'), style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            context.t('diagnostics_desc'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        SectionTitle(context.t('tab_devices')),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            ActionTile(
              icon: Icons.devices,
              label: context.t('tab_devices'),
              badge: state.devices.isEmpty ? null : '${state.devices.length}',
              onTap: () => state.refreshDevices(),
            ),
            ActionTile(
              icon: Icons.block,
              label: context.t('blocked_devices'),
              badge: state.blockedDevices.isEmpty ? null : '${state.blockedDevices.length}',
            ),
            ActionTile(
              icon: Icons.wifi,
              label: context.t('wifi_title'),
              onTap: state.isConnected && (state.adapter?.capabilities.wifi ?? false)
                  ? () => state.loadWifi()
                  : null,
            ),
            ActionTile(
              icon: Icons.speed,
              label: context.t('speed_test'),
            ),
          ],
        ),
        SectionTitle(context.t('capabilities')),
        AppCard(
          child: Column(
            children: [
              _capabilityRow(context, Icons.devices, context.t('cap_devices'), state.adapter?.capabilities.devices ?? false),
              _capabilityRow(context, Icons.block, context.t('cap_block'), state.adapter?.capabilities.block ?? false),
              _capabilityRow(context, Icons.wifi, context.t('cap_wifi'), state.adapter?.capabilities.wifi ?? false),
              _capabilityRow(context, Icons.visibility_off_outlined, context.t('cap_hide'), state.adapter?.capabilities.hideSsid ?? false, last: true),
            ],
          ),
        ),
        if (state.settings.mockMode) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              children: [
                Icon(Icons.science_outlined, color: scheme.tertiary),
                const SizedBox(width: 10),
                Expanded(child: Text(context.t('mock_mode_desc'), style: const TextStyle(fontSize: 12.5))),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _capabilityRow(BuildContext context, IconData icon, String label, bool enabled, {bool last = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
          Icon(enabled ? Icons.check_circle : Icons.remove_circle_outline,
              size: 18, color: enabled ? scheme.primary : scheme.outline),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final gradient = LinearGradient(
      colors: dark
          ? [const Color(0xFF0E7C86), const Color(0xFF0B4F5A)]
          : [const Color(0xFF0E7C86), const Color(0xFF0A5F68)],
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.router, color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              Text(
                state.isConnected ? context.t('connected_to') : context.t('not_connected'),
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const Spacer(),
              if (state.isConnected)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: state.disconnect,
                  icon: const Icon(Icons.logout, color: Colors.white70, size: 18),
                  tooltip: context.t('disconnect'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            state.isConnected
                ? (state.info?.model ?? state.adapter?.displayName ?? '')
                : (state.endpoint?.title ?? context.t('scan_hint')),
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700, height: 1.35),
          ),
          if (state.endpoint != null) ...[
            const SizedBox(height: 4),
            Text(
              '${state.adapter?.brand ?? ''} • ${state.endpoint!.ip}',
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 16),
          if (!state.hasRouter)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0A5F68),
              ),
              onPressed: state.discovering ? null : () => _scan(context, state),
              icon: state.discovering
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.wifi_find),
              label: Text(state.discovering ? '${context.t('scanning')} ${state.scanningIp ?? ''}' : context.t('scan')),
            )
          else if (!state.isConnected)
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0A5F68)),
              onPressed: () => showLoginSheet(context),
              icon: const Icon(Icons.login),
              label: Text(context.t('login')),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _miniStat(context, context.t('tab_devices'), '${state.devices.length}'),
                ),
                Expanded(
                  child: _miniStat(context, context.t('blocked_devices'), '${state.blockedDevices.length}'),
                ),
                Expanded(
                  child: _miniStat(context, context.t('brand'), state.adapter?.brand ?? '-'),
                ),
              ],
            ),
          if (!state.hasRouter) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => _manualIp(context, state),
                  child: Text(context.t('manual_ip'), style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
          if (state.lastError != null && state.lastError == 'network')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(context.t('error_network'),
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.4)),
                  ),
                ],
              ),
            ),
          if (state.discovering)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: const LinearProgressIndicator(minHeight: 4, color: Colors.white, backgroundColor: Colors.white24),
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Future<void> _scan(BuildContext context, state) async {
    await state.discover();
    if (!context.mounted) return;
    if (state.hasRouter && !state.isConnected) {
      showLoginSheet(context);
    }
  }

  Future<void> _manualIp(BuildContext context, state) async {
    final controller = TextEditingController(text: state.endpoint?.ip ?? '');
    final ip = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('manual_ip')),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: context.t('ip_hint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('cancel'))),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (!isValidIp(value)) {
                showSnack(context, context.t('invalid_ip'));
                return;
              }
              Navigator.pop(context, value);
            },
            child: Text(context.t('ok')),
          ),
        ],
      ),
    );
    if (ip != null) {
      await state.discover(manualIp: ip);
      if (context.mounted && state.hasRouter) showLoginSheet(context);
    }
  }
}
