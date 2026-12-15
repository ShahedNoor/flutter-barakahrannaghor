import 'package:barakahrannaghor/src/imports/core_imports.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    Widget current = _buildMaterialApp(context);
    current = AppPlatformScope(
      style: AppPlatformStyle.material,
      child: current,
    );
    return ScreenUtilWrapper(child: current);
  }


  Widget _buildMaterialApp(BuildContext context) {
    return MaterialApp.router(
      title: 'বারাকাহ রান্নাঘর',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(primaryColorHex: '#C81E3A'),
      darkTheme: buildDarkTheme(primaryColorHex: '#C81E3A'),
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      builder: (context, child) {
        Widget current = child!;
        current = SkeletonWrapper(child: current);
        current = SessionListenerWrapper(child: current);
        return current;
      },
    );
  }
}
