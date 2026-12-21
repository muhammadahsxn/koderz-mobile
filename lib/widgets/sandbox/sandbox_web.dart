/// SandboxView for the browser: a locked iframe, as on the website.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

@JS('JSON.stringify')
external String? _stringify(JSAny? value);

/// Whether a message came from [frame]. With `==` the debug build of
/// `flutter run` reads a property of the locked page, which the browser
/// refuses, so the message was lost and nothing ran.
bool _isFrom(web.MessageEvent event, web.HTMLIFrameElement frame) =>
    event.source.strictEquals(frame.contentWindow).toDart;

/// Loads a page out of sight, and returns the first message that it sends. Null
/// when there is none in time. The page has a real size, because some checks of
/// the challenges measure things.
Future<Object?> runInSandbox(
  String html, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  final frame = web.HTMLIFrameElement()
    ..setAttribute('sandbox', 'allow-scripts')
    ..title = 'Code runner'
    ..tabIndex = -1;
  frame.style.cssText =
      'position:fixed;left:-9999px;top:0;width:800px;height:600px;border:0';

  final result = Completer<Object?>();
  final listener = (web.MessageEvent event) {
    if (result.isCompleted || !_isFrom(event, frame)) return;
    final json = _stringify(event.data);
    if (json != null) result.complete(jsonDecode(json));
  }.toJS;
  web.window.addEventListener('message', listener);
  frame.srcdoc = html.toJS;
  web.document.body!.append(frame);
  try {
    return await result.future.timeout(timeout, onTimeout: () => null);
  } finally {
    web.window.removeEventListener('message', listener);
    frame.remove();
  }
}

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
  web.HTMLIFrameElement? _frame;
  late final JSFunction _listener = _receive.toJS;

  @override
  void initState() {
    super.initState();
    web.window.addEventListener('message', _listener);
  }

  @override
  void didUpdateWidget(SandboxView old) {
    super.didUpdateWidget(old);
    if (old.html != widget.html) _frame?.srcdoc = widget.html.toJS;
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _listener);
    super.dispose();
  }

  void _receive(web.MessageEvent event) {
    final frame = _frame;
    if (frame == null || !_isFrom(event, frame)) return;
    final json = _stringify(event.data);
    if (json != null) widget.onMessage?.call(jsonDecode(json));
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (element) {
      final frame = element as web.HTMLIFrameElement;
      // First the lock, then the page.
      frame.setAttribute(
        'sandbox',
        widget.allowModals ? 'allow-scripts allow-modals' : 'allow-scripts',
      );
      frame.title = 'Output';
      frame.style
        ..border = 'none'
        ..width = '100%'
        ..height = '100%'
        ..background = '#fff';
      frame.srcdoc = widget.html.toJS;
      _frame = frame;
    },
  );
}
