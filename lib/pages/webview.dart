import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../config.dart';

class SimpleWebViewPage extends StatefulWidget {
  final String url;

  const SimpleWebViewPage({super.key, required this.url});

  @override
  State<SimpleWebViewPage> createState() => _SimpleWebViewPageState();
}

class _SimpleWebViewPageState extends State<SimpleWebViewPage> {
  late final WebViewController controller;
  double loadingProgress = 0.0;
  bool hasError = false;

  void _showError(String message) {
    setState(() {
      hasError = true;
      loadingProgress = 1.0;
    });
    debugPrint(message);
  }

  bool _isAllowedUrl(String url) {
    final uri = Uri.parse(url);
    return uri.toString().startsWith(baseUrl);
  }

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          // onNavigationRequest: (NavigationRequest request) {
          //   if (!_isAllowedUrl(request.url)) {
          //     _showError('Redirección no permitida: ${request.url}');
          //     return NavigationDecision.prevent;
          //   }
          //   return NavigationDecision.navigate;
          // },
          onPageFinished: (String url) {
            setState(() {
              loadingProgress = 1.0;
            });
          },
          onPageStarted: (String url) {
            setState(() {
              loadingProgress = 0.0;
              hasError = false;
            });
          },
          onProgress: (int progress) {
            setState(() {
              loadingProgress = progress / 100.0;
            });
          },
          onHttpError: (HttpResponseError error) {
            final statusCode = error.response?.statusCode ?? 0;
            if (statusCode >= 400) {
              _showError('Error HTTP: $statusCode');
            }
          },
          onWebResourceError: (WebResourceError error) {
            final isMainFrame = error.isForMainFrame ?? true;
            if (isMainFrame) {
              _showError('Error de carga: ${error.description}');
            }
          },
        ),
      );

    // Configuraciones de rendimiento
    controller.setUserAgent(
      'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    );

    // Habilitar caché y almacenamiento
    controller.runJavaScript('''
      if (typeof(Storage) !== "undefined") {
        localStorage.setItem("cacheEnabled", "true");
      }
    ''');

    // Cargar la URL
    controller.loadRequest(
      Uri.parse(widget.url),
      headers: {'Cache-Control': 'max-age=3600'},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (loadingProgress < 1.0)
              LinearProgressIndicator(
                value: loadingProgress,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            Expanded(
              child: hasError
                  ? ErrorView(
                      onRetry: () {
                        setState(() {
                          hasError = false;
                          loadingProgress = 0.0;
                        });
                        controller.loadRequest(
                          Uri.parse(widget.url),
                          headers: {'Cache-Control': 'max-age=3600'},
                        );
                      },
                    )
                  : WebViewWidget(controller: controller),
            ),
          ],
        ),
      ),
    );
  }
}
