import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MofatshApp());
}

class MofatshApp extends StatelessWidget {
  const MofatshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'com.mofatsh.app',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey,
      ),
      home: const SecretGateScreen(),
    );
  }
}

class SecretGateScreen extends StatefulWidget {
  const SecretGateScreen({super.key});

  @override
  State<SecretGateScreen> createState() => _SecretGateScreenState();
}

class _SecretGateScreenState extends State<SecretGateScreen> {
  static const MethodChannel _transferChannel =
      MethodChannel('com.mofatsh.app/video_transfer');

  // ملاحظة: تخزين المفاتيح كنص ثابت داخل التطبيق لا يوفر حماية أمنية عالية
  static const String _secretKey = r'K#7!mP9@zL2$vX5&qR8^nT4~wB6%yH1';

  // تأكد من مطابقة الأسماء الفعلية داخل مجلد assets (مثلاً Tow.mp4 أم Two.mp4)
  static const List<String> _videoFiles = <String>[
    'One.mp4',
    'Tow.mp4',
  ];

  final TextEditingController _passwordController = TextEditingController();

  bool _isTransferring = false;
  bool _obscurePassword = true;
  bool _isError = false;
  String _statusMessage = '';

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _updateStatus(String message, {required bool isError}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _statusMessage = message;
      _isError = isError;
    });
  }

  Future<void> _startTransfer() async {
    if (_isTransferring) {
      return;
    }

    if (_passwordController.text != _secretKey) {
      _updateStatus('الباسورد غير صحيح', isError: true);
      return;
    }

    setState(() {
      _isTransferring = true;
      _isError = false;
      _statusMessage = 'جاري تجهيز ونقل الفيديوهين إلى Download...';
    });

    try {
      for (final String fileName in _videoFiles) {
        if (!mounted) {
          return;
        }
        _updateStatus('جاري نقل $fileName ...', isError: false);

        // نرسل المسار المنطقي للـ asset ليقوم كود الأندرويد بتحويله عبر FlutterLoader.getLookupKeyForAsset
        final bool? copied = await _transferChannel.invokeMethod<bool>(
          'exportAssetToDownloads',
          <String, dynamic>{
            'assetKey': 'assets/$fileName',
            'fileName': fileName,
            'mimeType': 'video/mp4',
          },
        );

        if (copied != true) {
          throw PlatformException(
            code: 'COPY_FAILED',
            message: 'فشل نسخ الملف $fileName',
          );
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _isTransferring = false;
        _isError = false;
        _statusMessage = 'تم نقل الفيديوهات إلى Download بنجاح';
      });
    } on PlatformException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isTransferring = false;
        _isError = true;
        _statusMessage = 'تعذر النقل: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isTransferring = false;
        _isError = true;
        _statusMessage = 'حدث خطأ غير متوقع: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('تسجيل الدخول'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                enabled: !_isTransferring,
                textAlign: TextAlign.center,
                onSubmitted: (_) => _startTransfer(),
                decoration: InputDecoration(
                  hintText: 'اكتب الباسورد',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: _isTransferring
                        ? null
                        : () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: const BorderSide(
                      color: Colors.blueGrey,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isTransferring ? null : _startTransfer,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  child: _isTransferring
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text(
                          'تأكيد',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              if (_statusMessage.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _isError ? Colors.red.shade700 : Colors.black87,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
