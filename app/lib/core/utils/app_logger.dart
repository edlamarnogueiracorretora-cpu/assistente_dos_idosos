import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

final appLogger = Logger(
  printer: PrettyPrinter(
    methodCount: 1,
    errorMethodCount: 5,
    lineLength: 80,
    colors: true,
    printEmojis: true,
    dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
  ),
  // Em produção, só loga erros
  level: kDebugMode ? Level.debug : Level.error,
  output: kDebugMode ? ConsoleOutput() : null,
);

extension LoggerX on Logger {
  void network(String msg, [Object? data]) =>
      kDebugMode ? d('[NET] $msg', error: data) : null;
}
