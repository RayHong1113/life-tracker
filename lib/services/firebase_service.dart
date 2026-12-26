import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/activity_category.dart';
import '../models/activity_label.dart';
import '../models/activity_log.dart';
import 'database_helper.dart';

/// Internal representation of a single Firestore batch operation.
class _FirestoreBatchOp {
  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic>? data;
  final bool isDelete;

  const _FirestoreBatchOp.set(this.ref, this.data) : isDelete = false;
  const _FirestoreBatchOp.delete(this.ref)
      : data = null,
        isDelete = true;
}

class FirebaseService {
  static final FirebaseService instance = FirebaseService._init();

  /// Safety margin below Firestore's hard limit of 500 writes per WriteBatch.
  static const int maxBatchSize = 450;

  bool _isInitialized = false;

  FirebaseService._init();

  bool get isInitialized => _isInitialized;

  User? get currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get isSignedIn => currentUser != null;

  static const FirebaseOptions _firebaseOptions = FirebaseOptions(
    apiKey: 'AIzaSyA7tZ4M929KYapnH04IT38kW65OV9a_t3c',
    appId: '1:625366027682:android:ebae7207971b3aa67036fb',
    messagingSenderId: '625366027682',
    projectId: 'lifetracker-70b80',
    storageBucket: 'lifetracker-70b80.firebasestorage.app',
  );

