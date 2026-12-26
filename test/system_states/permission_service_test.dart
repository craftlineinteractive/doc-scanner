import 'dart:async';

import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/features/system_states/data/permission_handler_service.dart';
import 'package:docscanner/features/system_states/domain/permission_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../helpers/fake_permission_platform.dart';

PermissionStatus _known(PermissionResult result) =>
    (result as PermissionKnown).status;

void main() {
  late FakePermissionPlatform phone;
  late AppLogger logger;
  late PermissionHandlerService service;

  setUp(() {
    phone = FakePermissionPlatform();
    logger = AppLogger(debugPrinter: (_) {});
    service = PermissionHandlerService(platform: phone, logger: logger);
  });

  test('maps every phone status', () async {
    const Map<ph.PermissionStatus, PermissionStatus> expected =
        <ph.PermissionStatus, PermissionStatus>{
          ph.PermissionStatus.denied: PermissionStatus.denied,
          ph.PermissionStatus.granted: PermissionStatus.granted,
          ph.PermissionStatus.restricted: PermissionStatus.restricted,
          ph.PermissionStatus.limited: PermissionStatus.limited,
          ph.PermissionStatus.permanentlyDenied:
              PermissionStatus.permanentlyDenied,
          ph.PermissionStatus.provisional: PermissionStatus.limited,
        };
    phone.explain = true;
    for (final ph.PermissionStatus raw in ph.PermissionStatus.values) {
      phone.current = raw;
      expect(_known(await service.status(AppPermission.camera)), expected[raw]);
      expect(
        _known(await service.request(AppPermission.camera)),
        expected[raw],
      );
    }
  });

  test('"denied" without a refusal means not asked yet', () async {
    expect(
      _known(await service.status(AppPermission.camera)),
      PermissionStatus.notAsked,
    );
    // The same answer to a real request is a refusal (dialog dismissed).
    expect(
      _known(await service.request(AppPermission.camera)),
      PermissionStatus.denied,
    );
  });

  test('photos never reach the phone and are never "granted"', () async {
    expect(
      _known(await service.status(AppPermission.photos)),
      PermissionStatus.notRequired,
    );
    expect(
      _known(await service.request(AppPermission.photos)),
      PermissionStatus.notRequired,
    );
    expect(phone.requests + phone.statusReads, 0);
  });

  test('two requests at once open one dialog; the next opens another', () async {
    final Completer<ph.PermissionStatus> dialog =
        Completer<ph.PermissionStatus>();
    phone.onRequest = () => dialog.future;
    final Future<PermissionResult> first = service.request(
      AppPermission.camera,
    );
    final Future<PermissionResult> second = service.request(
      AppPermission.camera,
    );
    dialog.complete(ph.PermissionStatus.granted);
    expect(_known(await first), PermissionStatus.granted);
    expect(_known(await second), PermissionStatus.granted);
    expect(phone.requests, 1);
    await service.request(AppPermission.camera);
    expect(phone.requests, 2);
  });

  test('a dropped request is settled and a late answer is ignored', () async {
    final Completer<ph.PermissionStatus> dropped =
        Completer<ph.PermissionStatus>();
    phone.onRequest = () => dropped.future;
    final Future<PermissionResult> request = service.request(
      AppPermission.camera,
    );
    await service.settlePendingRequest();
    expect(_known(await request), PermissionStatus.denied);

    phone.answer(ph.PermissionStatus.granted);
    final Future<PermissionResult> next = service.request(
      AppPermission.camera,
    );
    dropped.complete(ph.PermissionStatus.permanentlyDenied);
    expect(_known(await next), PermissionStatus.granted);
    await service.settlePendingRequest();
  });

  test('errors are failures, never grants, and log only a code', () async {
    phone
      ..statusError = PlatformException(code: 'x', message: 'private text')
      ..requestError = PlatformException(code: 'y', message: 'private text');
    expect(
      await service.status(AppPermission.camera),
      isA<PermissionFailed>(),
    );
    expect(
      await service.request(AppPermission.camera),
      isA<PermissionFailed>(),
    );
    phone.requestError = null;
    expect(
      await service.request(AppPermission.camera),
      isA<PermissionKnown>(),
    );
    expect(logger.recentEntries, hasLength(2));
    for (final LogEntry entry in logger.recentEntries) {
      expect('${entry.message} ${entry.fields}', isNot(contains('private')));
    }
  });

  test('the in-memory version follows its scripted answer', () async {
    final InMemoryPermissionService memory = InMemoryPermissionService(
      answer: PermissionStatus.denied,
    );
    expect(memory.asksUser, isFalse);
    expect(
      _known(await memory.status(AppPermission.camera)),
      PermissionStatus.notAsked,
    );
    expect(
      _known(await memory.request(AppPermission.camera)),
      PermissionStatus.denied,
    );
    memory.answer = PermissionStatus.granted;
    expect(
      _known(await memory.request(AppPermission.camera)),
      PermissionStatus.granted,
    );
    final InMemoryPermissionService blocked = InMemoryPermissionService(
      initial: <AppPermission, PermissionStatus>{
        AppPermission.camera: PermissionStatus.permanentlyDenied,
      },
    );
    expect(
      _known(await blocked.request(AppPermission.camera)),
      PermissionStatus.permanentlyDenied,
    );
  });
}
