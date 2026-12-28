import 'dart:async';
import 'dart:js_interop';
import 'package:latlong2/latlong.dart';

@JS('navigator.geolocation')
external _Geolocation? get _geolocation;

extension type _Geolocation(JSObject _) implements JSObject {
  external void getCurrentPosition(
    JSFunction success, [
    JSFunction? error,
    JSObject? options,
  ]);
}

extension type _Position(JSObject _) implements JSObject {
  external _Coords get coords;
}

extension type _Coords(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
}

Future<LatLng?> getCurrentLocation() async {
  final geo = _geolocation;
  if (geo == null) return null;

  final completer = Completer<LatLng?>();
  final onSuccess = ((_Position pos) {
    if (!completer.isCompleted) {
      completer.complete(LatLng(pos.coords.latitude, pos.coords.longitude));
    }
  }).toJS;
  final onError = ((JSAny? _) {
    if (!completer.isCompleted) {
      completer.complete(null);
    }
  }).toJS;

  try {
    geo.getCurrentPosition(onSuccess, onError);
    return await completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => null,
    );
  } catch (_) {
    return null;
  }
}
