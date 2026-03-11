import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class AssignManagerScreen extends StatefulWidget {
  final String turfId;
  const AssignManagerScreen({super.key, required this.turfId});

  @override
  State<AssignManagerScreen> createState() => _AssignManagerScreenState();
}

class _AssignManagerScreenState extends State<AssignManagerScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  List<Map<String, String>> _assignedManagers = []; // { 'email','name' }

  Future<void> _assignManager() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        _error = 'Please enter an email';
        _isLoading = false;
      });
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email)) {
      setState(() {
        _error = 'Please enter a valid email';
        _isLoading = false;
      });
      return;
    }
    try {
      final userQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .get();
      if (userQuery.docs.isEmpty) {
        setState(() {
          _error = 'No authenticated user found with this email.';
          _isLoading = false;
        });
        return;
      }
      // Add to manager_ids array in Turf
      final turfRef =
          FirebaseFirestore.instance.collection('Turfs').doc(widget.turfId);
      await turfRef.update({
        'manager_ids': FieldValue.arrayUnion([email])
      });
      // Update the Users document user_type to 'Manager'
      try {
        final userDocs = await FirebaseFirestore.instance
            .collection('Users')
            .where('email', isEqualTo: email)
            .get();
        for (var u in userDocs.docs) {
          await FirebaseFirestore.instance
              .collection('Users')
              .doc(u.id)
              .update({'user_type': 'Manager'});
        }
      } catch (_) {
        // ignore user update errors for now
      }
      // reload assigned managers
      await _loadAssignedManagers();
      if (mounted) {
        Get.back();
        Get.snackbar('Success', 'Manager assigned successfully!',
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
        _isLoading = false;
      });
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadAssignedManagers() async {
    try {
      final turfDoc = await FirebaseFirestore.instance
          .collection('Turfs')
          .doc(widget.turfId)
          .get();
      if (!turfDoc.exists) return;
      final data = turfDoc.data();
      final managerEmails = List<String>.from(data?['manager_ids'] ?? []);
      if (managerEmails.isEmpty) {
        setState(() => _assignedManagers = []);
        return;
      }

      // Firestore supports whereIn up to 10 items; handle accordingly
      List<Map<String, String>> results = [];
      const batchSize = 10;
      for (var i = 0; i < managerEmails.length; i += batchSize) {
        final batch = managerEmails.skip(i).take(batchSize).toList();
        final query = await FirebaseFirestore.instance
            .collection('Users')
            .where('email', whereIn: batch)
            .get();
        for (var doc in query.docs) {
          final d = doc.data();
          results.add({
            'email': (d['email'] ?? '').toString(),
            'name': (d['name'] ?? '').toString(),
          });
        }
      }

      // For any emails not found in Users, include them with empty name
      final foundEmails = results.map((e) => e['email']).toSet();
      for (var e in managerEmails) {
        if (!foundEmails.contains(e)) {
          results.add({'email': e, 'name': ''});
        }
      }

      setState(() => _assignedManagers = results);
    } catch (e) {
      // ignore errors silently for now
    }
  }

  Future<void> _removeManager(String email) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Remove manager',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to remove $email as manager?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                foregroundColor:
                    Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
              child: const Text('No')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              child: const Text('Yes')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('Turfs')
          .doc(widget.turfId)
          .update({
        'manager_ids': FieldValue.arrayRemove([email])
      });
      // After removal, check if this email is still a manager for any turf
      try {
        final remaining = await FirebaseFirestore.instance
            .collection('Turfs')
            .where('manager_ids', arrayContains: email)
            .get();
        if (remaining.docs.isEmpty) {
          // No remaining assignments - revert user_type to 'User'
          final userDocs = await FirebaseFirestore.instance
              .collection('Users')
              .where('email', isEqualTo: email)
              .get();
          for (var u in userDocs.docs) {
            await FirebaseFirestore.instance
                .collection('Users')
                .doc(u.id)
                .update({'user_type': 'User'});
          }
        }
      } catch (_) {
        // ignore
      }
      await _loadAssignedManagers();
      if (mounted) {
        Get.snackbar('Removed', 'Manager removed successfully',
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error removing manager: $e';
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAssignedManagers();
  }

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign a Manager'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manager Email',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter manager email',
                errorText: _error,
              ),
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 24),
            // Assigned managers list
            if (_assignedManagers.isNotEmpty) ...[
              Text(
                'Assigned Managers',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7)),
              ),
              const SizedBox(height: 12),
              Column(
                children: _assignedManagers.map((m) {
                  final email = m['email'] ?? '';
                  final name = (m['name'] == null || m['name']!.isEmpty)
                      ? '-'
                      : m['name']!;
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                            email.isNotEmpty ? email[0].toUpperCase() : '?'),
                      ),
                      title: Text(name),
                      subtitle: Text(email),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: Colors.red),
                        onPressed: () => _removeManager(email),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _isLoading ? null : _assignManager,
                child: _isLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary),
                      )
                    : const Text('Assign'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
