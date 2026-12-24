import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/constants/app_constants.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_profile.dart';
import '../models/user_settings.dart';

class FirebaseService {
  FirebaseAuth? _auth;
  FirebaseDatabase? _database;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth?.currentUser;
  String? get uid => _auth?.currentUser?.uid;
  bool get isSignedIn => _auth?.currentUser != null;

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      _auth = FirebaseAuth.instance;
      _database = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: AppConstants.firebaseDatabaseUrl,
      );
      _database?.setPersistenceEnabled(true);
    } catch (_) {}
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _auth!.signInWithCredential(credential);

      if (userCredential.user != null) {
        final u = userCredential.user!;
        final profile = UserProfile(
          name: u.displayName ?? '',
          username: u.email?.split('@').first ?? '',
          moreAboutMe: 'Google Account: ${u.email}',
        );
        await saveProfile(profile);
      }

      return userCredential;
    } catch (_) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth?.signOut();
    } catch (_) {}
  }

  DatabaseReference? _userRef() {
    final currentUid = uid;
    if (currentUid == null || _database == null) return null;
    return _database!.ref().child('users').child(currentUid);
  }

  // --- CHATS ---
  Future<void> saveChat(ChatModel chat) async {
    if (chat.isTemporary) return;
    try {
      final ref = _userRef()?.child('chats').child(chat.id);
      await ref?.set(chat.toJson()).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> deleteChat(String chatId) async {
    try {
      final ref = _userRef();
      await ref?.child('chats').child(chatId).remove().timeout(const Duration(seconds: 3));
      await ref?.child('messages').child(chatId).remove().timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<List<ChatModel>> fetchChats() async {
    try {
      final ref = _userRef()?.child('chats');
      if (ref == null) return [];

      final snapshot = await ref.get().timeout(const Duration(seconds: 3));
      if (!snapshot.exists || snapshot.value == null) return [];

      final Map<dynamic, dynamic> map = snapshot.value as Map<dynamic, dynamic>;
      final List<ChatModel> chats = [];
      map.forEach((key, value) {
        try {
          chats.add(ChatModel.fromJson(Map<String, dynamic>.from(value)));
        } catch (_) {}
      });

      chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return chats;
    } catch (_) {
      return [];
    }
  }

  // --- MESSAGES ---
  Future<void> saveMessage(MessageModel message, bool isTemporary) async {
    if (isTemporary) return;
    try {
      final ref = _userRef()?.child('messages').child(message.chatId).child(message.id);
      await ref?.set(message.toJson()).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<List<MessageModel>> fetchMessages(String chatId) async {
    try {
      final ref = _userRef()?.child('messages').child(chatId);
      if (ref == null) return [];

      final snapshot = await ref.get().timeout(const Duration(seconds: 3));
      if (!snapshot.exists || snapshot.value == null) return [];

      final Map<dynamic, dynamic> map = snapshot.value as Map<dynamic, dynamic>;
      final List<MessageModel> messages = [];
      map.forEach((key, value) {
        try {
          messages.add(MessageModel.fromJson(Map<String, dynamic>.from(value)));
        } catch (_) {}
      });

      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return messages;
    } catch (_) {
      return [];
    }
  }

  // --- PROFILE & SETTINGS ---
  Future<void> saveProfile(UserProfile profile) async {
    try {
      final ref = _userRef()?.child('profile');
      await ref?.set(profile.toJson()).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<UserProfile?> fetchProfile() async {
    try {
      final ref = _userRef()?.child('profile');
      if (ref == null) return null;
      final snapshot = await ref.get().timeout(const Duration(seconds: 3));
      if (!snapshot.exists || snapshot.value == null) return null;
      return UserProfile.fromJson(Map<String, dynamic>.from(snapshot.value as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSettings(UserSettings settings) async {
    try {
      final ref = _userRef()?.child('settings');
      await ref?.set(settings.toJson()).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<UserSettings?> fetchSettings() async {
    try {
      final ref = _userRef()?.child('settings');
      if (ref == null) return null;
      final snapshot = await ref.get().timeout(const Duration(seconds: 3));
      if (!snapshot.exists || snapshot.value == null) return null;
      return UserSettings.fromJson(Map<String, dynamic>.from(snapshot.value as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteAllChatsOnly() async {
    try {
      final ref = _userRef();
      await ref?.child('chats').remove().timeout(const Duration(seconds: 3));
      await ref?.child('messages').remove().timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> deleteAllUserData() async {
    try {
      final ref = _userRef();
      await ref?.remove().timeout(const Duration(seconds: 3));
    } catch (_) {}
  }
}
