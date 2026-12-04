import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/features/events/models/event_model.dart';
import 'package:split_bill_front/features/events/services/events_repository.dart';
import 'package:split_bill_front/features/notifications/pages/notifications_page.dart';

class _FakeEvents extends EventsRepository {
  _FakeEvents(this.result) : super(Dio());

  final Object result;

  @override
  Future<List<EventModel>> list(
      {String? viewerUserId,
      String? groupId,
      bool includeRemoved = false}) async {
    if (result is Exception) {
      throw result;
    }
    return result as List<EventModel>;
  }
}

DioException _error(int? status) {
  final options = RequestOptions(path: '/events');
  return DioException(
    requestOptions: options,
    type: status == null
        ? DioExceptionType.connectionError
        : DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status),
  );
}

void main() {
  final event = EventModel.fromJson(const {
    'id': 'e1',
    'groupId': 'g1',
    'name': '12/2026',
    'type': 'MONTHLY',
    'status': 'OPEN',
  });

  test('evento na lista do grupo está disponível', () async {
    expect(await isEventAvailable(_FakeEvents([event]), 'g1', 'e1'), isTrue);
  });

  test('evento excluído (fora da lista) não está', () async {
    expect(await isEventAvailable(_FakeEvents([event]), 'g1', 'e2'), isFalse);
  });

  test('grupo de onde saiu / excluído (servidor recusa) não está', () async {
    expect(
        await isEventAvailable(_FakeEvents(_error(400)), 'g1', 'e1'), isFalse);
    expect(
        await isEventAvailable(_FakeEvents(_error(403)), 'g1', 'e1'), isFalse);
  });

  test('sem conexão não decide: repassa o erro', () async {
    expect(() => isEventAvailable(_FakeEvents(_error(null)), 'g1', 'e1'),
        throwsA(isA<DioException>()));
  });

  test('entrou no grupo: eventos do grupo, sem evento os participantes',
      () async {
    expect(await joinedGroupDestination(_FakeEvents([event]), 'g1'),
        GroupDestination.events);
    expect(await joinedGroupDestination(_FakeEvents(<EventModel>[]), 'g1'),
        GroupDestination.members);
    expect(await joinedGroupDestination(_FakeEvents(_error(400)), 'g1'),
        GroupDestination.unavailable);
  });
}
