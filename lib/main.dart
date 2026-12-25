
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const String adminEmail = 'shamimvip649@gmail.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    runApp(const FFMaxAdminApp());
  } catch (e) {
    runApp(StartupErrorApp(error: e.toString()));
  }
}

class StartupErrorApp extends StatelessWidget {
  final String error;
  const StartupErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Firebase চালু করা যায়নি:\n$error'),
          ),
        ),
      ),
    );
  }
}

class FFMaxAdminApp extends StatelessWidget {
  const FFMaxAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FF MAX ADMIN',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF101713),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }

        if (!snapshot.hasData) {
          return const LoginPage();
        }

        return AdminCheckPage(user: snapshot.data!);
      },
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool hidePassword = true;
  String error = '';

  Future<void> login() async {
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;

    if (email != adminEmail) {
      setState(() => error = 'এই ইমেইল Admin হিসেবে অনুমোদিত নয়।');
      return;
    }

    if (password.isEmpty) {
      setState(() => error = 'Password লিখুন।');
      return;
    }

    setState(() {
      loading = true;
      error = '';
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        error = e.message ?? 'Login করা যায়নি।';
      });
    } catch (e) {
      setState(() => error = 'সমস্যা হয়েছে: $e');
    }

    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.admin_panel_settings,
                    size: 90, color: Colors.green),
                const SizedBox(height: 16),
                const Text(
                  'FF MAX ADMIN',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Administrator Login'),
                const SizedBox(height: 32),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Admin Email',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(hidePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () {
                        setState(() => hidePassword = !hidePassword);
                      },
                    ),
                  ),
                  onSubmitted: (_) => login(),
                ),
                const SizedBox(height: 20),
                if (error.isNotEmpty)
                  Text(error, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: loading ? null : login,
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('LOGIN'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminCheckPage extends StatelessWidget {
  final User user;
  const AdminCheckPage({super.key, required this.user});

  Future<bool> checkAdmin() async {
    if (user.email?.toLowerCase() != adminEmail) return false;

    final doc = await FirebaseFirestore.instance
        .collection('admins')
        .doc(user.uid)
        .get();

    return doc.exists &&
        doc.data()?['role'] == 'admin' &&
        doc.data()?['active'] == true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: checkAdmin(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }

        if (snapshot.hasError || snapshot.data != true) {
          FirebaseAuth.instance.signOut();
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Admin অনুমতি পাওয়া যায়নি।\n'
                  'Firebase admins collection যাচাই করুন।',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return const AdminDashboard();
      },
    );
  }
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  final List<String> titles = [
    'Dashboard',
    'Users',
    'Premium Members',
    'Training Content',
    'Notices',
    'Settings',
  ];

  final List<IconData> icons = [
    Icons.dashboard,
    Icons.people,
    Icons.workspace_premium,
    Icons.school,
    Icons.notifications,
    Icons.settings,
  ];

  final List<String> collections = [
    '',
    'users',
    'premium_members',
    'training_content',
    'notices',
    'app_settings',
  ];

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FF MAX ADMIN - ${titles[selectedIndex]}'),
        backgroundColor: Colors.green.shade900,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.admin_panel_settings, size: 48),
                  SizedBox(height: 8),
                  Text('FF MAX ADMIN',
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(adminEmail),
                ],
              ),
            ),
            for (int i = 0; i < titles.length; i++)
              ListTile(
                leading: Icon(icons[i]),
                title: Text(titles[i]),
                selected: selectedIndex == i,
                onTap: () {
                  setState(() => selectedIndex = i);
                  Navigator.pop(context);
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: logout,
            ),
          ],
        ),
      ),
      body: selectedIndex == 0
          ? const DashboardHome()
          : CollectionPage(
              title: titles[selectedIndex],
              collection: collections[selectedIndex],
            ),
    );
  }
}

class DashboardHome extends StatelessWidget {
  const DashboardHome({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ['Users', 'users', Icons.people],
      ['Premium Members', 'premium_members', Icons.workspace_premium],
      ['Training Content', 'training_content', Icons.school],
      ['Notices', 'notices', Icons.notifications],
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Welcome, Admin!',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('FF MAX HEADSHOT PRO Management Panel'),
        const SizedBox(height: 20),
        for (final item in items)
          Card(
            child: ListTile(
              leading: Icon(item[2] as IconData,
                  color: Colors.green, size: 32),
              title: Text(item[0] as String),
              subtitle: Text('Firestore: ${item[1]}'),
              trailing: const Icon(Icons.arrow_forward_ios),
            ),
          ),
        const SizedBox(height: 16),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Admin Panel Status: Connected UI\n'
              'Data editing: Coming in next update',
            ),
          ),
        ),
      ],
    );
  }
}

