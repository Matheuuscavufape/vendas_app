import 'dart:async';

import 'package:cbl/cbl.dart';

Stream<List<T>> watchCouchbaseCollection<T>(
  AsyncCollection collection,
  Future<List<T>> Function() load,
) async* {
  final changes = collection.changes();
  final iterator = StreamIterator(changes);
  var nextChange = iterator.moveNext();
  try {
    await changes.listening;
    yield await load();
    while (await nextChange) {
      nextChange = iterator.moveNext();
      yield await load();
    }
  } finally {
    await iterator.cancel();
  }
}
