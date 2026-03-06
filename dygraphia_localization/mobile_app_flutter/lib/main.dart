import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'handwriting.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ouudffraglvbxiyrusuw.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im91dWRmZnJhZ2x2YnhpeXJ1c3V3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njk1NTUwNzQsImV4cCI6MjA4NTEzMTA3NH0.kkIzWNBp_tMnua0GYUwAuGso5Ab6JiZrIOdz2TJ0fpk',
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? userId;
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _sub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    // App opened from link
    final uri = await _appLinks.getInitialAppLink();
    if (uri != null) {
      _handleUri(uri);
    }

    // App already running
    _sub = _appLinks.uriLinkStream.listen((Uri uri) {
      _handleUri(uri);
    });
  }

  void _handleUri(Uri uri) {
    setState(() {
      userId = uri.queryParameters['user_id'];
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text("Handwriting Capture"),
        ),
        body: HandwritingCanvas(userId: userId),
      ),
    );
  }
}