  /// Splits [items] into consecutive sublists of at most [chunkSize] elements.
  static List<List<T>> chunkList<T>(List<T> items, int chunkSize) {
    if (items.isEmpty || chunkSize <= 0) return const [];
    final chunks = <List<T>>[];
    for (int i = 0; i < items.length; i += chunkSize) {
      final end = (i + chunkSize < items.length) ? i + chunkSize : items.length;
      chunks.add(items.sublist(i, end));
    }
    return chunks;
  }

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final user = currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(user.uid);
  }

  Future<void> _commitInBatches(List<_FirestoreBatchOp> ops) async {
    if (ops.isEmpty) return;
    final chunks = chunkList(ops, maxBatchSize);
    for (final chunk in chunks) {
      final batch = FirebaseFirestore.instance.batch();
      for (final op in chunk) {
        if (op.isDelete) {
          batch.delete(op.ref);
        } else {
          batch.set(op.ref, op.data!, SetOptions(merge: true));
        }
      }
      await batch.commit();
    }
  }

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      try {
        Firebase.app();
      } catch (_) {
        await Firebase.initializeApp(options: _firebaseOptions);
      }
      _isInitialized = true;
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }
  }

  /// Registers a new user account with Firebase Auth and prepares a clean workspace.
  Future<UserCredential> signUpWithFirebase(
    String email,
    String password,
  ) async {
    await init();
    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      try {
        await credential.user?.sendEmailVerification();
      } catch (e) {
        debugPrint('Send email verification error: $e');
      }
      // Purge leftover local database cache before populating new user workspace
      await DatabaseHelper.instance.clearLocalUserData();
      await syncFullFirestore();
      return credential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception(
          'Account already exists in Firebase. Please sign in instead.',
        );
      } else if (e.code == 'weak-password') {
        throw Exception(
          'Password is too weak. Please use at least 6 characters.',
        );
      }
      throw Exception(e.message ?? 'Firebase Sign Up failed');
    }
  }

  /// Authenticates an existing user via Firebase Auth and pulls their cloud workspace.
  Future<UserCredential> signInWithFirebase(
    String email,
    String password,
  ) async {
    await init();
    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await pullCloudFirestoreToLocal(isAccountSwitch: true);
      return credential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('Incorrect password. Firebase access denied.');
      } else if (e.code == 'user-not-found') {
        throw Exception(
          'Account not found on Firebase. Please click Sign Up to register.',
        );
      }
      throw Exception(e.message ?? 'Firebase Sign In failed');
    }
  }

  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  // ==================== Incremental Single & Batch Writes ====================

  /// Incrementally uploads or updates a single activity log in Firestore.
  Future<void> upsertActivity(ActivityLog activity) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc
          .collection('activity_logs')
          .doc(activity.id)
          .set(activity.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore upsert activity error: $e');
    }
  }

  /// Uploads or updates multiple activity logs using chunked WriteBatch commits.
  Future<void> upsertActivitiesBatch(List<ActivityLog> activities) async {
    final userDoc = _userDoc;
    if (userDoc == null || activities.isEmpty) return;
    try {
      final col = userDoc.collection('activity_logs');
      final ops = activities
          .map((act) => _FirestoreBatchOp.set(col.doc(act.id), act.toMap()))
          .toList();
      await _commitInBatches(ops);
    } catch (e) {
      debugPrint('Firestore batch upsert activities error: $e');
    }
  }

  /// Deletes a single activity log from Firestore.
  Future<void> deleteFirestoreActivity(String id) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc.collection('activity_logs').doc(id).delete();
    } catch (e) {
      debugPrint('Firestore delete activity error: $e');
    }
  }

  /// Deletes multiple activity logs in chunked WriteBatch commits.
  Future<void> deleteActivitiesBatch(List<String> ids) async {
    final userDoc = _userDoc;
    if (userDoc == null || ids.isEmpty) return;
    try {
      final col = userDoc.collection('activity_logs');
      final ops =
          ids.map((id) => _FirestoreBatchOp.delete(col.doc(id))).toList();
      await _commitInBatches(ops);
    } catch (e) {
      debugPrint('Firestore batch delete activities error: $e');
    }
  }

  /// Incrementally uploads or updates a single category in Firestore.
  Future<void> upsertCategory(ActivityCategory category) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc
          .collection('categories')
          .doc(category.id)
          .set(category.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore upsert category error: $e');
    }
  }

  /// Uploads or updates multiple categories (e.g. after reordering) via WriteBatch.
  Future<void> upsertCategoriesBatch(List<ActivityCategory> categories) async {
    final userDoc = _userDoc;
    if (userDoc == null || categories.isEmpty) return;
    try {
      final col = userDoc.collection('categories');
      final ops = categories
          .map((cat) => _FirestoreBatchOp.set(col.doc(cat.id), cat.toMap()))
          .toList();
      await _commitInBatches(ops);
    } catch (e) {
      debugPrint('Firestore batch upsert categories error: $e');
    }
  }

  /// Deletes a single category from Firestore.
  Future<void> deleteFirestoreCategory(String id) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc.collection('categories').doc(id).delete();
    } catch (e) {
      debugPrint('Firestore delete category error: $e');
    }
  }

  /// Incrementally uploads or updates a single label in Firestore.
  Future<void> upsertLabel(ActivityCategoryLabel label) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc
          .collection('labels')
          .doc(label.id)
          .set(label.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore upsert label error: $e');
    }
  }

  /// Uploads or updates multiple labels (e.g. after reordering) via WriteBatch.
  Future<void> upsertLabelsBatch(List<ActivityCategoryLabel> labels) async {
    final userDoc = _userDoc;
    if (userDoc == null || labels.isEmpty) return;
    try {
      final col = userDoc.collection('labels');
      final ops = labels
          .map((lbl) => _FirestoreBatchOp.set(col.doc(lbl.id), lbl.toMap()))
          .toList();
      await _commitInBatches(ops);
    } catch (e) {
      debugPrint('Firestore batch upsert labels error: $e');
    }
  }

  /// Deletes a single label from Firestore.
  Future<void> deleteFirestoreLabel(String id) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc.collection('labels').doc(id).delete();
    } catch (e) {
      debugPrint('Firestore delete label error: $e');
    }
  }

  /// Incrementally syncs excluded untracked date keys to Firestore preferences.
  Future<void> upsertExcludedDates(Set<String> excludedDates) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc.collection('settings').doc('preferences').set(
        {'excluded_dates': excludedDates.toList()..sort()},
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Firestore upsert excluded dates error: $e');
    }
  }

  // ==================== Full Sync & Cloud Pull (Batched & Parallel) ====================

  /// Full bidirectional Firestore sync using chunked WriteBatch pushes and parallel pulls.
  /// Intended for manual sync, sign-in initialization, and backup file restoration.
  Future<int> syncFullFirestore() async {
    final userDoc = _userDoc;
    if (userDoc == null) return 0;

    int count = 0;

    try {
      // 1. Batch-push local SQLite records to Firestore Cloud
      final backupData = await DatabaseHelper.instance.exportBackupData();
      final localActivities =
          backupData['activity_logs'] as List<Map<String, dynamic>>? ?? [];
      final localCategories =
          backupData['categories'] as List<Map<String, dynamic>>? ?? [];
      final localLabels =
          backupData['labels'] as List<Map<String, dynamic>>? ?? [];
      final localExcludedDates =
          (backupData['excluded_dates'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList();

      final catCol = userDoc.collection('categories');
      final actCol = userDoc.collection('activity_logs');
      final lblCol = userDoc.collection('labels');
      final prefsDoc = userDoc.collection('settings').doc('preferences');

      final ops = <_FirestoreBatchOp>[
        for (final cat in localCategories)
          _FirestoreBatchOp.set(catCol.doc(cat['id'].toString()), cat),
        for (final act in localActivities)
          _FirestoreBatchOp.set(actCol.doc(act['id'].toString()), act),
        for (final lbl in localLabels)
          _FirestoreBatchOp.set(lblCol.doc(lbl['id'].toString()), lbl),
        if (localExcludedDates.isNotEmpty)
          _FirestoreBatchOp.set(prefsDoc, {
            'excluded_dates': localExcludedDates,
          }),
      ];

      await _commitInBatches(ops);

      // 2. Pull Cloud Firestore collections in parallel and merge atomically into SQLite
      final results = await Future.wait([
        catCol.get(),
        actCol.get(),
        lblCol.get(),
        prefsDoc.get(),
      ]);

      final catSnap = results[0] as QuerySnapshot<Map<String, dynamic>>;
      final actSnap = results[1] as QuerySnapshot<Map<String, dynamic>>;
      final lblSnap = results[2] as QuerySnapshot<Map<String, dynamic>>;
      final prefsSnap = results[3] as DocumentSnapshot<Map<String, dynamic>>;

      final cloudExcluded = prefsSnap.data()?['excluded_dates'];
      final mergedExcluded = <String>{
        ...localExcludedDates,
        if (cloudExcluded is List) ...cloudExcluded.map((e) => e.toString()),
      }.toList()
        ..sort();

      final cloudData = <String, dynamic>{
        'categories': catSnap.docs.map((d) => d.data()).toList(),
        'activity_logs': actSnap.docs.map((d) => d.data()).toList(),
        'labels': lblSnap.docs.map((d) => d.data()).toList(),
        if (mergedExcluded.isNotEmpty) 'excluded_dates': mergedExcluded,
      };

      count = await DatabaseHelper.instance.importBackupData(cloudData);
    } catch (e) {
      debugPrint('Firestore sync error: $e');
    }

    return count;
  }

  /// Pulls Cloud Firestore data in parallel into local SQLite DB.
  Future<int> pullCloudFirestoreToLocal({bool isAccountSwitch = false}) async {
    final userDoc = _userDoc;
    if (userDoc == null) return 0;

    int count = 0;

    try {
      final results = await Future.wait([
        userDoc.collection('categories').get(),
        userDoc.collection('activity_logs').get(),
        userDoc.collection('labels').get(),
        userDoc.collection('settings').doc('preferences').get(),
      ]);

      final catSnap = results[0] as QuerySnapshot<Map<String, dynamic>>;
      final actSnap = results[1] as QuerySnapshot<Map<String, dynamic>>;
      final lblSnap = results[2] as QuerySnapshot<Map<String, dynamic>>;
      final prefsSnap = results[3] as DocumentSnapshot<Map<String, dynamic>>;

      if (isAccountSwitch) {
        await DatabaseHelper.instance.clearLocalUserData();
      }

      final cloudExcluded = prefsSnap.data()?['excluded_dates'];
      final hasCloudData = catSnap.docs.isNotEmpty ||
          actSnap.docs.isNotEmpty ||
          lblSnap.docs.isNotEmpty ||
          (cloudExcluded is List && cloudExcluded.isNotEmpty);

      if (hasCloudData) {
        final cloudData = <String, dynamic>{
          'categories': catSnap.docs.map((d) => d.data()).toList(),
          'activity_logs': actSnap.docs.map((d) => d.data()).toList(),
          'labels': lblSnap.docs.map((d) => d.data()).toList(),
          if (cloudExcluded is List) 'excluded_dates': cloudExcluded,
        };

        count = await DatabaseHelper.instance.importBackupData(cloudData);
      } else if (isAccountSwitch) {
        await syncFullFirestore();
      }
    } catch (e) {
      debugPrint('Firestore pull error: $e');
    }

    return count;
  }
}
