
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const String adminEmail = 'nmd7668@gmail.com';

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
          ? DashboardHome(onOpen: (index) => setState(() => selectedIndex = index))
          : CollectionPage(
              title: titles[selectedIndex],
              collection: collections[selectedIndex],
            ),
    );
  }
}

class DashboardHome extends StatelessWidget {
  final ValueChanged<int> onOpen;
  const DashboardHome({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final items = [
      ['Users', 'users', Icons.people, 1],
      ['Premium Members', 'premium_members', Icons.workspace_premium, 2],
      ['Training Content', 'training_content', Icons.school, 3],
      ['Notices', 'notices', Icons.notifications, 4],
      ['App Settings', 'app_settings', Icons.settings, 5],
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Welcome, Admin!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('FF MAX HEADSHOT PRO Management Panel'),
        const SizedBox(height: 20),
        for (final item in items)
          Card(child: ListTile(
            onTap: () => onOpen(item[3] as int),
            leading: Icon(item[2] as IconData, color: Colors.green, size: 32),
            title: Text(item[0] as String),
            subtitle: Text('Firestore: \${item[1]}'),
            trailing: const Icon(Icons.arrow_forward_ios),
          )),
        const SizedBox(height: 16),
        const Card(child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Firebase data is shown below. Use each section to add, edit and delete Firestore documents.'),
        )),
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
  bool saving = false;

  Future<void> editDocument({String? id, Map<String, dynamic>? initial}) async {
    final fields = <String>['name', 'title', 'email', 'role', 'status', 'content', 'body', 'value', 'price'];
    final controllers = <String, TextEditingController>{};
    for (final key in fields) {
      controllers[key] = TextEditingController(text: initial?[key]?.toString() ?? '');
    }
    bool active = initial?['active'] == true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Add \${widget.title}' : 'Edit \${widget.title}'),
          content: SizedBox(width: 420, child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final key in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: controllers[key],
                    maxLines: key == 'content' || key == 'body' ? 4 : 1,
                    decoration: InputDecoration(labelText: key.toUpperCase(), border: const OutlineInputBorder()),
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: active,
                onChanged: (v) => setDialogState(() => active = v),
              ),
            ]),
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
            FilledButton(
              onPressed: saving ? null : () async {
                setState(() => saving = true);
                final data = <String, dynamic>{};
                for (final entry in controllers.entries) {
                  if (entry.value.text.trim().isNotEmpty) data[entry.key] = entry.value.text.trim();
                }
                data['active'] = active;
                data['updatedAt'] = FieldValue.serverTimestamp();
                try {
                  final ref = FirebaseFirestore.instance.collection(widget.collection);
                  if (id == null) {
                    data['createdAt'] = FieldValue.serverTimestamp();
                    await ref.add(data);
                  } else {
                    await ref.doc(id).set(data, SetOptions(merge: true));
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved successfully')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
                } finally {
                  if (mounted) setState(() => saving = false);
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator()) : const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
    for (final controller in controllers.values) { controller.dispose(); }
  }

  Future<void> deleteDocument(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text('Document $id will be deleted from \${widget.collection}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await FirebaseFirestore.instance.collection(widget.collection).doc(id).delete();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deleted')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => editDocument(),
      icon: const Icon(Icons.add),
      label: const Text('ADD'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(widget.collection).limit(100).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('তথ্য লোড করা যায়নি:\\n\${snapshot.error}'),
        ));
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return Center(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 56, color: Colors.white54),
            const SizedBox(height: 12),
            Text('\${widget.title} তালিকায় এখনো কোনো তথ্য নেই।'),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => editDocument(), icon: const Icon(Icons.add), label: const Text('প্রথম তথ্য যোগ করুন')),
          ],
        ));
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final heading = (data['name'] ?? data['title'] ?? data['email'] ?? doc.id).toString();
            final details = data.entries.where((e) => !['updatedAt', 'createdAt'].contains(e.key))
                .map((e) => '\${e.key}: \${e.value}').take(4).join('\\n');
            return Card(child: ListTile(
              leading: const Icon(Icons.description, color: Colors.green),
              title: Text(heading),
              subtitle: Text(details.isEmpty ? 'Document ID: \${doc.id}' : details),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') editDocument(id: doc.id, initial: data);
                  if (action == 'delete') deleteDocument(doc.id);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ));
          },
        );
      },
    ),
  );
}