class CollectionPage extends StatefulWidget {
  final String title;
  final String collection;
  const CollectionPage({super.key, required this.title, required this.collection});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  bool get canAdd => widget.collection != 'users';

  Future<void> editDocument(String id, {Map<String, dynamic>? existing}) async {
    final data = existing ?? <String, dynamic>{};
    final titleController = TextEditingController(
      text: (data['title'] ?? data['name'] ?? '').toString(),
    );
    final detailController = TextEditingController(
      text: (data['content'] ?? data['description'] ?? data['email'] ?? '').toString(),
    );
    final statusController = TextEditingController(text: (data['status'] ?? '').toString());
    bool published = data['published'] == true;
    bool active = data['active'] != false;

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? widget.title + ' যোগ করুন' : 'তথ্য সম্পাদনা'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: widget.collection == 'users' ? 'নাম' : 'Title / Name',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailController,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'বিস্তারিত / Content / Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: statusController,
                decoration: const InputDecoration(
                  labelText: 'Status (ঐচ্ছিক)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (widget.collection == 'notices')
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('প্রকাশিত (Published)'),
                  value: published,
                  onChanged: (v) => setDialogState(() => published = v),
                ),
              if (widget.collection == 'premium_members')
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: active,
                  onChanged: (v) => setDialogState(() => active = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('বাতিল')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('সংরক্ষণ')),
          ],
        ),
      ),
    );

    if (save == true) {
      final heading = titleController.text.trim();
      final detail = detailController.text.trim();
      if (heading.isEmpty && detail.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Title বা বিস্তারিত লিখুন।')),
        );
      } else {
        final values = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
        if (heading.isNotEmpty) {
          if (widget.collection == 'users') {
            values['name'] = heading;
          } else {
            values['title'] = heading;
            values['name'] = heading;
          }
        }
        if (detail.isNotEmpty) {
          if (widget.collection == 'users') {
            values['email'] = detail;
          } else {
            values['content'] = detail;
            values['description'] = detail;
          }
        }
        if (statusController.text.trim().isNotEmpty) {
          values['status'] = statusController.text.trim();
        }
        if (widget.collection == 'notices') values['published'] = published;
        if (widget.collection == 'premium_members') values['active'] = active;

        try {
          final collectionRef = FirebaseFirestore.instance.collection(widget.collection);
          if (existing == null) {
            values['createdAt'] = FieldValue.serverTimestamp();
            await collectionRef.add(values);
          } else {
            await collectionRef.doc(id).update(values);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('সফলভাবে সংরক্ষণ হয়েছে।')),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('সংরক্ষণ হয়নি: ' + e.toString())),
            );
          }
        }
      }
    }
    titleController.dispose();
    detailController.dispose();
    statusController.dispose();
  }

  Future<void> deleteDocument(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('তথ্য মুছে ফেলবেন?'),
        content: const Text('এই কাজটি ফিরিয়ে আনা যাবে না।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('মুছে ফেলুন'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance.collection(widget.collection).doc(id).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('মুছে ফেলা হয়েছে।')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('মুছতে সমস্যা হয়েছে: ' + e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection(widget.collection).limit(100).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('তথ্য লোড করা যায়নি:\n' + snapshot.error.toString()),
              ),
            );
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Text(widget.title + ' তালিকায় এখনো কোনো তথ্য নেই।'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final heading = (data['name'] ?? data['title'] ?? data['email'] ?? doc.id).toString();
              final detail = (data['content'] ?? data['description'] ?? data['email'] ?? '').toString();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.description, color: Colors.green),
                  title: Text(heading),
                  subtitle: Text(
                    detail.isEmpty ? 'Document ID: ' + doc.id : detail + '\nID: ' + doc.id,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: detail.isNotEmpty,
                  trailing: PopupMenuButton<String>(
                    onSelected: (choice) {
                      if (choice == 'edit') editDocument(doc.id, existing: data);
                      if (choice == 'delete') deleteDocument(doc.id);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit / সম্পাদনা')),
                      PopupMenuItem(value: 'delete', child: Text('Delete / মুছুন')),
                    ],
                  ),
                  onTap: () => editDocument(doc.id, existing: data),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => editDocument(''),
              icon: const Icon(Icons.add),
              label: const Text('নতুন যোগ করুন'),
            )
          : null,
    );
  }
}
