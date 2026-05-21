import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  static Future<void> initialize() async {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyD-placeholder-api-key',
        appId: '1:placeholder:android:appid',
        messagingSenderId: 'placeholder',
        projectId: 'final-mobil-rubrik',
        storageBucket: 'final-mobil-rubrik.appspot.com',
      ),
    );

    // Firestore ayarları
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  FirebaseFirestore get firestore => FirebaseFirestore.instance;
}
