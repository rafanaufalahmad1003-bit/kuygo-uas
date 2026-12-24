import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Menampilkan halaman Midtrans Snap (redirect_url) di dalam aplikasi.
///
/// Mengembalikan `true` lewat Navigator.pop bila halaman finish Midtrans
/// terdeteksi; `false`/null bila pengguna menutup sebelum selesai.
class MidtransWebViewScreen extends StatefulWidget {
  final String redirectUrl;

  const MidtransWebViewScreen({super.key, required this.redirectUrl});

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  static const Color _navy = Color(0xFF0B2D5B);

  late final WebViewController _controller;
  bool _loading = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (_isFinishUrl(url)) _complete();
          },
          onNavigationRequest: (request) {
            if (_isFinishUrl(request.url)) {
              _complete();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
  }

  bool _isFinishUrl(String url) => url.contains('kuygo.id/payment-finish');

  void _complete() {
    if (_finished) return;
    _finished = true;
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: const Text('Pembayaran Midtrans'),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const LinearProgressIndicator(color: _navy),
        ],
      ),
    );
  }
}
