import 'package:web/web.dart' as web;

void reloadPage() => web.window.location.reload();

/// Safari on an iPhone or iPad, not yet opened from the home screen.
bool get isIosBrowserNotInstalled {
  final agent = web.window.navigator.userAgent;
  // iPadOS reports itself as a Mac; touch support tells them apart.
  final isIos = RegExp('iPhone|iPad|iPod').hasMatch(agent) ||
      (agent.contains('Macintosh') && web.window.navigator.maxTouchPoints > 1);
  if (!isIos) return false;
  final standalone =
      web.window.matchMedia('(display-mode: standalone)').matches;
  return !standalone;
}
