import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import 'app_state.dart';
import 'screens/splash_screen.dart';
import 'services/local_notifications_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ServiceLocator.initialize();
  await LocalNotificationsService.instance.init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppState(ServiceLocator.backend),
        ),
        ChangeNotifierProvider.value(
          value: ServiceLocator.connectivity,
        ),
      ],
      child: const YallaEatApp(),
    ),
  );
}

class YallaEatApp extends StatelessWidget {
  const YallaEatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        LocaleController.instance,
      ]),
      builder: (context, _) {
        return MaterialApp(
          title: AppConfig.brandName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: ThemeController.instance.mode,
          locale: LocaleController.instance.flutterLocale,
          supportedLocales: const [Locale('ar'), Locale('fr')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return Directionality(
              textDirection: LocaleController.instance.textDirection,
              child: ListenableBuilder(
                listenable: ServiceLocator.connectivity,
                builder: (context, _) {
                  final showBanner = !ServiceLocator.connectivity.isOnline;
                  return Column(
                    children: [
                      const OfflineBanner(),
                      Expanded(
                        child: MediaQuery(
                          data: showBanner
                              ? media.removePadding(removeTop: true)
                              : media,
                          child: child ?? const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
