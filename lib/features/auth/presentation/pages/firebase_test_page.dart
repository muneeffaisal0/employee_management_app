import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../../firebase_options.dart';

class FirebaseTestPage extends StatefulWidget {
  const FirebaseTestPage({super.key});

  @override
  State<FirebaseTestPage> createState() => _FirebaseTestPageState();
}

class _FirebaseTestPageState extends State<FirebaseTestPage> {
  String _status = 'Testing Firebase...';
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _testFirebase();
  }

  Future<void> _testFirebase() async {
    try {
      setState(() => _status = 'Initializing Firebase...');

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      setState(() {
        _status = '✅ Firebase initialized successfully!\n'
                 'Project ID: ${DefaultFirebaseOptions.currentPlatform.projectId}\n'
                 'API Key: ${DefaultFirebaseOptions.currentPlatform.apiKey.substring(0, 20)}...\n'
                 'Platform: ${DefaultFirebaseOptions.currentPlatform}';
        _isInitialized = true;
      });

    } catch (e) {
      setState(() {
        _status = '❌ Firebase initialization failed:\n$e\n\n'
                 'Please check:\n'
                 '1. Firebase project exists\n'
                 '2. Configuration is correct\n'
                 '3. App is registered in Firebase Console\n'
                 '4. Internet connection is available';
        _isInitialized = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase Test')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Firebase Configuration Test',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isInitialized ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isInitialized ? Colors.green : Colors.red,
                ),
              ),
              child: Text(
                _status,
                style: TextStyle(
                  color: _isInitialized ? Colors.green.shade800 : Colors.red.shade800,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _testFirebase,
              child: const Text('Test Again'),
            ),
          ],
        ),
      ),
    );
  }
}