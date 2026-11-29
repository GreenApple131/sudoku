import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/services/shared_preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await openStore();
  runApp(SudokuApp(store: store));
}
