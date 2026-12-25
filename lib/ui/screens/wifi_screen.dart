import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import 'login_sheet.dart';

class WifiScreen extends StatefulWidget {
  const WifiScreen({super.key});

  @override
  State<WifiScreen> createState() => _WifiScreenState();
}

class _WifiScreenState extends State<WifiScreen> {
  final _ssid = TextEditingController();
  final _pass = TextEditingController();
  bool _hidden = false;
  bool _obscure = true;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (!_loaded && state.wifi != null) {
      _ssid.text = state.wifi!.ssid;
      _pass.text = state.wifi!.password;
      _hidden = state.wifi!.hidden;
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _ssid.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (!state.isConnected) {
      return EmptyState(
        icon: Icons.wifi_off,
        title: context.t('need_login'),
        action: state.hasRouter
            ? FilledButton(onPressed: () => showLoginSheet(context), child: Text(context.t('login')))
            : null,
      );
    }
    if (!(state.adapter?.capabilities.wifi ?? false)) {
      return EmptyState(icon: Icons.lock_outline, title: context.t('not_supported_by_router'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.wifi, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.t('wifi_title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                  IconButton(
                    tooltip: context.t('refresh'),
                    onPressed: () async {
                      await state.loadWifi();
                      final w = state.wifi;
                      if (w != null) {
                        setState(() {
                          _ssid.text = w.ssid;
                          _pass.text = w.password;
                          _hidden = w.hidden;
                        });
                      }
                    },
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _ssid,
                decoration: InputDecoration(labelText: context.t('ssid')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pass,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: context.t('wifi_password'),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _hidden,
                onChanged: (state.adapter?.capabilities.hideSsid ?? false)
                    ? (v) => setState(() => _hidden = v)
                    : null,
                title: Text(context.t('hide_ssid'), style: const TextStyle(fontSize: 13.5)),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: state.busy ? null : _save,
                child: state.busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(context.t('save')),
              ),
              if (state.lastError != null) ...[
                const SizedBox(height: 10),
                Text(errorText(context, state.lastError),
                    style: TextStyle(color: scheme.error, fontSize: 12.5)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.isArabic
                      ? 'بعد تغيير اسم الشبكة أو كلمة السر، هتحتاج توصّل الموبايل على الشبكة الجديدة من جديد.'
                      : 'After changing the network name or password you will need to reconnect your phone to the new network.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final state = AppScope.of(context);
    if (_ssid.text.trim().isEmpty || _ssid.text.trim().length > 32) {
      showSnack(context, context.t('invalid_ssid'));
      return;
    }
    if (_pass.text.isNotEmpty && _pass.text.length < 8) {
      showSnack(context, context.t('invalid_password'));
      return;
    }
    final ok = await state.saveWifi(WifiConfig(ssid: _ssid.text.trim(), password: _pass.text, hidden: _hidden));
    if (!mounted) return;
    showSnack(context, ok ? context.t('saved') : errorText(context, state.lastError));
  }
}
