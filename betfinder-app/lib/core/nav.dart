// Navigation seam. This is the ONLY place you need to touch to plug the screens into your own router.
//
// Every tap in the UI that moves between screens calls go('<route>') with one of:
//   'landing' | 'home' | 'listing' | 'profile' | 'notif' | 'search' | 'favorites' | 'chat' | 'location'
//
// Default (standalone demo): go() just swaps the screen shown by YenebetApp.
// Wired into your app:       set  onNavigate = (route) { ... }  once at startup and go() will call
//                            your handler instead. The UI itself does not change either way.
import 'package:flutter/material.dart';

final route = ValueNotifier<String>('landing');

/// Optional hook. When non-null, go() calls this instead of changing [route].
void Function(String route)? onNavigate;

void go(String r) {
  final h = onNavigate;
  if (h != null) {
    h(r);
  } else {
    route.value = r;
  }
}
