/// SandboxView for Android: a web view that holds the same locked iframe as the
/// website, and passes its messages on to the app.
library;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Loads a page out of sight, and returns the first message that it sends. Null
/// when there is none in time. The page has a real size, because some checks of
/// the challenges measure things.
Future<Object?> runInSandbox(
  String html, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  if (WebViewPlatform.instance == null) return null; // the automated tests
  final result = Completer<Object?>();
  final controller = WebViewController();
  await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
  await controller.addJavaScriptChannel(
    'Koderz',
    onMessageReceived: (message) {
      if (!result.isCompleted) result.complete(jsonDecode(message.message));
    },
  );
  await controller.loadHtmlString(
    _wrap(html, 'allow-scripts', size: 'width:800px;height:600px'),
  );
  try {
    return await result.future.timeout(timeout, onTimeout: () => null);
  } finally {
    controller.loadHtmlString('').ignore(); // stops the code
  }
}

/// The page of the web view: the locked iframe, and a script that passes its
/// messages on.
String _wrap(
  String html,
  String sandbox, {
  String size = 'width:100%;height:100%',
}) =>
    '''
<!DOCTYPE html>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>html,body{margin:0;height:100%}iframe{$size;border:0;display:block}</style>
<script>
addEventListener("message", event => {
  const frame = document.querySelector("iframe");
  const text = JSON.stringify(event.data);
  if (frame && event.source === frame.contentWindow && text) Koderz.postMessage(text);
});
</script>
<iframe sandbox="$sandbox" srcdoc="${const HtmlEscape().convert(html)}"></iframe>''';

class SandboxView extends StatefulWidget {
  const SandboxView({
    super.key,
    required this.html,
    this.allowModals = false,
    this.onMessage,
  });

  /// A new text loads a new page. To run the same text again, change the key.
  final String html;

  /// Lets the page use alert().
  final bool allowModals;

  /// Gets what the page sends with parent.postMessage().
  final ValueChanged<Object?>? onMessage;

  @override
  State<SandboxView> createState() => _SandboxViewState();
}

class _SandboxViewState extends State<SandboxView> {
  WebViewController? _controller;

  @override
  void initState() {
    super.initState();
    // The automated tests have no web view.
    if (WebViewPlatform.instance == null) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'Koderz',
        onMessageReceived: (message) =>
            widget.onMessage?.call(jsonDecode(message.message)),
      );
    _load();
  }

  @override
  void didUpdateWidget(SandboxView old) {
    super.didUpdateWidget(old);
    if (old.html != widget.html) _load();
  }

  void _load() => _controller?.loadHtmlString(
    _wrap(
      widget.html,
      widget.allowModals ? 'allow-scripts allow-modals' : 'allow-scripts',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return controller == null
        ? const ColoredBox(color: Colors.white, child: SizedBox.expand())
        : WebViewWidget(controller: controller);
  }
}
