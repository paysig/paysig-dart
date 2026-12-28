import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
String signRequest(String secret,String timestamp,String nonce,String method,String path,String body,String idempotencyKey)=>Hmac(sha256,utf8.encode(secret)).convert(utf8.encode([timestamp,nonce,method,path,sha256.convert(utf8.encode(body)).toString(),idempotencyKey].join('\n'))).toString();
class PaySig {
 final String _key,_secret;
 PaySig(this._key,this._secret){if(!RegExp(r'^ps_pk_[a-f0-9]{48}$').hasMatch(_key)||_secret.length<16)throw ArgumentError('Configure project credentials');}
 Future<Map<String,dynamic>> request(String method,String path,{String body='',String idempotencyKey=''}) async {
  if(!['GET','POST'].contains(method)||!RegExp(r'^/api/v2/(checkouts|invoices)(/[a-fA-F0-9-]{36})?$').hasMatch(path)||utf8.encode(body).length>32768)throw ArgumentError('Invalid API request');
  if(method=='GET'&&(body.isNotEmpty||idempotencyKey.isNotEmpty))throw ArgumentError('GET must have empty body and key');
  if(method=='POST'&&!RegExp(r'^[!-~]{1,100}$').hasMatch(idempotencyKey))throw ArgumentError('Save a stable idempotency key');
  final random=Random.secure(),nonce=List.generate(16,(_)=>random.nextInt(256).toRadixString(16).padLeft(2,'0')).join(),ts=(DateTime.now().millisecondsSinceEpoch~/1000).toString();
  final request=http.Request(method,Uri.parse('https://paysig.io$path'))..followRedirects=false;
  request.headers.addAll({'Content-Type':'application/json','PaySig-Key':_key,'PaySig-Timestamp':ts,'PaySig-Nonce':nonce,'PaySig-Signature':signRequest(_secret,ts,nonce,method,path,body,idempotencyKey)});
  if(method=='POST'){request.headers['Idempotency-Key']=idempotencyKey;request.body=body;}
  final client=http.Client();
  try{return await (() async {final response=await client.send(request);if(response.statusCode<200||response.statusCode>=300)throw StateError('PaySig HTTP ${response.statusCode}');final bytes=<int>[];await for(final chunk in response.stream){if(bytes.length+chunk.length>262144)throw StateError('Response too large');bytes.addAll(chunk);}return jsonDecode(utf8.decode(bytes)) as Map<String,dynamic>;})().timeout(const Duration(seconds:25));}finally{client.close();}
 }
 Future<Map<String,dynamic>> createCheckout(String amountUsd,String reference,String key)=>request('POST','/api/v2/checkouts',body:jsonEncode({'amount_usd':amountUsd,'order_reference':reference}),idempotencyKey:key);
 Future<Map<String,dynamic>> getCheckout(String id)=>request('GET','/api/v2/checkouts/${_uuid(id)}');
 Future<Map<String,dynamic>> listInvoices()=>request('GET','/api/v2/invoices');
 Future<Map<String,dynamic>> getInvoice(String id)=>request('GET','/api/v2/invoices/${_uuid(id)}');
 Future<Map<String,dynamic>> createInvoice(String assetId,String amount,String key)=>request('POST','/api/v2/invoices',body:jsonEncode({'assetId':assetId,'amount':amount}),idempotencyKey:key);
 String _uuid(String id){if(!RegExp(r'^[a-fA-F0-9]{8}(-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$').hasMatch(id))throw ArgumentError('Invalid ID');return id;}
}
