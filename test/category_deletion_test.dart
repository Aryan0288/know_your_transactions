// Firestore interfaces are faked only for deterministic in-memory checks.
// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/service/category_usage_service.dart';

typedef Row = Map<String, dynamic>;

class _Store extends Fake implements FirebaseFirestore {
  final rows = <String, Row>{};
  void Function()? afterQuery;
  final denied = <String>{};

  @override
  CollectionReference<Row> collection(String path) => _Collection(this, path);
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> action, {
    Duration? timeout,
    int? maxAttempts,
  }) async {
    final tx = _Transaction(this);
    final value = await action(tx);
    tx.commit();
    return value;
  }
}

class _Collection extends Fake implements CollectionReference<Row> {
  @override
  final _Store firestore;
  @override
  final String path;
  _Collection(this.firestore, this.path);
  @override
  DocumentReference<Row> doc([String? id]) => _Doc(firestore, '$path/$id');
  @override
  Query<Row> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) => _Query(firestore, path, field, isEqualTo, arrayContains);
}

class _Doc extends Fake implements DocumentReference<Row> {
  @override
  final _Store firestore;
  @override
  final String path;
  _Doc(this.firestore, this.path);
  @override
  Future<void> set(Row data, [SetOptions? options]) async {
    firestore.rows[path] = {...?firestore.rows[path], ...data};
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    firestore.rows[path]!.addAll(data.cast<String, dynamic>());
  }

  @override
  String get id => path.split('/').last;
  @override
  CollectionReference<Row> get parent =>
      _Collection(firestore, path.substring(0, path.lastIndexOf('/')));
  @override
  CollectionReference<Row> collection(String child) =>
      _Collection(firestore, '$path/$child');
  @override
  Future<DocumentSnapshot<Row>> get([GetOptions? options]) async => _Read<Row>(
    firestore.rows[path] == null ? null : {...firestore.rows[path]!},
  );
}

class _Read<T> extends Fake implements DocumentSnapshot<T> {
  final T? value;
  _Read(this.value);
  @override
  T? data() => value;
  @override
  bool get exists => value != null;
}

class _Snapshot extends _Read<Row> implements QueryDocumentSnapshot<Row> {
  @override
  final DocumentReference<Row> reference;
  _Snapshot(this.reference, Row row) : super(row);
  @override
  String get id => reference.id;
  @override
  Row data() => value!;
}

class _Query extends Fake implements Query<Row> {
  final _Store store;
  final String path;
  final Object field;
  final Object? equals, contains;
  _Query(this.store, this.path, this.field, this.equals, this.contains);
  @override
  Future<QuerySnapshot<Row>> get([GetOptions? options]) async {
    if (store.denied.contains(path))
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    final docs = <QueryDocumentSnapshot<Row>>[];
    for (final entry in store.rows.entries) {
      if (!entry.key.startsWith('$path/') ||
          entry.key.substring(path.length + 1).contains('/'))
        continue;
      final value = entry.value[field];
      if (contains == null
          ? value == equals
          : value is List && value.contains(contains)) {
        docs.add(_Snapshot(_Doc(store, entry.key), {...entry.value}));
      }
    }
    store.afterQuery?.call();
    return _Result(docs);
  }
}

class _Result extends Fake implements QuerySnapshot<Row> {
  @override
  final List<QueryDocumentSnapshot<Row>> docs;
  _Result(this.docs);
}

class _Transaction extends Fake implements Transaction {
  final _Store store;
  final writes = <String, Row>{};
  final deleted = <String>{};
  _Transaction(this.store);
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> doc,
  ) async {
    final row = store.rows[doc.path];
    return _Read<T>(row == null ? null : {...row} as T);
  }

  @override
  Transaction delete(DocumentReference doc) {
    deleted.add(doc.path);
    return this;
  }

  @override
  Transaction set<T>(DocumentReference<T> doc, T data, [SetOptions? options]) {
    writes[doc.path] = {...?store.rows[doc.path], ...data as Row};
    return this;
  }

  @override
  Transaction update(DocumentReference doc, Map<Object, Object?> data) {
    if (!store.rows.containsKey(doc.path)) throw StateError('Missing document');
    writes[doc.path] = {
      ...store.rows[doc.path]!,
      ...data.cast<String, dynamic>(),
    };
    return this;
  }

  void commit() {
    for (final entry in writes.entries) {
      for (final key in ['usageRevision', 'categoryRevision']) {
        if (entry.value[key] is FieldValue)
          entry.value[key] = (store.rows[entry.key]?[key] as int? ?? 0) + 1;
      }
      if (entry.value['usageLocations'] is FieldValue) {
        entry.value['usageLocations'] = {
          ...List<String>.from(store.rows[entry.key]?['usageLocations'] ?? []),
          for (final path in writes.keys.where(
            (path) => path.contains('/transactions/'),
          ))
            path.substring(0, path.lastIndexOf('/')),
        }.toList();
      }
    }
    store.rows.addAll(writes);
    for (final path in deleted) {
      store.rows.remove(path);
    }
  }
}

