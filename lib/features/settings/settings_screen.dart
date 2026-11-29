import 'package:material_ui/material_ui.dart';
import 'package:sudoku/l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).settings)),
      body: const SizedBox.expand(),
    );
  }
}
