class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;

  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.name,
  });
}

class CurrencyCatalog {
  static const List<CurrencyInfo> supportedCurrencies = [
    CurrencyInfo(code: 'UYU', symbol: r'$', name: 'Peso Uruguayo (UYU \$)'),
    CurrencyInfo(code: 'USD', symbol: r'U$S', name: 'Dólar Estadounidense (USD U\$S)'),
    CurrencyInfo(code: 'EUR', symbol: r'€', name: 'Euro (EUR €)'),
    CurrencyInfo(code: 'BRL', symbol: r'R$', name: 'Real Brasileño (BRL R\$)'),
    CurrencyInfo(code: 'ARS', symbol: r'\$', name: 'Peso Argentino (ARS \$)'),
    CurrencyInfo(code: 'MXN', symbol: r'\$', name: 'Peso Mexicano (MXN \$)'),
    CurrencyInfo(code: 'CLP', symbol: r'\$', name: 'Peso Chileno (CLP \$)'),
    CurrencyInfo(code: 'COP', symbol: r'\$', name: 'Peso Colombiano (COP \$)'),
    CurrencyInfo(code: 'GBP', symbol: r'£', name: 'Libra Esterlina (GBP £)'),
    CurrencyInfo(code: 'PEN', symbol: r'S/', name: 'Sol Peruano (PEN S/)'),
    CurrencyInfo(code: 'PYG', symbol: r'₲', name: 'Guaraní Paraguayo (PYG ₲)'),
  ];

  static CurrencyInfo findByCode(String code, {String defaultCode = 'UYU'}) {
    final clean = code.trim().toUpperCase();
    return supportedCurrencies.firstWhere(
      (c) => c.code == clean,
      orElse: () => supportedCurrencies.firstWhere(
        (c) => c.code == defaultCode,
        orElse: () => supportedCurrencies.first,
      ),
    );
  }
}
