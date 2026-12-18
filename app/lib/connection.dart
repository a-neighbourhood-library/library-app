import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tells whether the phone is online. Tests replace it.
final connectionCheckProvider = Provider<Future<bool> Function()>(
  (ref) => _isOnline,
);

Future<bool> _isOnline() async {
  try {
    final addresses = await InternetAddress.lookup(
      'example.com',
    ).timeout(const Duration(seconds: 5));
    return addresses.isNotEmpty;
  } on SocketException {
    return false;
  } on TimeoutException {
    return false;
  }
}
