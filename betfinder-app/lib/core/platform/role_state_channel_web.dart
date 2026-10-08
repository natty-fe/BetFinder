import 'dart:js_interop';

@JS('BroadcastChannel')
extension type _BrowserBroadcastChannel._(JSObject _) implements JSObject {
  external factory _BrowserBroadcastChannel(String name);
  external set onmessage(JSFunction? callback);
  external void postMessage(JSAny? message);
  external void close();
}

class RoleStateChannel {
  final _BrowserBroadcastChannel _channel =
      _BrowserBroadcastChannel('betfinder-role-state');
  JSFunction? _callback;

  void listen(void Function() onChanged) {
    _callback ??= ((JSAny? _) => onChanged()).toJS;
    _channel.onmessage = _callback;
  }

  void notifyChanged() {
    _channel.postMessage('profile-role-state-changed'.toJS);
  }

  void dispose() {
    _channel.onmessage = null;
    _callback = null;
    _channel.close();
  }
}
