import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/i18n.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import 'diagnostics_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final settings = state.settings;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          SectionTitle(context.t('language')),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'ar',
                  groupValue: settings.language,
                  onChanged: (v) => state.updateSettings((s) => s.language = 'ar'),
                  title: const Text('العربية'),
                  dense: true,
                ),
                RadioListTile<String>(
                  value: 'en',
                  groupValue: settings.language,
                  onChanged: (v) => state.updateSettings((s) => s.language = 'en'),
                  title: const Text('English'),
                  dense: true,
                ),
              ],
            ),
          ),
          SectionTitle(context.t('theme')),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              children: [
                for (final mode in AppThemeMode.values)
                  RadioListTile<AppThemeMode>(
                    value: mode,
                    groupValue: settings.themeMode,
                    onChanged: (v) => state.updateSettings((s) => s.themeMode = v ?? AppThemeMode.system),
                    title: Text(context.t('theme_${mode.name}')),
                    dense: true,
                  ),
              ],
            ),
          ),
          SectionTitle(context.t('mock_mode')),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: SwitchListTile(
              value: settings.mockMode,
              onChanged: (v) async {
                await state.updateSettings((s) => s.mockMode = v);
                if (!context.mounted) return;
                if (v) showSnack(context, context.t('demo_banner'));
              },
              title: Text(context.t('mock_mode')),
              subtitle: Text(context.t('mock_mode_desc'), style: const TextStyle(fontSize: 11.5, height: 1.4)),
            ),
          ),
          SectionTitle(context.t('vip')),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: ListTile(
              leading: Icon(Icons.workspace_premium_outlined, color: scheme.tertiary),
              title: Text(context.t('vip')),
              subtitle: Text(context.t('vip_desc'), style: const TextStyle(fontSize: 11.5, height: 1.4)),
              trailing: Chip(label: Text(context.t('coming_soon')), visualDensity: VisualDensity.compact),
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(context.t('vip')),
                  content: Text(context.t('vip_desc')),
                  actions: [
                    FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.t('ok'))),
                  ],
                ),
              ),
            ),
          ),
          SectionTitle(context.t('diagnostics')),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: ListTile(
              leading: const Icon(Icons.medical_information_outlined),
              title: Text(context.t('diagnostics_title')),
              subtitle: Text(
                state.endpoint == null ? context.t('not_connected') : '${state.endpoint!.ip} • ${state.adapter?.displayName ?? ''}',
                style: const TextStyle(fontSize: 11.5),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiagnosticsScreen())),
            ),
          ),
          SectionTitle(context.t('about')),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.router, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('app_name'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text('${context.t('version')} 0.1.0 (1)',
                              style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 26),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined, size: 20),
                  title: Text(context.t('privacy_policy'), style: const TextStyle(fontSize: 13.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => _showPrivacy(context),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline, size: 20),
                  title: Text(
                    context.isArabic ? 'امسح بيانات الدخول المحفوظة' : 'Clear saved sign-in',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  onTap: () async {
                    await state.credentials.clearAll();
                    if (!context.mounted) return;
                    showSnack(context, context.t('saved'));
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('privacy_policy')),
        content: SingleChildScrollView(
          child: Text(
            context.isArabic ? _privacyAr : _privacyEn,
            style: const TextStyle(fontSize: 12.5, height: 1.6),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.t('close')))],
      ),
    );
  }
}

const String _privacyEn = '''
My RTR works only on your home network. The app talks directly to your router's own web page and does not send router data to any server.

What the app stores on the phone: your language and theme choice, the router IP, and, only if you ask for it, the router sign-in inside the phone's secure storage.

Ads: the free version shows ads through Google AdMob. Google may use a device advertising identifier to select ads. The paid (VIP) version has no ads.

Diagnostics: the report you generate contains page paths and form field names. It never contains your password, session cookie or token.

Contact: support@myrtr.app
''';

const String _privacyAr = '''
تطبيق ماي راوتر بيشتغل على شبكة البيت بس. التطبيق بيتكلم مباشرة مع صفحة الراوتر بتاعك ومبيبعتش أي بيانات لأي سيرفر.

اللي بيتخزن على الموبايل: اللغة والمظهر، وIP الراوتر، ولو اخترت، بيانات الدخول جوه التخزين الآمن في الموبايل.

الإعلانات: النسخة المجانية فيها إعلانات من Google AdMob، وجوجل ممكن تستخدم معرّف الإعلانات لاختيار الإعلان. النسخة المدفوعة (VIP) من غير إعلانات.

التشخيص: التقرير فيه مسارات الصفحات وأسماء حقول الفورم بس، ومش فيه كلمة السر ولا الكوكيز ولا أي توكن.

للتواصل: support@myrtr.app
''';
