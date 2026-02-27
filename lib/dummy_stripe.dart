// lib/dummy_stripe.dart
// 🔥 Заглушка для условного импорта на Web
// Этот файл используется только когда приложение работает в браузере

/// Заглушка для stripe.Stripe на Web
class Stripe {
  static String? publishableKey;
  static String? merchantIdentifier;
  static String? urlScheme;

  static final Stripe instance = Stripe._();
  Stripe._();
}

/// Заглушка для SetupPaymentSheetParameters
class SetupPaymentSheetParameters {
  final String? paymentIntentClientSecret;
  final String? merchantDisplayName;
  final ThemeMode? style;

  SetupPaymentSheetParameters({
    this.paymentIntentClientSecret,
    this.merchantDisplayName,
    this.style,
  });
}

/// Заглушка для ThemeMode (дублируем из Flutter для совместимости)
enum ThemeMode { system, light, dark }

/// Заглушка для StripeException
class StripeException implements Exception {
  final String message;
  StripeException(this.message);
  @override
  String toString() => 'StripeException: $message';
}