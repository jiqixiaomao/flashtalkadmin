import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'http_client.dart';

void main() {
  runApp(const FlashAdminApp());
}

class FlashAdminApp extends StatelessWidget {
  const FlashAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FlashAdmin',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      ),
      home: const AppBootstrap(),
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  final AdminRepository _repository = createAdminRepository();
  UserSession? _session;

  void _handleLogin(UserSession session) {
    setState(() => _session = session);
  }

  void _handleLogout() {
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_session == null) {
      return LoginPage(repository: _repository, onLoggedIn: _handleLogin);
    }

    return AdminSummaryPage(
      repository: _repository,
      session: _session!,
      onLogout: _handleLogout,
    );
  }
}

AdminRepository createAdminRepository() {
  const apiBaseUrl = 'http://192.168.1.12:8082/api/';
  return JsonAdminRepository(baseUrl: apiBaseUrl);
}

Future<DateTime?> pickDateTimeFilter(
  BuildContext context, {
  required DateTime initialValue,
  required String helpText,
}) async {
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: initialValue,
    firstDate: DateTime(2020),
    lastDate: DateTime.now().add(const Duration(days: 365)),
    helpText: helpText,
  );
  if (pickedDate == null) return null;

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initialValue),
    helpText: helpText,
  );
  if (pickedTime == null) return null;

  return DateTime(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    pickedTime.hour,
    pickedTime.minute,
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.repository,
    required this.onLoggedIn,
  });

  final AdminRepository repository;
  final ValueChanged<UserSession> onLoggedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController(text: 'admin');
  final _passwordController = TextEditingController(text: 'admin');
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await widget.repository.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onLoggedIn(session);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF134E4A), Color(0xFFE2E8F0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 12,
                shadowColor: Colors.black26,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'FlashAdmin',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to manage flashtalk users and pub_config entries.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(_loading ? 'Signing in...' : 'Login'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminSummaryPage extends StatefulWidget {
  const AdminSummaryPage({
    super.key,
    required this.repository,
    required this.session,
    required this.onLogout,
  });

  final AdminRepository repository;
  final UserSession session;
  final VoidCallback onLogout;

  @override
  State<AdminSummaryPage> createState() => _AdminSummaryPageState();
}

class _AdminSummaryPageState extends State<AdminSummaryPage> {
  late Future<AdminSummaryData> _future = widget.repository.fetchAdminSummary(widget.session);

  void _openUsersPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UsersListPage(repository: widget.repository),
      ),
    );
  }

  void _openMatchRequestsPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MatchRequestsPage(repository: widget.repository),
      ),
    );
  }

  void _openAccountChangesPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountChangesPage(repository: widget.repository),
      ),
    );
  }

  void _openVoiceStatisticsPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VoiceStatisticsPage(repository: widget.repository),
      ),
    );
  }

  void _openPublicParametersPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicParametersPage(repository: widget.repository),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Admin overview, ${widget.session.username}'),
        actions: [
          TextButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: FutureBuilder<AdminSummaryData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummarySection(
                title: 'User Information Statistics',
                onTap: _openUsersPage,
                child: const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              _SummarySection(
                title: 'Account Changes',
                onTap: _openAccountChangesPage,
                child: const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              _SummarySection(
                title: 'User Match Requests',
                onTap: _openMatchRequestsPage,
                child: const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              _SummarySection(
                title: 'Voice Statistics',
                onTap: _openVoiceStatisticsPage,
                child: const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              _SummarySection(
                title: 'Public Parameter Settings',
                onTap: _openPublicParametersPage,
                child: const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.title, required this.child, this.onTap});

  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySummary extends StatelessWidget {
  const _EmptySummary(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text),
    );
  }
}

class UsersListPage extends StatefulWidget {
  const UsersListPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<UsersListPage> createState() => _UsersListPageState();
}

class _UsersListPageState extends State<UsersListPage> {
  final _searchController = TextEditingController();
  DateTime _endTime = DateTime.now();
  late DateTime _startTime = _endTime.subtract(const Duration(hours: 1));
  late Future<List<UserSummary>> _future = widget.repository.fetchUsers(
    startTime: _startTime,
    endTime: _endTime,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
      setState(() {
        _future = widget.repository.fetchUsers(
          startTime: _startTime,
          endTime: _endTime,
          keyword: _searchController.text.trim(),
        );
      });
  }

  Future<void> _pickWindow() async {
    final pickedStart = await pickDateTimeFilter(
      context,
      initialValue: _startTime,
      helpText: 'Select start datetime',
    );
    if (pickedStart == null) return;

    final pickedEnd = await pickDateTimeFilter(
      context,
      initialValue: _endTime,
      helpText: 'Select end datetime',
    );
    if (pickedEnd == null) return;

    if (pickedEnd.isBefore(pickedStart)) {
      return;
    }

    setState(() {
      _startTime = pickedStart;
      _endTime = pickedEnd;
      _future = widget.repository.fetchUsers(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  void _applyUsernameSearch() {
    setState(() {
      _future = widget.repository.fetchUsers(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  String _formatForApi(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        actions: [
          TextButton(
            onPressed: _pickWindow,
            child: const Text('Last 1 hour'),
          ),
        ],
      ),
      body: FutureBuilder<List<UserSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search username or nickname',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _applyUsernameSearch();
                              },
                              icon: const Icon(Icons.clear),
                            ),
                          ),
                          onSubmitted: (_) => _applyUsernameSearch(),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: _pickWindow,
                                child: const Text('Edit Time'),
                              ),
                              FilledButton(
                                onPressed: _applyUsernameSearch,
                                child: const Text('Search'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (users.isEmpty)
                  const _EmptySummary('No users found.')
                else
                  ...users.map(
                    (user) => Card(
                      child: ListTile(
                        title: Text(user.username),
                        subtitle: Text(
                          'User ID: ${user.id}\n'
                          'Balance: ${user.points}\n'
                          'Registered: ${user.recordTime}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MatchRequestsPage extends StatefulWidget {
  const MatchRequestsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MatchRequestsPage> createState() => _MatchRequestsPageState();
}

class _MatchRequestsPageState extends State<MatchRequestsPage> {
  final _searchController = TextEditingController();
  DateTime _endTime = DateTime.now();
  late DateTime _startTime = _endTime.subtract(const Duration(hours: 1));
  late Future<List<MatchRequestRow>> _future = widget.repository.fetchMatchRequests(
    startTime: _startTime,
    endTime: _endTime,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.repository.fetchMatchRequests(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  Future<void> _pickWindow() async {
    final pickedStart = await pickDateTimeFilter(
      context,
      initialValue: _startTime,
      helpText: 'Select start datetime',
    );
    if (pickedStart == null) return;

    final pickedEnd = await pickDateTimeFilter(
      context,
      initialValue: _endTime,
      helpText: 'Select end datetime',
    );
    if (pickedEnd == null) return;

    if (pickedEnd.isBefore(pickedStart)) {
      return;
    }

    setState(() {
      _startTime = pickedStart;
      _endTime = pickedEnd;
      _future = widget.repository.fetchMatchRequests(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  void _applySearch() {
    setState(() {
      _future = widget.repository.fetchMatchRequests(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  String _formatForApi(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Requests'),
        actions: [
          TextButton(
            onPressed: _pickWindow,
            child: const Text('Last 1 hour'),
          ),
        ],
      ),
      body: FutureBuilder<List<MatchRequestRow>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search username or nickname',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _applySearch();
                              },
                              icon: const Icon(Icons.clear),
                            ),
                          ),
                          onSubmitted: (_) => _applySearch(),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: _pickWindow,
                                child: const Text('Edit Time'),
                              ),
                              FilledButton(
                                onPressed: _applySearch,
                                child: const Text('Search'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: const Text('Time Window'),
                    subtitle: Text('Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}'),
                    trailing: TextButton(
                      onPressed: _pickWindow,
                      child: const Text('Edit'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const _EmptySummary('No match requests in the selected window.')
                else
                  ...rows.map(
                    (row) => Card(
                      child: ListTile(
                        title: Text('User ID: ${row.userId}  Nickname: ${row.username}'),
                        subtitle: Text(
                          'Partner ID: ${row.partnerId ?? '-'}\n'
                          'Matched At: ${row.matchedAt}\n'
                          'Ended At: ${row.endedAt}\n'
                          'Status: ${row.status}\n'
                          'Call Status: ${row.callStatus}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class AccountChangesPage extends StatefulWidget {
  const AccountChangesPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<AccountChangesPage> createState() => _AccountChangesPageState();
}

class _AccountChangesPageState extends State<AccountChangesPage> {
  final _searchController = TextEditingController();
  DateTime _endTime = DateTime.now();
  late DateTime _startTime = _endTime.subtract(const Duration(hours: 1));
  late Future<List<AccountChangeRow>> _future = widget.repository.fetchAccountChanges(
    startTime: _startTime,
    endTime: _endTime,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.repository.fetchAccountChanges(
        startTime: _startTime,
        endTime: _endTime,
      );
    });
  }

  Future<void> _pickWindow() async {
    final pickedStart = await pickDateTimeFilter(
      context,
      initialValue: _startTime,
      helpText: 'Select start datetime',
    );
    if (pickedStart == null) return;

    final pickedEnd = await pickDateTimeFilter(
      context,
      initialValue: _endTime,
      helpText: 'Select end datetime',
    );
    if (pickedEnd == null) return;

    if (pickedEnd.isBefore(pickedStart)) {
      return;
    }

    setState(() {
      _startTime = pickedStart;
      _endTime = pickedEnd;
      _future = widget.repository.fetchAccountChanges(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  void _applySearch() {
    setState(() {
      _future = widget.repository.fetchAccountChanges(
        startTime: _startTime,
        endTime: _endTime,
        keyword: _searchController.text.trim(),
      );
    });
  }

  String _formatForApi(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Changes'),
        actions: [
          TextButton(
            onPressed: _pickWindow,
            child: const Text('Last 1 hour'),
          ),
        ],
      ),
      body: FutureBuilder<List<AccountChangeRow>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search username or nickname',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _applySearch();
                              },
                              icon: const Icon(Icons.clear),
                            ),
                          ),
                          onSubmitted: (_) => _applySearch(),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: _pickWindow,
                                child: const Text('Edit Time'),
                              ),
                              FilledButton(
                                onPressed: _applySearch,
                                child: const Text('Search'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: const Text('Created At Filter'),
                    subtitle: Text(
                      'Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}',
                    ),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _pickWindow,
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _endTime = DateTime.now();
                              _startTime = _endTime.subtract(const Duration(hours: 1));
                              _future = widget.repository.fetchAccountChanges(
                                startTime: _startTime,
                                endTime: _endTime,
                              );
                            });
                          },
                          child: const Text('Last 1 hour'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const _EmptySummary('No account changes in the selected window.')
                else
                  ...rows.map(
                    (row) => Card(
                      child: ListTile(
                        title: Text('${row.username}  (User ID: ${row.userId})'),
                        subtitle: Text(
                          'Amount: ${row.amount}\n'
                          'Balance Before: ${row.balanceBefore}\n'
                          'Balance After: ${row.balanceAfter}\n'
                          'Transaction Type: ${row.transactionType}\n'
                          'Created At: ${row.createdAt}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class VoiceStatisticsPage extends StatefulWidget {
  const VoiceStatisticsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<VoiceStatisticsPage> createState() => _VoiceStatisticsPageState();
}

class _VoiceStatisticsPageState extends State<VoiceStatisticsPage> {
  final _userIdController = TextEditingController();
  DateTime _endTime = DateTime.now();
  late DateTime _startTime = _endTime.subtract(const Duration(hours: 1));
  late Future<List<VoiceStatisticsRow>> _future = widget.repository.fetchVoiceStatistics(
    startTime: _startTime,
    endTime: _endTime,
  );

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.repository.fetchVoiceStatistics(
        startTime: _startTime,
        endTime: _endTime,
        userId: _userIdController.text.trim(),
      );
    });
  }

  Future<void> _pickWindow() async {
    final pickedStart = await pickDateTimeFilter(
      context,
      initialValue: _startTime,
      helpText: 'Select start datetime',
    );
    if (pickedStart == null) return;

    final pickedEnd = await pickDateTimeFilter(
      context,
      initialValue: _endTime,
      helpText: 'Select end datetime',
    );
    if (pickedEnd == null) return;

    if (pickedEnd.isBefore(pickedStart)) {
      return;
    }

    setState(() {
      _startTime = pickedStart;
      _endTime = pickedEnd;
      _future = widget.repository.fetchVoiceStatistics(
        startTime: _startTime,
        endTime: _endTime,
        userId: _userIdController.text.trim(),
      );
    });
  }

  void _applySearch() {
    setState(() {
      _future = widget.repository.fetchVoiceStatistics(
        startTime: _startTime,
        endTime: _endTime,
        userId: _userIdController.text.trim(),
      );
    });
  }

  String _formatForApi(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Statistics'),
        actions: [
                        TextButton(
                          onPressed: _pickWindow,
                          child: const Text('Last 1 hour'),
                        ),
                      ],
      ),
      body: FutureBuilder<List<VoiceStatisticsRow>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _userIdController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Search user id',
                            prefixIcon: const Icon(Icons.person_search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _userIdController.clear();
                                _applySearch();
                              },
                              icon: const Icon(Icons.clear),
                            ),
                          ),
                          onSubmitted: (_) => _applySearch(),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _applySearch,
                            child: const Text('Search'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: const Text('Created At Filter'),
                    subtitle: Text(
                      'Start: ${_formatForApi(_startTime)}\nEnd: ${_formatForApi(_endTime)}',
                    ),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _pickWindow,
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _endTime = DateTime.now();
                              _startTime = _endTime.subtract(const Duration(hours: 1));
                              _future = widget.repository.fetchVoiceStatistics(
                                startTime: _startTime,
                                endTime: _endTime,
                              );
                            });
                          },
                          child: const Text('Last 1 hour'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const _EmptySummary('No voice statistics in the selected window.')
                else
                  ...rows.map(
                    (row) => Card(
                      child: ListTile(
                        title: Text('${row.username}  (ID: ${row.id})'),
                        subtitle: Text(
                          'Session ID: ${row.sessionId}\n'
                          'Duration: ${row.duration}\n'
                          'File Size: ${row.fileSize}\n'
                          'Message Code: ${row.messageCode}\n'
                          'Created At: ${row.createdAt}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class PublicParametersPage extends StatefulWidget {
  const PublicParametersPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<PublicParametersPage> createState() => _PublicParametersPageState();
}

class _PublicParametersPageState extends State<PublicParametersPage> {
  final _searchController = TextEditingController();
  late Future<List<PubConfigRow>> _future = widget.repository.fetchPubConfigs();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.repository.fetchPubConfigs(
        configName: _searchController.text.trim(),
      );
    });
    await _future;
  }

  void _applySearch() {
    setState(() {
      _future = widget.repository.fetchPubConfigs(
        configName: _searchController.text.trim(),
      );
    });
  }

  Future<void> _openAddDialog() async {
    final result = await showDialog<_PubConfigFormData>(
      context: context,
      builder: (context) => const _PubConfigFormDialog(),
    );
    if (result == null) return;

    await widget.repository.addPubConfig(
      name: result.configName,
      value: result.configValue,
      type: int.tryParse(result.valueType) ?? 2,
      lanSet: result.lanSet,
    );
    if (!mounted) return;
    await _refresh();
  }

  Future<void> _openEditDialog(PubConfigRow row) async {
    final result = await showDialog<_PubConfigEditData>(
      context: context,
      builder: (context) => _PubConfigEditDialog(initialValue: row.configValue),
    );
    if (result == null) return;

    await widget.repository.updatePubConfig(
      id: row.id,
      configValue: result.configValue,
    );
    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Public Parameter Settings'),
        actions: [
          TextButton.icon(
            onPressed: _openAddDialog,
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: FutureBuilder<List<PubConfigRow>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search config_name',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _applySearch();
                              },
                              icon: const Icon(Icons.clear),
                            ),
                          ),
                          onSubmitted: (_) => _applySearch(),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _applySearch,
                            child: const Text('Search'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const _EmptySummary('No public parameters found.')
                else
                  ...rows.map(
                    (row) => Card(
                      child: ListTile(
                        title: Text(row.configName),
                        subtitle: Text(
                          'Value: ${row.configValue}\n'
                          'Type: ${row.valueType}\n'
                          'Lang Set: ${row.lanSet.isEmpty ? '-' : row.lanSet}\n'
                          'Created Time: ${row.createTime}',
                        ),
                        isThreeLine: true,
                        trailing: TextButton(
                          onPressed: () => _openEditDialog(row),
                          child: const Text('Edit'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PubConfigFormDialog extends StatefulWidget {
  const _PubConfigFormDialog();

  @override
  State<_PubConfigFormDialog> createState() => _PubConfigFormDialogState();
}

class _PubConfigFormDialogState extends State<_PubConfigFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _configNameController = TextEditingController();
  final _configValueController = TextEditingController();
  final _valueTypeController = TextEditingController(text: '2');
  final _lanSetController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _configNameController.dispose();
    _configValueController.dispose();
    _valueTypeController.dispose();
    _lanSetController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _PubConfigFormData(
        configName: _configNameController.text.trim(),
        configValue: _configValueController.text.trim(),
        valueType: _valueTypeController.text.trim(),
        lanSet: _lanSetController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Public Parameter'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _configNameController,
                decoration: const InputDecoration(labelText: 'config_name'),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _configValueController,
                decoration: const InputDecoration(labelText: 'config_value'),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _valueTypeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'value_type'),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed <= 0) return 'Enter a positive integer';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _lanSetController,
                decoration: const InputDecoration(labelText: 'lan_set'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PubConfigEditDialog extends StatefulWidget {
  const _PubConfigEditDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_PubConfigEditDialog> createState() => _PubConfigEditDialogState();
}

class _PubConfigEditDialogState extends State<_PubConfigEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _configValueController = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _configValueController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_PubConfigEditData(configValue: _configValueController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Public Parameter'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _configValueController,
            decoration: const InputDecoration(labelText: 'config_value'),
            validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class UserSession {
  const UserSession({required this.userId, required this.username, required this.token});

  final int userId;
  final String username;
  final String token;
}

class UserSummary {
  const UserSummary({
    required this.id,
    required this.username,
    required this.recordTime,
    required this.points,
  });

  factory UserSummary.fromJson(Map<String, dynamic> json) {
    return UserSummary(
      id: (json['id'] as num?)?.toInt() ??
          (json['user_id'] as num?)?.toInt() ??
          (json['userid'] as num?)?.toInt() ??
          0,
      username: json['username'] as String? ?? '',
      recordTime: json['record_time'] as String? ?? json['registered_at'] as String? ?? '',
      points: (json['balance'] as num?)?.toInt() ?? (json['points'] as num?)?.toInt() ?? 0,
    );
  }

  final int id;
  final String username;
  final String recordTime;
  final int points;
}

class UserDetail {
  const UserDetail({
    required this.status,
    required this.callHistory,
    required this.transactions,
  });

  factory UserDetail.fromJson(Map<String, dynamic> json) {
    return UserDetail(
      status: json['status'] as String? ?? 'unknown',
      callHistory: (json['call_history'] as List<dynamic>? ?? const [])
          .map((item) => CallRecord.fromJson(item as Map<String, dynamic>))
          .toList(),
      transactions: (json['transactions'] as List<dynamic>? ?? const [])
          .map((item) => TransactionRecord.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final String status;
  final List<CallRecord> callHistory;
  final List<TransactionRecord> transactions;
}

class AdminSummaryData {
  const AdminSummaryData({
    required this.userCount,
    required this.activeMatchRequests,
    required this.voiceFileCount,
    required this.publicParameterCount,
    required this.accountChanges,
    required this.matchRequests,
    required this.voiceStatistics,
    required this.publicParameters,
  });

  final int userCount;
  final int activeMatchRequests;
  final int voiceFileCount;
  final int publicParameterCount;
  final List<SummaryItem> accountChanges;
  final List<SummaryItem> matchRequests;
  final List<SummaryItem> voiceStatistics;
  final List<SummaryItem> publicParameters;
}

class SummaryItem {
  const SummaryItem({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;
}

class MatchRequestRow {
  const MatchRequestRow({
    required this.requestId,
    required this.userId,
    required this.partnerId,
    required this.username,
    required this.requestTime,
    required this.matchedAt,
    required this.endedAt,
    required this.status,
    required this.callStatus,
  });

  final int requestId;
  final int userId;
  final int? partnerId;
  final String username;
  final String requestTime;
  final String matchedAt;
  final String endedAt;
  final String status;
  final String callStatus;
}

class AccountChangeRow {
  const AccountChangeRow({
    required this.userId,
    required this.username,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.transactionType,
    required this.createdAt,
  });

  final int userId;
  final String username;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final String transactionType;
  final String createdAt;
}

class VoiceStatisticsRow {
  const VoiceStatisticsRow({
    required this.id,
    required this.sessionId,
    required this.username,
    required this.duration,
    required this.fileSize,
    required this.createdAt,
    required this.messageCode,
  });

  factory VoiceStatisticsRow.fromJson(Map<String, dynamic> json) {
    return VoiceStatisticsRow(
      id: (json['id'] as num?)?.toInt() ?? 0,
      sessionId: json['session_id'] as String? ?? '',
      username: json['username'] as String? ?? '',
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] as String? ?? '',
      messageCode: json['message_code'] as String? ?? '',
    );
  }

  final int id;
  final String sessionId;
  final String username;
  final int duration;
  final int fileSize;
  final String createdAt;
  final String messageCode;
}

class PubConfigRow {
  const PubConfigRow({
    required this.id,
    required this.configName,
    required this.configValue,
    required this.valueType,
    required this.createTime,
    required this.lanSet,
  });

  factory PubConfigRow.fromJson(Map<String, dynamic> json) {
    return PubConfigRow(
      id: (json['id'] as num?)?.toInt() ?? 0,
      configName: json['config_name'] as String? ?? '',
      configValue: json['config_value']?.toString() ?? json['configValue']?.toString() ?? '',
      valueType: json['value_type']?.toString() ?? json['valueType']?.toString() ?? '',
      createTime: json['create_time'] as String? ?? json['created_at'] as String? ?? json['createTime'] as String? ?? '',
      lanSet: json['lan_set'] as String? ?? json['lanSet'] as String? ?? '',
    );
  }

  final int id;
  final String configName;
  final String configValue;
  final String valueType;
  final String createTime;
  final String lanSet;
}

class _PubConfigFormData {
  const _PubConfigFormData({
    required this.configName,
    required this.configValue,
    required this.valueType,
    required this.lanSet,
  });

  final String configName;
  final String configValue;
  final String valueType;
  final String lanSet;
}

class _PubConfigEditData {
  const _PubConfigEditData({required this.configValue});

  final String configValue;
}

class CallRecord {
  const CallRecord({
    required this.title,
    required this.time,
    required this.note,
  });

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    return CallRecord(
      title: json['title'] as String? ?? 'Call',
      time: json['time'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }

  final String title;
  final String time;
  final String note;
}

class TransactionRecord {
  const TransactionRecord({
    required this.title,
    required this.time,
    required this.amountText,
    required this.status,
  });

  factory TransactionRecord.fromJson(Map<String, dynamic> json) {
    return TransactionRecord(
      title: json['title'] as String? ?? 'Transaction',
      time: json['time'] as String? ?? '',
      amountText: json['amount_text'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  final String title;
  final String time;
  final String amountText;
  final String status;
}

abstract class AdminRepository {
  const AdminRepository();

  Future<UserSession> login({
    required String username,
    required String password,
  });

  Future<List<UserSummary>> fetchUsers({
    DateTime? startTime,
    DateTime? endTime,
    String? keyword,
  });

  Future<UserDetail> fetchUserDetail(int userId);

  Future<AdminSummaryData> fetchAdminSummary(UserSession session);

  Future<List<MatchRequestRow>> fetchMatchRequests({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  });

  Future<List<AccountChangeRow>> fetchAccountChanges({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  });

  Future<List<VoiceStatisticsRow>> fetchVoiceStatistics({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
    String? userId,
  });

  Future<List<PubConfigRow>> fetchPubConfigs({String? configName});

  Future<void> addPubConfig({
    required String name,
    required String value,
    required int type,
    String? lanSet,
  });

  Future<void> updatePubConfig({
    required int id,
    required String configValue,
  });
}

class DemoAdminRepository extends AdminRepository {
  const DemoAdminRepository();

  @override
  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (username.isEmpty || password.isEmpty) {
      throw Exception('Enter username and password.');
    }
    return UserSession(userId: 0, username: username, token: 'demo-token');
  }

  @override
  Future<List<UserSummary>> fetchUsers({
    DateTime? startTime,
    DateTime? endTime,
    String? keyword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final users = const [
      UserSummary(id: 1, username: 'alice', recordTime: '2026-01-01 10:30:00', points: 120),
      UserSummary(id: 2, username: 'bob', recordTime: '2026-01-02 09:10:00', points: 86),
      UserSummary(id: 3, username: 'charlie', recordTime: '2026-01-03 14:55:00', points: 240),
    ];
    return users.where((user) {
      if (keyword != null && keyword.trim().isNotEmpty && !user.username.toLowerCase().contains(keyword.trim().toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<UserDetail> fetchUserDetail(int userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return UserDetail(
      status: 'active',
      callHistory: [
        CallRecord(
          title: 'Inbound call #$userId',
          time: '2026-07-01 11:20:00',
          note: 'Connected for 6m 23s',
        ),
        CallRecord(
          title: 'Outbound call #$userId',
          time: '2026-07-02 15:45:00',
          note: 'Missed call returned later',
        ),
      ],
      transactions: [
        TransactionRecord(
          title: 'Recharge',
          time: '2026-07-01 12:05:00',
          amountText: '+100 points',
          status: 'success',
        ),
        TransactionRecord(
          title: 'Call deduction',
          time: '2026-07-02 16:10:00',
          amountText: '-12 points',
          status: 'completed',
        ),
      ],
    );
  }

  @override
  Future<AdminSummaryData> fetchAdminSummary(UserSession session) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return AdminSummaryData(
      userCount: 3,
      activeMatchRequests: 2,
      voiceFileCount: 6,
      publicParameterCount: 4,
      accountChanges: const [
        SummaryItem(title: 'Role switch', subtitle: 'User #1 became tutor'),
        SummaryItem(title: 'Wallet top-up', subtitle: '+100 points at 2026-07-03 10:20'),
      ],
      matchRequests: const [
        SummaryItem(title: 'Waiting match #12', subtitle: 'Requested by alice'),
        SummaryItem(title: 'Matched session #18', subtitle: 'Partner bob'),
      ],
      voiceStatistics: const [
        SummaryItem(title: 'Voice config', subtitle: 'speak_idle_limit = 5'),
        SummaryItem(title: 'Voice messages', subtitle: '6 files scanned'),
      ],
      publicParameters: const [
        SummaryItem(title: 'welcome_user', subtitle: 'Welcome back to FlashTalk'),
        SummaryItem(title: 'min_balance_check_value', subtitle: '10'),
      ],
    );
  }

  @override
  Future<List<MatchRequestRow>> fetchMatchRequests({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  }) async {
    return const [];
  }

  @override
  Future<List<AccountChangeRow>> fetchAccountChanges({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return const [
      AccountChangeRow(
        userId: 1,
        username: 'alice',
        amount: 50,
        balanceBefore: 120,
        balanceAfter: 170,
        transactionType: 'top_up',
        createdAt: '2026-07-04 09:10:00',
      ),
      AccountChangeRow(
        userId: 2,
        username: 'bob',
        amount: -12,
        balanceBefore: 86,
        balanceAfter: 74,
        transactionType: 'call_deduction',
        createdAt: '2026-07-04 09:42:00',
      ),
    ];
  }

  @override
  Future<List<VoiceStatisticsRow>> fetchVoiceStatistics({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
    String? userId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return const [
      VoiceStatisticsRow(
        id: 1,
        sessionId: 'session_1001',
        username: 'alice',
        duration: 28,
        fileSize: 512000,
        createdAt: '2026-07-04 09:12:00',
        messageCode: 'vm_1001',
      ),
      VoiceStatisticsRow(
        id: 2,
        sessionId: 'session_1002',
        username: 'bob',
        duration: 41,
        fileSize: 768000,
        createdAt: '2026-07-04 09:38:00',
        messageCode: 'vm_1002',
      ),
    ];
  }

  @override
  Future<List<PubConfigRow>> fetchPubConfigs({String? configName}) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return const [
      PubConfigRow(
        id: 1,
        configName: 'welcome_user',
        configValue: 'Welcome back to FlashTalk',
        valueType: '2',
        createTime: '2026-07-04 09:00:00',
        lanSet: '',
      ),
      PubConfigRow(
        id: 2,
        configName: 'speak_idle_limit',
        configValue: '5',
        valueType: '1',
        createTime: '2026-07-04 09:05:00',
        lanSet: '',
      ),
    ];
  }

  @override
  Future<void> addPubConfig({
    required String name,
    required String value,
    required int type,
    String? lanSet,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (name.isEmpty || type <= 0) {
      throw Exception('Config name and type are required.');
    }
  }

  @override
  Future<void> updatePubConfig({
    required int id,
    required String configValue,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (id <= 0 || configValue.trim().isEmpty) {
      throw Exception('Config value is required.');
    }
  }
}

class JsonAdminRepository extends AdminRepository {
  JsonAdminRepository({
    required this.baseUrl,
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final String baseUrl;
  final HttpClient _httpClient;

  Uri _uri(String path) => Uri.parse(baseUrl).resolve(path.startsWith('/') ? path.substring(1) : path);

  Future<String> _get(Uri uri, {Map<String, String>? headers}) async {
    final response = await _httpClient.get(uri, headers: headers);
    _ensureSuccess(response);
    return response.body;
  }

  Future<String> _post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final response = await _httpClient.post(uri, headers: headers, body: body);
    _ensureSuccess(response);
    return response.body;
  }

  Future<Map<String, dynamic>> _postJson(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    return jsonDecode(await _post(uri, headers: headers, body: body)) as Map<String, dynamic>;
  }

  Map<String, dynamic> _asMap(Object? value) {
    return value is Map<String, dynamic>
        ? value
        : value is Map
            ? value.map((key, dynamic value) => MapEntry(key.toString(), value))
            : <String, dynamic>{};
  }

  List<dynamic> _asList(Object? value) {
    return value is List ? value : const [];
  }

  int _readInt(Map<String, dynamic> json, List<String> keys, {int fallback = 0}) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  double _readDouble(Map<String, dynamic> json, List<String> keys, {double fallback = 0}) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  String _readString(Map<String, dynamic> json, List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.isNotEmpty) return value;
      if (value != null) return value.toString();
    }
    return fallback;
  }

  void _ensureSuccess(Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw Exception(
      'Request failed with status ${response.statusCode}: ${response.body}',
    );
  }

  @override
  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    final permissionResponse = await _postJson(
      _uri('/login/permission'),
      body: {
        'username': username,
        'password': password,
      },
    );

    final hasPermission = permissionResponse['has_permission'] as bool? ?? false;
    if (!hasPermission) {
      throw Exception(permissionResponse['message'] as String? ?? 'Login denied.');
    }

    final loginResponse = await _postJson(
      _uri('/login'),
      body: {
        'username': username,
        'password': password,
      },
    );

    final data = _asMap(loginResponse['data']);
    return UserSession(
      userId: _readInt(data, const ['id', 'ID', 'user_id']),
      username: data['username'] as String? ?? username,
      token: loginResponse['token'] as String? ?? '',
    );
  }

  @override
  Future<List<UserSummary>> fetchUsers({
    DateTime? startTime,
    DateTime? endTime,
    String? keyword,
  }) async {
    final query = <String, String>{
      'page': '1',
      'page_size': '100',
    };
    if (startTime != null) query['start_time'] = _formatTimestamp(startTime);
    if (endTime != null) query['end_time'] = _formatTimestamp(endTime);
    if (keyword != null && keyword.trim().isNotEmpty) query['username'] = keyword.trim();
    final response = await _get(_uri('/users/list').replace(queryParameters: query));
    final payload = _asMap(jsonDecode(response));
    final data = _asList(payload['data']);
    return data
        .map((item) => UserSummary.fromJson(_asMap(item)))
        .toList();
  }

  @override
  Future<UserDetail> fetchUserDetail(int userId) async {
    final response = await _get(_uri('/users/$userId'));
    return UserDetail.fromJson(jsonDecode(response) as Map<String, dynamic>);
  }

  @override
  Future<AdminSummaryData> fetchAdminSummary(UserSession session) async {
    if (session.userId <= 0) {
      throw Exception('Login succeeded but no numeric user ID was returned by the backend.');
    }

    final usersResponse = _asMap(jsonDecode(await _get(_uri('/users/list?page=1&page_size=100'))));
    final usersData = _asList(usersResponse['data']);
    final userCount = (usersResponse['total'] as num?)?.toInt() ?? usersData.length;

    final matchResponse = _asMap(jsonDecode(await _get(_uri('/match/waiting'))));
    final matchData = _asList(matchResponse['data']);

    final accountResponse = _asMap(jsonDecode(await _get(_uri('/account/transactions?user_id=${session.userId}'))));
    final accountData = _asMap(accountResponse['data']);
    final accountTransactions = _asList(accountData['transactions']);

    final voiceResponse = _asMap(jsonDecode(await _get(_uri('/voice/config'))));
    final voiceData = _asMap(voiceResponse['data']);

    final pubResponse = _asMap(jsonDecode(await _get(_uri('/pubconfig/list'))));
    final pubData = _asMap(pubResponse['data']);
    final pubConfigs = _asList(pubData['configs']);

    final matchHistoryResponse = _asMap(jsonDecode(await _get(_uri('/chat/match-history?user_id=${session.userId}'))));
    final matchHistory = _asList(matchHistoryResponse['data']);

    return AdminSummaryData(
      userCount: userCount,
      activeMatchRequests: matchData.length,
      voiceFileCount: matchHistory.length,
      publicParameterCount: pubConfigs.length,
      accountChanges: accountTransactions
          .map((item) {
            final map = item as Map<String, dynamic>;
            return SummaryItem(
              title: 'Transaction #${map['id']}',
              subtitle: '${map['transaction_type']} · ${map['time']}',
            );
          })
          .toList(),
      matchRequests: matchData
          .map((item) {
            final map = _asMap(item);
            final user = _asMap(map['user']);
            final request = _asMap(map['match_request']);
            return SummaryItem(
              title: user['username'] as String? ?? 'Unknown user',
              subtitle: 'Status ${request['status'] ?? map['match_status'] ?? ''}',
            );
          })
          .toList(),
      voiceStatistics: [
        SummaryItem(
          title: 'Speak idle limit',
          subtitle: '${voiceData['speak_idle_limit'] ?? 0}',
        ),
        SummaryItem(
          title: 'Voice sessions',
          subtitle: '${matchHistory.length} match records this month',
        ),
      ],
      publicParameters: pubConfigs
          .map((item) {
            final map = _asMap(item);
            return SummaryItem(
              title: map['config_name'] as String? ?? 'param',
              subtitle: '${map['config_value'] ?? ''} (type ${map['value_type'] ?? ''})',
            );
          })
          .toList(),
    );
  }

  @override
  Future<List<MatchRequestRow>> fetchMatchRequests({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  }) async {
    final query = <String, String>{
      'start_time': _formatTimestamp(startTime),
      'end_time': _formatTimestamp(endTime),
    };
    if (keyword != null && keyword.trim().isNotEmpty) {
      query['keyword'] = keyword.trim();
    }
    final response = _asMap(jsonDecode(await _get(
      _uri('/match/active-requests').replace(queryParameters: query),
    )));
    final data = _asMap(response['data']);
    final entries = _asList(data['items']);
    return entries.map((item) {
      final map = _asMap(item);
      return MatchRequestRow(
        requestId: _readInt(map, const ['request_id', 'id']),
        userId: _readInt(map, const ['user_id']),
        partnerId: map['partner_id'] == null ? null : _readInt(map, const ['partner_id']),
        username: _readString(map, const ['nickname']),
        requestTime: _readString(map, const ['request_time', 'created_at']),
        matchedAt: _readString(map, const ['matched_at']),
        endedAt: _readString(map, const ['ended_at']),
        status: _readString(map, const ['status']),
        callStatus: _readString(map, const ['call_status']),
      );
    }).toList();
  }

  @override
  Future<List<AccountChangeRow>> fetchAccountChanges({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
  }) async {
    final query = <String, String>{
      'start_time': _formatTimestamp(startTime),
      'end_time': _formatTimestamp(endTime),
    };
    if (keyword != null && keyword.trim().isNotEmpty) {
      query['keyword'] = keyword.trim();
    }
    final response = _asMap(jsonDecode(await _get(
      _uri('/account/changes').replace(queryParameters: query),
    )));
    final data = _asMap(response['data']);
    final entries = _asList(data['items']);
    return entries.map((item) {
      final map = _asMap(item);
      return AccountChangeRow(
        userId: _readInt(map, const ['user_id']),
        username: _readString(map, const ['username']),
        amount: _readDouble(map, const ['amount']),
        balanceBefore: _readDouble(map, const ['balance_before']),
        balanceAfter: _readDouble(map, const ['balance_after']),
        transactionType: _readString(map, const ['transaction_type']),
        createdAt: _readString(map, const ['created_at']),
      );
    }).toList();
  }

  @override
  Future<List<VoiceStatisticsRow>> fetchVoiceStatistics({
    required DateTime startTime,
    required DateTime endTime,
    String? keyword,
    String? userId,
  }) async {
    final query = <String, String>{
      'start_time': _formatTimestamp(startTime),
      'end_time': _formatTimestamp(endTime),
    };
    if (keyword != null && keyword.trim().isNotEmpty) {
      query['keyword'] = keyword.trim();
    }
    if (userId != null && userId.trim().isNotEmpty) {
      query['user_id'] = userId.trim();
    }
    final response = _asMap(jsonDecode(await _get(
      _uri('/voice/statistics').replace(queryParameters: query),
    )));
    final data = _asMap(response['data']);
    final entries = _asList(data['items']);
    return entries.map((item) => VoiceStatisticsRow.fromJson(_asMap(item))).toList();
  }

  @override
  Future<List<PubConfigRow>> fetchPubConfigs({String? configName}) async {
    final query = <String, String>{};
    if (configName != null && configName.trim().isNotEmpty) {
      query['config_name'] = configName.trim();
    }
    final response = _asMap(jsonDecode(await _get(
      query.isEmpty ? _uri('/pubconfig/list') : _uri('/pubconfig/list').replace(queryParameters: query),
    )));
    final data = _asMap(response['data']);
    final entries = _asList(data['configs']);
    return entries.map((item) => PubConfigRow.fromJson(_asMap(item))).toList();
  }

  String _formatTimestamp(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Future<void> addPubConfig({
    required String name,
    required String value,
    required int type,
    String? lanSet,
  }) async {
    final body = jsonEncode({
      'config_name': name,
      'config_value': value,
      'value_type': type,
      'lan_set': lanSet ?? '',
    });
    await _post(
      _uri('/pubconfig'),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );
  }

  @override
  Future<void> updatePubConfig({
    required int id,
    required String configValue,
  }) async {
    final body = jsonEncode({
      'config_value': configValue,
    });
    await _post(
      _uri('/pubconfig/$id'),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );
  }
}
