import 'dart:io';
import 'package:paysig_server/paysig_server.dart';
Future<void> main() async {
 final client = PaySig(Platform.environment['PAYSIG_API_KEY']!, Platform.environment['PAYSIG_API_SECRET']!);
 final checkout = await client.createCheckout('25.00', 'ORDER-1001', 'checkout-ORDER-1001');
 // Persist id and checkout_url in your order database.
 final status = await client.getCheckout(checkout['id'] as String);
 print(status['status']);
}
