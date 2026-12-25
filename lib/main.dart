import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/controller.dart';
import 'data/config.dart';
import 'data/files.dart';
import 'data/server.dart';
import 'ui/files_view.dart';
import 'ui/sharing.dart';
import 'ui/settings.dart';
import 'ui/strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // A new Flutter engine can reuse a process with a live native listener.
    await const Server().stop();
    final prefs = await SharedPreferences.getInstance();
    final root = Directory(
      p.join((await getApplicationDocumentsDirectory()).path, 'files'),
    );
    await root.create(recursive: true);
    final store = ConfigStore();
    final model = Controller(
      Library(root.path),
      prefs,
      await store.load(prefs),
      store: store,
    );
    runApp(Sharer(model));
  } catch (e) {
    debugPrint('Initialization failed: ${e.runtimeType}');
    final t = Strings(
      locales.indexOf(
        resolve(WidgetsBinding.instance.platformDispatcher.locale, locales),
      ),
    );
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: main,
              child: Text(
                t('Startup failed · Retry', '启动失败，点击重试', '啟動失敗，點選重試'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

ThemeData theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff6852ed),
        brightness: brightness,
      ).copyWith(
        surface: dark ? const Color(0xff1c2538) : Colors.white,
        primary: dark ? const Color(0xffc4baff) : const Color(0xff6046db),
        onSurface: dark ? const Color(0xffe6ecff) : const Color(0xff162341),
        onSurfaceVariant: dark
            ? const Color(0xffb1bdd4)
            : const Color(0xff5c6981),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark
        ? const Color(0xff101728)
        : const Color(0xfff6f6fc),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        letterSpacing: -.6,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: .14),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class Sharer extends StatelessWidget {
  const Sharer(this.model, {super.key});
  final Controller model;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (_, _) => MaterialApp(
      title: 'Sharer',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: model.theme,
      supportedLocales: locales,
      localeResolutionCallback: resolve,
      locale: locales.elementAtOrNull(model.language ?? locales.length),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Home(model),
    ),
  );
}

class Home extends StatefulWidget {
  const Home(this.model, {super.key});
  final Controller model;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int page = 0;
  late final AppLifecycleListener listener;
  void navigate(int i) {
    FocusScope.of(context).unfocus();
    setState(() => page = i);
  }

  @override
  void initState() {
    super.initState();
    widget.model.refresh();
    listener = AppLifecycleListener(
      onResume: widget.model.refresh,
      onDetach: widget.model.stop,
    );
  }

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final t = context.t;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: IndexedStack(
              index: page,
              children: [
                Sharing(model, navigate),
                FilesView(model.library, active: page == 1),
                Settings(model),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: navigate,
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: model.online,
              backgroundColor: const Color(0xff1fa683),
              child: const Icon(Icons.wifi_tethering_rounded),
            ),
            label: t.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder_rounded),
            label: t.files,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: t.settings,
          ),
        ],
      ),
    );
  }
}
