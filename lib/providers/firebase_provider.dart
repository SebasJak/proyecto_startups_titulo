import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/startup_project.dart';
import '../models/simple_user.dart';

final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);

final apiProjectsProvider = FutureProvider<List<StartupProject>>((ref) async {
  final firestore = ref.watch(firestoreProvider);

  // Fetch from 'startups' collection
  final snapshot = await firestore.collection('startups').get();

  return snapshot.docs.map((doc) {
    final data = doc.data();
    return StartupProject(
      id: doc.id,
      name: data['name'] ?? 'Sin nombre',
      description: data['description'] ?? '',
      videoUrl: data['videoUrl'] ?? '',
      deckUrl: data['deckUrl'] ?? '',
      ownerPhoneNumber: data['ownerPhoneNumber'] ?? '',
      surveyUrl: data['surveyUrl'],
      likesCount: data['likesCount'] ?? 0,
      isLikedByMe: data['isLikedByMe'] ?? false,
    );
  }).toList();
});

// Method to submit a new startup to Firestore
Future<void> submitStartupToFirebase(Map<String, dynamic> startupData) async {
  await FirebaseFirestore.instance.collection('startups').add(startupData);
}

Future<void> incrementLikeCount(String docId) async {
  await FirebaseFirestore.instance.collection('startups').doc(docId).update({
    'likesCount': FieldValue.increment(1),
  });
}

Future<void> decrementLikeCount(String docId) async {
  await FirebaseFirestore.instance.collection('startups').doc(docId).update({
    'likesCount': FieldValue.increment(-1),
  });
}

final apiSimpleUsersProvider = FutureProvider<List<SimpleUser>>((ref) async {
  final firestore = ref.watch(firestoreProvider);

  // Fetch from 'simple_users' collection
  final snapshot = await firestore.collection('simple_users').get();

  return snapshot.docs.map((doc) {
    final data = doc.data();
    return SimpleUser(
      id: doc.id,
      name: data['name'] ?? 'Sin nombre',
      phoneNumber: data['phoneNumber'] ?? '',
      email: data['email'] ?? '',
      dni: data['dni'],
      profilePicUrl: data['profilePicUrl'],
    );
  }).toList();
});

// Method to submit a new simple user to Firestore
Future<void> submitSimpleUserToFirebase(
  Map<String, dynamic> simpleUserData,
) async {
  await FirebaseFirestore.instance
      .collection('simple_users')
      .add(simpleUserData);
}

// Create or update a simple user document and return its document ID
Future<String> upsertSimpleUserInFirebase(
  String? docId,
  Map<String, dynamic> simpleUserData,
) async {
  final collection = FirebaseFirestore.instance.collection('simple_users');
  if (docId != null && docId.isNotEmpty) {
    await collection.doc(docId).set(simpleUserData, SetOptions(merge: true));
    return docId;
  }
  final docRef = await collection.add(simpleUserData);
  return docRef.id;
}

Future<Map<String, dynamic>?> fetchSimpleUserById(String docId) async {
  final doc = await FirebaseFirestore.instance
      .collection('simple_users')
      .doc(docId)
      .get();
  return doc.data();
}