void main() {
  late _Store store;
  late CategoryUsageService service;
  final category = CategoryModel(
    id: 'custom',
    name: 'Gym',
    iconCodePoint: Icons.category.codePoint,
    colorValue: Colors.teal.toARGB32(),
    iconKey: 'gym',
  );
  const source = 'users/u/categories/custom';
  Row payment() => TransactionModel(
    id: 't',
    amount: 80,
    description: 'Gym',
    categoryId: 'custom',
    categoryName: 'Gym',
    iconCodePoint: Icons.category.codePoint,
    colorValue: Colors.teal.toARGB32(),
    date: DateTime(2026, 11, 18),
    userId: 'u',
    categoryGroupId: '',
  ).toMap();
  setUp(() {
    store = _Store();
    service = CategoryUsageService(store, 'u', {'food', 'other'});
    store.rows['users/u'] = {};
    store.rows[source] = {...category.toMap(), 'usageTracked': true};
  });

  test('Cash income and wages retain their built-in save behaviour', () async {
    for (final id in ['cash', 'cat_wages']) {
      final builtIn = CategoryModel(
        id: id,
        name: id,
        iconCodePoint: 1,
        colorValue: 1,
      );
      await service.writeTransaction(_Doc(store, 'users/u/transactions/$id'), {
        ...payment(),
        'categoryId': id,
      }, builtIn);
      expect(store.rows['users/u/transactions/$id']!['amount'], 80);
    }
  });

  test(
    'Batch writes register custom usage and reject deleted categories atomically',
    () async {
      final writes = [
        (_Doc(store, 'users/u/transactions/a'), payment()),
        (_Doc(store, 'users/u/transactions/b'), payment()),
      ];
      await service.writeBatch(writes);
      await expectLater(
        service.deleteUnused(category),
        throwsA(isA<CategoryInUseException>()),
      );
      expect((await service.transactions(category)).length, 2);
      store.rows.remove(source);
      await expectLater(
        service.writeBatch([
          (_Doc(store, 'users/u/transactions/c'), payment()),
        ]),
        throwsA(isA<CategoryUpdateException>()),
      );
      expect(store.rows.containsKey('users/u/transactions/c'), false);
    },
  );

  test(
    'Empty custom category deletes; a used category preserves both records',
    () async {
      await service.writeTransaction(
        _Doc(store, 'users/u/transactions/t'),
        payment(),
        category,
      );
      expect(store.rows[source]!['usageLocations'], ['users/u/transactions']);
      await expectLater(
        service.deleteUnused(category),
        throwsA(isA<CategoryInUseException>()),
      );
      expect(store.rows['users/u/transactions/t']!['amount'], 80);
      store.rows['users/u/transactions/t']!['categoryId'] = 'other';
      await service.deleteUnused(category);
      expect(store.rows.containsKey(source), false);
      expect(store.rows['users/u/transactions/t']!['amount'], 80);
    },
  );

  test(
    'A transaction arriving during the deletion check blocks deletion',
    () async {
      store.rows[source]!.addAll({
        'usageRevision': 0,
        'usageLocations': ['users/u/transactions'],
      });
      store.afterQuery = () {
        store.afterQuery = null;
        store.rows[source]!['usageRevision'] = 1;
        store.rows['users/u/transactions/t'] = payment();
      };
      await expectLater(
        service.deleteUnused(category),
        throwsA(isA<CategoryInUseException>()),
      );
      expect(store.rows.containsKey(source), true);
    },
  );

  test('A deleted category rejects a new payment atomically', () async {
    await service.deleteUnused(category);
    await expectLater(
      service.writeTransaction(
        _Doc(store, 'users/u/transactions/t'),
        payment(),
        category,
      ),
      throwsA(isA<CategoryUpdateException>()),
    );
    expect(store.rows.containsKey('users/u/transactions/t'), false);
  });

  test(
    'Defaults, non-admin group deletion and unverifiable usage stay protected',
    () async {
      await expectLater(
        service.deleteUnused(
          CategoryModel(
            id: 'food',
            name: 'Food',
            iconCodePoint: 1,
            colorValue: 1,
          ),
        ),
        throwsA(isA<CategoryUpdateException>()),
      );
      final group = CategoryModel(
        id: 'custom',
        name: 'Gym',
        groupId: 'g',
        iconCodePoint: 1,
        colorValue: 1,
      );
      store.rows['groups/g'] = {
        'adminId': 'someone',
        'members': ['u', 'someone'],
      };
      store.rows['groups/g/categories/custom'] = {'usageTracked': true};
      await expectLater(
        service.deleteUnused(group),
        throwsA(isA<CategoryUpdateException>()),
      );
      store.rows['groups/g']!['adminId'] = 'u';
      await service.deleteUnused(group);
      expect(store.rows.containsKey('groups/g/categories/custom'), false);
      store.rows[source]!.addAll({
        'usageLocations': ['users/u/transactions'],
      });
      store.denied.add('users/u/transactions');
      await expectLater(
        service.deleteUnused(category),
        throwsA(isA<FirebaseException>()),
      );
      expect(store.rows.containsKey(source), true);
    },
  );

  test(
    'Legacy group usage and references in a second space are handled conservatively',
    () async {
      final group = CategoryModel(
        id: 'custom',
        name: 'Gym',
        groupId: 'g',
        iconCodePoint: 1,
        colorValue: 1,
      );
      store.rows['groups/g'] = {
        'adminId': 'u',
        'members': ['u', 'friend'],
      };
      store.rows['groups/g/categories/custom'] = {};
      await expectLater(
        service.deleteUnused(group),
        throwsA(isA<CategoryUpdateException>()),
      );
      store.rows[source]!.addAll({
        'usageLocations': ['groups/g/transactions'],
      });
      store.rows['groups/g/transactions/t'] = {...payment(), 'groupId': 'g'};
      await expectLater(
        service.deleteUnused(category),
        throwsA(isA<CategoryInUseException>()),
      );
      expect((await service.transactions(category)).single.groupId, 'g');
    },
  );
}
