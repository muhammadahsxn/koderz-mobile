/// Loads the data of a page. Shows grey shapes while waiting, and a message
/// with "Try again" when it fails. When the user comes back from another
/// screen, the data is loaded again without the shapes, so progress is current.
library;

import 'package:material_ui/material_ui.dart';

import '../navigation.dart';
import '../services/api_client.dart';
import 'app_button.dart';
import 'form.dart';

class PageLoader<T> extends StatefulWidget {
  const PageLoader({
    super.key,
    required this.load,
    required this.skeleton,
    required this.builder,
    this.refreshOnReturn = true,
    this.frame,
  });

  final Future<T> Function() load;
  final Widget skeleton;

  /// [reload] fetches the data again.
  final Widget Function(BuildContext context, T data, VoidCallback reload)
  builder;

  /// Off for a quiz, which would otherwise get other questions.
  final bool refreshOnReturn;

  /// Puts the waiting shapes and the error on a page, for when [builder] makes
  /// the whole page itself.
  final Widget Function(Widget child)? frame;

  @override
  State<PageLoader<T>> createState() => _PageLoaderState<T>();
}

class _PageLoaderState<T> extends State<PageLoader<T>> with RouteAware {
  T? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && widget.refreshOnReturn) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _load();

  // Only the newest answer counts.
  int _request = 0;

  Future<void> _load() async {
    final request = ++_request;
    T? data;
    String? error;
    try {
      data = await widget.load();
    } on ApiException catch (problem) {
      error = problem.message;
    } catch (problem, stack) {
      debugPrint('Could not load the page: $problem\n$stack');
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted || request != _request) return;
    // A failed refresh keeps what is already on screen.
    if (error != null && _data != null) return;
    setState(() {
      _data = data;
      _error = error;
    });
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final error = _error;
    if (data != null) return widget.builder(context, data, _load);
    final frame = widget.frame ?? (child) => child;
    if (error == null) {
      return frame(Semantics(label: 'Loading...', child: widget.skeleton));
    }
    return frame(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErrorAlert(error),
          const SizedBox(height: 12),
          AppButton(
            'Try again',
            kind: ButtonKind.outline,
            small: true,
            onPressed: _retry,
          ),
        ],
      ),
    );
  }
}
