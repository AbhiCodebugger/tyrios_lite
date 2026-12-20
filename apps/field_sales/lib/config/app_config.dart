enum Flavor { dev, prod }

class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.appName,
    required this.baseUrl,
    required this.showDevTools,
  });

  final Flavor flavor;
  final String appName;
  final String baseUrl;
  final bool showDevTools;

  static const dev = AppConfig(
    flavor: Flavor.dev,
    appName: 'TYRIOS Dev',
    baseUrl: 'https://dev-api.tyrios.test',
    showDevTools: true,
  );

  static const prod = AppConfig(
    flavor: Flavor.prod,
    appName: 'TYRIOS Sales',
    baseUrl: 'https://api.tyrios.test',
    showDevTools: false,
  );
}
