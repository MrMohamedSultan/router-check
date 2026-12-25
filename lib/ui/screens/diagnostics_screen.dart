import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app.dart';
import '../../core/diagnostics.dart';
import '../../core/i18n.dart';
import '../widgets/common.dart';

class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  String? _report;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    final existing = AppScope.of(context).diagnosticsReport;
    _report = existing;
  }

  Future<void> _run() async {
    final state = AppScope.of(context);
    setState(() => _running = true);
    final report = await state.buildDiagnostics();
    if (!mounted) return;
    setState(() {
      _running = false;
      _report = report;
    });
    if (report == null && mounted) {
      showSnack(context, context.t('error_network'));
    }
  }

  Future<void> _share() async {
    final report = _report;
    if (report == null) {
      showSnack(context, context.t('diagnostics_empty'));
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${reportFileName()}');
      await file.writeAsString(report);
      await Share.shareXFiles([XFile(file.path)], subject: 'My RTR diagnostics');
    } catch (e) {
      if (!mounted) return;
      showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('diagnostics_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.t('diagnostics_desc'), style: TextStyle(fontSize: 12.5, height: 1.5, color: scheme.onSurfaceVariant)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _running ? null : _run,
                        icon: _running
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.play_arrow),
                        label: Text(_running ? context.t('diagnostics_running') : context.t('run_diagnostics')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: context.t('share_report'),
                      onPressed: report == null ? null : _share,
                      icon: const Icon(Icons.share),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: context.t('copy_report'),
                      onPressed: report == null
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: report));
                              if (!context.mounted) return;
                              showSnack(context, context.t('copied'));
                            },
                      icon: const Icon(Icons.copy),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (report == null)
            AppCard(
              child: Text(context.t('diagnostics_empty'), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0F171D) : const Color(0xFF0E1A1F),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SelectableText(
                report,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.45,
                  color: Color(0xFFD6E4EA),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
