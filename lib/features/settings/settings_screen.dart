import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/ads/ad_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<SettingsController>();
    final ads = context.watch<AdService>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: SafeArea(
        child: ListView(
          children: [
            _SectionTitle(l10n.settingsTheme),
            RadioGroup<ThemeMode>(
              groupValue: settings.themeMode,
              onChanged: (value) {
                if (value != null) settings.setThemeMode(value);
              },
              child: Column(
                children: [
                  for (final (mode, label) in [
                    (ThemeMode.system, l10n.settingsFollowSystem),
                    (ThemeMode.light, l10n.settingsThemeLight),
                    (ThemeMode.dark, l10n.settingsThemeDark),
                  ])
                    RadioListTile<ThemeMode>(
                      key: ValueKey('theme-${mode.name}'),
                      value: mode,
                      title: Text(label),
                    ),
                ],
              ),
            ),
            _SectionTitle(l10n.settingsLanguage),
            RadioGroup<AppLanguage>(
              groupValue: settings.language,
              onChanged: (value) {
                if (value != null) settings.setLanguage(value);
              },
              child: Column(
                children: [
                  for (final (language, label) in [
                    (AppLanguage.system, l10n.settingsFollowSystem),
                    // Language names are written in their own language.
                    (AppLanguage.uk, 'Українська'),
                    (AppLanguage.en, 'English'),
                  ])
                    RadioListTile<AppLanguage>(
                      key: ValueKey('language-${language.name}'),
                      value: language,
                      title: Text(label),
                    ),
                ],
              ),
            ),
            const Divider(height: 32),
            SwitchListTile(
              key: const ValueKey('show-errors'),
              title: Text(l10n.settingsShowErrors),
              subtitle: Text(l10n.settingsShowErrorsDescription),
              value: settings.showErrors,
              onChanged: settings.setShowErrors,
            ),
            // Where the law requires it, for example in the EEA, the user
            // must be able to change their ad consent at any time.
            if (ads.privacyOptionsRequired)
              ListTile(
                key: const ValueKey('privacy-options'),
                title: Text(l10n.settingsPrivacyOptions),
                subtitle: Text(l10n.settingsPrivacyOptionsDescription),
                onTap: ads.showPrivacyOptions,
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
