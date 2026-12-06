import 'package:flutter/material.dart';

import '../data/activity_repository.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, required this.repository});

  final ActivityRepository repository;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  String _filter = 'All';
  bool _loading = true;
  String? _error;
  List<ActivityItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.repository.recent(eventFilter: _filter);
      if (!mounted) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted) return;
      setState(() =>
          _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Activity',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _filter,
              items: const [
                'All',
                'Link accessed',
                'Downloaded',
                'Revoked',
                'Expired',
              ].map((value) => DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  ))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _filter = value);
                _load();
              },
              decoration: const InputDecoration(
                labelText: 'Filter',
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            else if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(child: Text('No activity recorded')),
              )
            else
              ..._items.map((item) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.event_outlined),
                      title: Text(item.eventType.replaceAll('_', ' ')),
                      subtitle: Text(
                        '${item.occurredAt.toLocal()}'
                        '${item.visitorName == null ? '' : ' • ${item.visitorName}'}'
                        '${item.outcome == null ? '' : ' • ${item.outcome}'}',
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
