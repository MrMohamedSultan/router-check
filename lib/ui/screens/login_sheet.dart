import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../widgets/common.dart';

Future<void> showLoginSheet(BuildContext context) async {
  final state = AppScope.of(context);
  final saved = await state.savedLogin();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _LoginSheet(
      initialUsername: saved?.username ?? '',
      initialPassword: saved?.password ?? '',
    ),
  );
}

class _LoginSheet extends StatefulWidget {
  const _LoginSheet({this.initialUsername = '', this.initialPassword = ''});

  final String initialUsername;
  final String initialPassword;

  @override
  State<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<_LoginSheet> {
  late final TextEditingController _user = TextEditingController(text: widget.initialUsername);
  late final TextEditingController _pass = TextEditingController(text: widget.initialPassword);
  bool _obscure = true;
  bool _remember = false;
  String? _brand;

  @override
  void initState() {
    super.initState();
    _brand = AppScope.of(context).adapter?.brand;
  }

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final brands = state.registry.brands;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('login_title'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(context.t('login_hint'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4)),
          const SizedBox(height: 16),
          if (state.endpoint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const Icon(Icons.router, size: 16),
                  const SizedBox(width: 6),
                  Text('${state.endpoint!.ip} • ${state.adapter?.displayName ?? ''}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          TextField(
            controller: _user,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: context.t('username')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: context.t('password'),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: brands.contains(_brand) ? _brand : null,
            decoration: InputDecoration(labelText: context.t('brand')),
            items: brands
                .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                .toList(),
            onChanged: (v) => setState(() => _brand = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _remember,
            onChanged: (v) => setState(() => _remember = v),
            title: Text(context.t('remember_login'), style: const TextStyle(fontSize: 13.5)),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: state.connecting ? null : _submit,
            child: state.connecting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(context.t('login')),
          ),
          if (state.lastError != null) ...[
            const SizedBox(height: 10),
            Text(
              errorText(context, state.lastError),
              style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final state = AppScope.of(context);
    if (_user.text.trim().isEmpty) {
      showSnack(context, context.t('username'));
      return;
    }
    final ok = await state.connect(
      username: _user.text.trim(),
      password: _pass.text,
      brand: _brand,
      remember: _remember,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showSnack(context, context.t('action_done'));
    } else {
      setState(() {});
    }
  }
}
