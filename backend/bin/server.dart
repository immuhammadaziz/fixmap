import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:fixmap_backend/router.dart';
import 'package:fixmap_backend/security.dart';
import 'package:fixmap_backend/spatial.dart';
import 'package:fixmap_backend/store.dart';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;
  final projectId = Platform.environment['FIREBASE_PROJECT_ID'] ?? 'utilitarian-subject-n3zd3';
  final databaseId = Platform.environment['FIRESTORE_DATABASE_ID'] ?? 'fixmap-db';
  final pilotPath = Platform.environment['PILOT_DATA_PATH'] ?? 'pilot-district.json';
  final dataDir = Platform.environment['DATA_DIR'] ?? 'data';

  final pilot = PilotData.load(pilotPath);
  final store = BackendStore(
    pilot: pilot,
    projectId: projectId,
    databaseId: databaseId,
    dataDir: dataDir,
  );
  await store.init();

  final apiHandler = buildFixMapHandler(
    store: store,
    jwtVerifier: FirebaseJwtVerifier(projectId: projectId),
  );

  final publicDir = Directory('public');
  final Handler rootHandler = publicDir.existsSync()
      ? Cascade().add(apiHandler).add(_staticHandler(publicDir)).handler
      : apiHandler;

  final server = await io.serve(rootHandler, InternetAddress.anyIPv4, port);
  stdout.writeln(
    '[fixmap-backend] listening on http://${server.address.host}:${server.port} '
    '(${store.issues.length} issues, ${pilot.places.length} places)',
  );
}

Handler _staticHandler(Directory root) {
  return (Request req) async {
    var rel = req.url.path;
    if (rel.isEmpty || rel.endsWith('/')) rel = '${rel}index.html';
    final file = File('${root.path}/$rel');
    final target = file.existsSync() ? file : File('${root.path}/index.html');
    if (!target.existsSync()) return Response.notFound('Not found');
    final ext = target.path.split('.').last.toLowerCase();
    final ct = switch (ext) {
      'html' => 'text/html; charset=utf-8',
      'js' => 'application/javascript; charset=utf-8',
      'mjs' => 'application/javascript; charset=utf-8',
      'css' => 'text/css; charset=utf-8',
      'json' => 'application/json; charset=utf-8',
      'png' => 'image/png',
      'svg' => 'image/svg+xml',
      'wasm' => 'application/wasm',
      'ttf' || 'otf' => 'font/ttf',
      _ => 'application/octet-stream',
    };
    return Response.ok(target.readAsBytesSync(), headers: {'content-type': ct});
  };
}
