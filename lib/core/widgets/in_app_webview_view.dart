import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Generic in-app browser screen — loads [url] inside the app (via
/// webview_flutter) instead of handing off to an external browser, so
/// pages like Support keep the app's own chrome/back button.
class InAppWebViewView extends StatefulWidget {
  const InAppWebViewView({
    super.key,
    required this.url,
    this.title = '',
  });

  final String url;
  final String title;

  @override
  State<InAppWebViewView> createState() => _InAppWebViewViewState();
}

class _InAppWebViewViewState extends State<InAppWebViewView> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));

    // iOS's WKWebView already opens the native photo/file picker for
    // <input type="file"> without any extra wiring. Android's WebView does
    // not — it silently ignores the tap unless the host app implements
    // the file-chooser callback itself, which is what this does.
    if (Platform.isAndroid) {
      final androidController = _controller.platform as AndroidWebViewController;
      androidController.setOnShowFileSelector(_onShowFileSelector);
    }
  }

  Future<List<String>> _onShowFileSelector(FileSelectorParams params) async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    final path = result?.files.single.path;
    if (path == null) {
      return const [];
    }
    return [File(path).uri.toString()];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      // Without this, the app's edge-to-edge system UI mode lets the
      // WebView draw full-bleed, so a page with its own bottom-fixed input
      // bar (like the Support chat) ends up flush against the Android
      // gesture nav bar instead of sitting above it.
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading) const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
