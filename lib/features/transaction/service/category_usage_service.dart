import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/model_transaction.dart';

class CategoryInUseException implements Exception {
  final int count;
  CategoryInUseException(this.count);
}

bool transactionUsesCategory(
  TransactionModel transaction,
  CategoryModel category,
) {
  if (transaction.categoryId != category.id) return false;
  // Older rows lack source information. Preserve them as possible references.
  return transaction.categoryGroupId == null ||
      transaction.categoryGroupId == (category.groupId ?? '');
}

class CategoryUsageService {
  final FirebaseFirestore firestore;
  final String userId;
  final Set<String> fixedIds;

  CategoryUsageService(this.firestore, this.userId, Set<String> fixedIds)
    : fixedIds = {...fixedIds, 'cash', 'cat_wages'};

  DocumentReference<Map<String, dynamic>> owner(CategoryModel category) =>
      category.groupId == null
      ? firestore.collection('users').doc(userId)
      : firestore.collection('groups').doc(category.groupId);

  DocumentReference<Map<String, dynamic>> document(CategoryModel category) =>
      owner(category).collection('categories').doc(category.id);

  Future<void> writeTransaction(
    DocumentReference<Map<String, dynamic>> target,
    Map<String, dynamic> data,
    CategoryModel category, {
    bool update = false,
  }) async {
    if (fixedIds.contains(category.id)) {
      if (update) {
        await target.update(data);
      } else {
        await target.set(data);
      }
      return;
    }
    final reference = document(category);
    await firestore.runTransaction((tx) async {
      if (!(await tx.get(reference)).exists) {
        throw CategoryUpdateException(
          'This category was deleted. Choose another category.',
        );
      }
      if (update) {
        tx.update(target, data);
      } else {
        tx.set(target, data);
      }
      tx.update(reference, {
        'usageRevision': FieldValue.increment(1),
        'usageLocations': FieldValue.arrayUnion([target.parent.path]),
      });
    });
  }

  Future<void> writeBatch(
    List<(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>
    writes,
  ) async {
    final references = <DocumentReference<Map<String, dynamic>>, Set<String>>{};
    for (final (target, data) in writes) {
      final id = data['categoryId'] as String;
      if (fixedIds.contains(id)) continue;
      final scope = data['categoryGroupId'] as String?;
      final source = scope == null || scope.isEmpty
          ? firestore.collection('users').doc(userId)
          : firestore.collection('groups').doc(scope);
      references
          .putIfAbsent(source.collection('categories').doc(id), () => {})
          .add(target.parent.path);
    }
    if (references.isEmpty) {
      final batch = firestore.batch();
      for (final (target, data) in writes) {
        batch.set(target, data);
      }
      await batch.commit();
      return;
    }
    await firestore.runTransaction((tx) async {
      for (final reference in references.keys) {
        if (!(await tx.get(reference)).exists) {
          throw CategoryUpdateException(
            'This category was deleted. Choose another category.',
          );
        }
      }
      for (final (target, data) in writes) {
        tx.set(target, data);
      }
      for (final entry in references.entries) {
        tx.update(entry.key, {
          'usageRevision': FieldValue.increment(1),
          'usageLocations': FieldValue.arrayUnion(entry.value.toList()),
        });
      }
    });
  }

  Future<List<TransactionModel>> transactions(
    CategoryModel category, {
    Map<String, dynamic>? metadata,
  }) async {
    final data =
        metadata ??
        (await document(
          category,
        ).get(const GetOptions(source: Source.server))).data() ??
        {};
    final locations = <String>{
      ...List<String>.from(data['usageLocations'] ?? []),
    };
    if (data['usageTracked'] != true) {
      locations.add('users/$userId/transactions');
      final groups = await firestore
          .collection('groups')
          .where('members', arrayContains: userId)
          .get(const GetOptions(source: Source.server));
      locations.addAll(
        groups.docs.map((group) => 'groups/${group.id}/transactions'),
      );
      if (category.groupId != null)
        locations.add('groups/${category.groupId}/transactions');
    }
    final rows = <TransactionModel>[];
    for (final path in locations) {
      if (!RegExp(r'^(?:users|groups)/[^/]+/transactions$').hasMatch(path)) {
        throw CategoryUpdateException('Could not verify category usage.');
      }
      final snapshot = await firestore
          .collection(path)
          .where('categoryId', isEqualTo: category.id)
          .get(const GetOptions(source: Source.server));
      for (final doc in snapshot.docs) {
        final map = doc.data();
        if (path.startsWith('groups/')) map['groupId'] ??= path.split('/')[1];
        final row = TransactionModel.fromMap(map, doc.id);
        if (transactionUsesCategory(row, category)) rows.add(row);
      }
    }
    rows.sort((a, b) => b.date.compareTo(a.date));
    if (rows.isEmpty &&
        category.groupId != null &&
        data['usageTracked'] != true) {
      final group = await owner(
        category,
      ).get(const GetOptions(source: Source.server));
      if (List<String>.from(
        group.data()?['members'] ?? [],
      ).any((uid) => uid != userId)) {
        throw CategoryUpdateException(
          'Usage of this older group category cannot be fully verified. Deletion is blocked.',
        );
      }
    }
    return rows;
  }

  Future<void> deleteUnused(CategoryModel category) async {
    if (fixedIds.contains(category.id)) {
      throw CategoryUpdateException('Default categories are fixed.');
    }
    final reference = document(category), parent = owner(category);
    for (var attempt = 0; attempt < 4; attempt++) {
      final before = await reference.get(
        const GetOptions(source: Source.server),
      );
      if (!before.exists) return;
      final metadata = before.data()!;
      final rows = await transactions(category, metadata: metadata);
      if (rows.isNotEmpty) throw CategoryInUseException(rows.length);
      final deleted = await firestore.runTransaction((tx) async {
        final current = await tx.get(reference);
        final ownerData = (await tx.get(parent)).data() ?? {};
        if (!current.exists) return true;
        if (category.groupId != null &&
            ownerData['adminId'] != userId &&
            !List<String>.from(ownerData['admins'] ?? []).contains(userId)) {
          throw CategoryUpdateException(
            'Only group admins can delete group categories.',
          );
        }
        if (category.groupId != null &&
            metadata['usageTracked'] != true &&
            List<String>.from(
              ownerData['members'] ?? [],
            ).where((uid) => uid != userId).isNotEmpty) {
          throw CategoryUpdateException(
            'Usage of this older group category cannot be fully verified. Deletion is blocked.',
          );
        }
        if (current.data()!['usageRevision'] != metadata['usageRevision'])
          return false;
        tx.delete(reference);
        tx.set(parent, {
          'categoryRevision': FieldValue.increment(1),
        }, SetOptions(merge: true));
        return true;
      });
      if (deleted) return;
    }
    throw CategoryUpdateException('Category usage changed. Please try again.');
  }
}
