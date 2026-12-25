import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../../core/speedtest.dart';
import '../../core/utils.dart';
import '../widgets/common.dart';

class SpeedScreen extends StatefulWidget {
  const SpeedScreen({super.key});

  @override
  State<SpeedScreen> createState() => _SpeedScreenState();
}

class _SpeedScreenState extends State<SpeedScreen> {
  bool _running = false;
  String _phase = '';
  double _progress = 0;
  SpeedTestOutcome? _result;

  Future<void> _run() async {
    final state = AppScope.of(context);
    setState(() {
      _running = true;
      _phase = 'ping';
      _progress = 0;
    });
    final outcome = await state.runSpeedTest(onProgress: (p) {
      if (!mounted) return;
      setState(() {
        _phase = p.phase;
        _progress = p.value;
      });
    });
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final result = _result;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                context.t('speed_test'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 190,
                      height: 190,
                      child: CircularProgressIndicator(
                        value: _running ? (_progress <= 0 ? null : _progress) : 1,
                        strokeWidth: 10,
                        backgroundColor: scheme.primary.withValues(alpha: 0.08),
                        valueColor: AlwaysStoppedAnimation(scheme.primary),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          result == null ? '—' : formatMbps(result.downloadMbps),
                          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _running ? context.t(_phase == 'upload' ? 'upload' : (_phase == 'ping' ? 'ping' : 'download')) : context.t('mbps'),
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: context.t('download'),
                      value: result == null ? '—' : formatMbps(result.downloadMbps),
                      unit: context.t('mbps'),
                      icon: Icons.download,
                    ),
                  ),
                  Expanded(
                    child: StatTile(
                      label: context.t('upload'),
                      value: result == null ? '—' : formatMbps(result.uploadMbps),
                      unit: context.t('mbps'),
                      icon: Icons.upload,
                    ),
                  ),
                  Expanded(
                    child: StatTile(
                      label: context.t('ping'),
                      value: result == null ? '—' : result.pingMs.toStringAsFixed(0),
                      unit: context.t('ms'),
                      icon: Icons.network_ping,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _running ? null : _run,
                icon: _running
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.play_arrow),
                label: Text(_running ? context.t('loading') : context.t('start_test')),
              ),
              const SizedBox(height: 8),
              Text(
                context.t('speed_note'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant, height: 1.4),
              ),
            ],
          ),
        ),
        if (state.history.isNotEmpty) ...[
          SectionTitle(context.t('history')),
          ...state.history.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.history, size: 18, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${e.at.day}/${e.at.month}  ${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    Text('↓ ${formatMbps(e.downloadMbps)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 10),
                    Text('↑ ${formatMbps(e.uploadMbps)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 10),
                    Text('${e.pingMs.toStringAsFixed(0)}ms', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
