import 'package:turf/screens/admin/users/add_users_screen.dart';
import 'package:turf/screens/admin/users/edit_user_screen.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class userDataTableSource extends DataTableSource {
  final List<DocumentSnapshot> users;
  final BuildContext context;

  userDataTableSource({
    required this.users,
    required this.context,
  });

  @override
  DataRow getRow(int index) {
    final user = users[index];
    final data = user.data() as Map<String, dynamic>;

    final userName = data['name']?.toString() ?? '-';
    final userType = data['user_type']?.toString() ?? '-';
    final contactNumber = data['contact_number']?.toString() ?? '-';
    final createdAt = (data['created_at'] as Timestamp?)?.toDate();
    final email = data['email']?.toString() ?? '-';
    final gender = data['gender']?.toString() ?? '-';
    final profilePicUrl = data['profile_pic_Url'] as String? ??
        'https://firebasestorage.googleapis.com/v0/b/turf.firebasestorage.app/o/profile_pictures%2Fprofile%20demo.jpg?alt=media&token=7ec0b187-703c-46a2-bd74-3225a04b63eb';
    final dob = data['dob']?.toString() ?? '-';
    final userID = user.id;

    return DataRow(cells: [
      DataCell(ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: kIsWeb
            ? Image.network(
                profilePicUrl,
                height: 35,
                width: 35,
                fit: BoxFit.cover,
              )
            : CachedNetworkImage(
                height: 35,
                width: 35,
                imageUrl: profilePicUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    const Icon(FluentIcons.person_16_filled),
                errorWidget: (context, url, error) =>
                    const Icon(FluentIcons.person_16_filled),
              ),
      )),
      DataCell(Text(
        userName,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      )),
      DataCell(Chip(
        backgroundColor: userType == 'Admin'
            ? AppColors.tertiary3.withAlpha(50)
            : userType == 'User'
                ? Colors.green.withAlpha(50)
                : Colors.deepOrange.withAlpha(50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(
            color: Colors.transparent,
          ),
        ),
        label: Text(userType,
            style: TextStyle(
                color: userType == 'Admin'
                    ? AppColors.tertiary3
                    : userType == 'User'
                        ? Colors.green
                        : Colors.deepOrange)),
      )),
      DataCell(Text(email,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(contactNumber,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(gender,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(
          createdAt != null
              ? DateFormat('dd-MM-yyyy HH:mm').format(createdAt.toLocal())
              : 'N/A',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(dob,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(IconButton(
        onPressed: () {
          Get.to(() => EditUserScreen(userId: userID));
        },
        icon: const Icon(
          FluentIcons.edit_16_filled,
          size: 18,
        ),
      )),
    ]);
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => users.length;

  @override
  int get selectedRowCount => 0;
}

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;
  late Stream<List<DocumentSnapshot>> _userStream;
  String _searchQuery = '';
  int _sortColumnIndex = 0;
  bool _sortAscending = true;
  List<DocumentSnapshot> _allUsers = [];
  DateTime? _selectedDate;
  String? _selectedUserType;
  final List<String> _userTypes = ['Admin', 'Owner', 'User'];

  @override
  void initState() {
    super.initState();
    _userStream = FirebaseFirestore.instance
        .collection('Users')
        .snapshots()
        .map((snapshot) {
      _allUsers = snapshot.docs;
      return _allUsers;
    });
  }

  void _deleteuser(String id) async {
    await FirebaseFirestore.instance
        .collection('Users')
        .doc(id)
        .delete()
        .whenComplete(() {
      Get.back();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User deleted successfully')),
      );
    });
  }

  void _clearAllFilters() {
    setState(() {
      _selectedDate = null;
      _selectedUserType = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
  }

  void _clearUserTypeFilter() {
    setState(() {
      _selectedUserType = null;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;
    final customTextStyle = CustomTextStyle.labelLarge(context)
        .copyWith(fontWeight: FontWeight.bold, color: AppColors.white);

    return Scaffold(
      drawer: totalWidth < 800
          ? const Drawer(
              width: 250,
              child: AdminMenuList(),
            )
          : null,
      appBar: AppBar(
        title: const Text('User List'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // Search and Filter Section
            _buildSearchFilterSection(context),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<DocumentSnapshot>>(
                stream: _userStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No users found'));
                  }

                  List<DocumentSnapshot> filteredUsers =
                      _allUsers.where((user) {
                    final data = user.data() as Map<String, dynamic>;
                    final query = _searchQuery.toLowerCase();

                    final userName =
                        data['name']?.toString().toLowerCase() ?? '';
                    final userType = data['user_type']?.toString() ?? '';
                    final contactNumber =
                        data['contact_number']?.toString().toLowerCase() ?? '';
                    final email = data['email']?.toString().toLowerCase() ?? '';
                    final gender =
                        data['gender']?.toString().toLowerCase() ?? '';
                    final createdAt =
                        (data['created_at'] as Timestamp?)?.toDate();

                    final matchesSearch = userName.contains(query) ||
                        userType.toLowerCase().contains(query) ||
                        contactNumber.contains(query) ||
                        email.contains(query) ||
                        gender.contains(query);

                    final matchesDate = _selectedDate == null
                        ? true
                        : createdAt != null &&
                            createdAt.toLocal().year == _selectedDate!.year &&
                            createdAt.toLocal().month == _selectedDate!.month &&
                            createdAt.toLocal().day == _selectedDate!.day;

                    final matchesUserType =
                        _selectedUserType == null || _selectedUserType!.isEmpty
                            ? true
                            : userType == _selectedUserType;

                    return matchesSearch && matchesDate && matchesUserType;
                  }).toList();

                  String userCount = _allUsers.length.toString();

                  return SingleChildScrollView(
                    child: PaginatedDataTable(
                      headingRowColor: WidgetStateProperty.all(
                          Colors.deepPurple.withAlpha(200)),
                      headingRowHeight: 50,
                      header: Text(
                        "Users List ($userCount)",
                        style: CustomTextStyle.titleMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      columns: [
                        DataColumn(
                            label: Text('PROFILE', style: customTextStyle)),
                        DataColumn(
                          label: Text('NAME', style: customTextStyle),
                          onSort: (columnIndex, ascending) {
                            setState(() {
                              _sortColumnIndex = columnIndex;
                              _sortAscending = ascending;
                              _allUsers.sort((a, b) {
                                final nameA =
                                    (a.data() as Map<String, dynamic>)['name']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                final nameB =
                                    (b.data() as Map<String, dynamic>)['name']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                return ascending
                                    ? nameA.compareTo(nameB)
                                    : nameB.compareTo(nameA);
                              });
                            });
                          },
                        ),
                        DataColumn(
                            label: Text('USER TYPE', style: customTextStyle)),
                        DataColumn(
                            label: Text('EMAIL', style: customTextStyle)),
                        DataColumn(
                            label: Text('CONTACT', style: customTextStyle)),
                        DataColumn(
                          label: Text('GENDER', style: customTextStyle),
                          onSort: (columnIndex, ascending) {
                            setState(() {
                              _sortColumnIndex = columnIndex;
                              _sortAscending = ascending;
                              _allUsers.sort((a, b) {
                                final nameA =
                                    (a.data() as Map<String, dynamic>)['gender']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                final nameB =
                                    (b.data() as Map<String, dynamic>)['gender']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                return ascending
                                    ? nameA.compareTo(nameB)
                                    : nameB.compareTo(nameA);
                              });
                            });
                          },
                        ),
                        DataColumn(
                            label: Text('CREATED AT', style: customTextStyle)),
                        DataColumn(label: Text('DOB', style: customTextStyle)),
                        DataColumn(label: Text('EDIT', style: customTextStyle)),
                      ],
                      source: userDataTableSource(
                        users: filteredUsers,
                        context: context,
                      ),
                      rowsPerPage: 10,
                      sortColumnIndex: _sortColumnIndex,
                      sortAscending: _sortAscending,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchFilterSection(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isSmallScreen = constraints.maxWidth < 768;
        final bool isMediumScreen = constraints.maxWidth < 1024;

        if (isSmallScreen) {
          return _buildMobileSearchFilter();
        } else if (isMediumScreen) {
          return _buildTabletSearchFilter();
        } else {
          return _buildDesktopSearchFilter();
        }
      },
    );
  }

  Widget _buildMobileSearchFilter() {
    return Column(
      children: [
        // Search Bar
        Container(
          width: double.infinity,
          height: 40,
          child: TextField(
            style: CustomTextStyle.labelLarge(context)
                .copyWith(color: Theme.of(context).colorScheme.onSurface),
            controller: _searchController,
            decoration: InputDecoration(
              fillColor: Colors.white.withAlpha(50),
              filled: true,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                borderSide: BorderSide(
                  color: Colors.deepPurple.withAlpha(50),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                borderSide: BorderSide(
                  color: Colors.deepPurple.withAlpha(50),
                ),
              ),
              hintText: 'Search users...',
              prefixIcon: Icon(
                FluentIcons.search_16_filled,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        setState(() {
                          _searchQuery = '';
                          _searchController.clear();
                        });
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value.trim();
              });
            },
          ),
        ),
        const SizedBox(height: 12),

        // Filter Row 1
        Row(
          children: [
            // Date Filter
            Expanded(
              child: Tooltip(
                message: _selectedDate != null
                    ? 'Filter by date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}'
                    : 'Filter by date',
                child: OutlinedButton.icon(
                  icon: Icon(
                    FluentIcons.filter_20_filled,
                    size: 16,
                    color: _selectedDate != null
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  label: Text(
                    _selectedDate != null
                        ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
                        : 'Date',
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedDate = picked;
                      });
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // User Type Filter
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.outline.withOpacity(0.5),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedUserType,
                    hint: Text(
                      "User Type",
                      style: CustomTextStyle.labelLarge(context).copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.7),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    icon: Icon(
                      Icons.arrow_drop_down,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.7),
                    ),
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    style: CustomTextStyle.labelLarge(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedUserType = value;
                      });
                    },
                    items: _userTypes.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(
                          type,
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Action Buttons Row
        Row(
          children: [
            // Clear Filters
            if (_selectedDate != null ||
                _selectedUserType != null ||
                _searchQuery.isNotEmpty)
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: const Text('Clear Filters'),
                  onPressed: _clearAllFilters,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            if (_selectedDate != null ||
                _selectedUserType != null ||
                _searchQuery.isNotEmpty)
              const SizedBox(width: 8),

            // Add User Button
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add User'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.tertiary3,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Get.to(() => const AddUserScreen());
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabletSearchFilter() {
    return Row(
      children: [
        // Search Bar
        Expanded(
          flex: 2,
          child: Container(
            height: 40,
            child: TextField(
              style: CustomTextStyle.labelLarge(context)
                  .copyWith(color: Theme.of(context).colorScheme.onSurface),
              controller: _searchController,
              decoration: InputDecoration(
                fillColor: Colors.white.withAlpha(50),
                filled: true,
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  borderSide: BorderSide(
                    color: Colors.deepPurple.withAlpha(50),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  borderSide: BorderSide(
                    color: Colors.deepPurple.withAlpha(50),
                  ),
                ),
                hintText: 'Search users...',
                prefixIcon: Icon(
                  FluentIcons.search_16_filled,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Date Filter
        Tooltip(
          message: _selectedDate != null
              ? 'Filter by date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}'
              : 'Filter by date',
          child: Container(
            width: 120,
            height: 40,
            child: OutlinedButton.icon(
              icon: Icon(
                FluentIcons.filter_20_filled,
                size: 16,
                color: _selectedDate != null
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              label: Text(
                _selectedDate != null
                    ? DateFormat('dd/MM').format(_selectedDate!)
                    : 'Date',
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _selectedDate = picked;
                  });
                }
              },
            ),
          ),
        ),
        if (_selectedDate != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Clear date filter',
            child: IconButton(
              icon: Icon(
                Icons.clear,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: _clearDateFilter,
            ),
          ),
        ],
        const SizedBox(width: 12),

        // User Type Filter
        Container(
          width: 130,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.grey.shade400,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedUserType,
              hint: Text(
                "User Type",
                style: CustomTextStyle.labelLarge(context).copyWith(
                  color: AppColors.gray,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              icon: const Icon(
                Icons.arrow_drop_down,
                color: AppColors.gray,
              ),
              onChanged: (value) {
                setState(() {
                  _selectedUserType = value;
                });
              },
              items: _userTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(
                    type,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        if (_selectedUserType != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Clear user type filter',
            child: IconButton(
              icon: Icon(
                Icons.clear,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: _clearUserTypeFilter,
            ),
          ),
        ],
        const SizedBox(width: 12),

        // Add User Button
        SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add User'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tertiary3,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Get.to(() => const AddUserScreen());
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopSearchFilter() {
    return Row(
      children: [
        // Search Bar
        SizedBox(
          width: 300,
          height: 40,
          child: TextField(
            style: CustomTextStyle.labelLarge(context)
                .copyWith(color: Theme.of(context).colorScheme.onSurface),
            controller: _searchController,
            decoration: InputDecoration(
              fillColor: Colors.white.withAlpha(50),
              filled: true,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                borderSide: BorderSide(
                  color: Colors.deepPurple.withAlpha(50),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                borderSide: BorderSide(
                  color: Colors.deepPurple.withAlpha(50),
                ),
              ),
              hintText: 'Search users by name, email, contact...',
              prefixIcon: Icon(
                FluentIcons.search_16_filled,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        setState(() {
                          _searchQuery = '';
                          _searchController.clear();
                        });
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value.trim();
              });
            },
          ),
        ),
        const Spacer(),

        // Date Filter
        Tooltip(
          message: _selectedDate != null
              ? 'Filter by date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}'
              : 'Filter by date',
          child: SizedBox(
            width: 140,
            height: 40,
            child: OutlinedButton.icon(
              icon: Icon(
                FluentIcons.filter_20_filled,
                size: 16,
                color: _selectedDate != null
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              label: Text(
                _selectedDate != null
                    ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
                    : 'Filter by Date',
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _selectedDate = picked;
                  });
                }
              },
            ),
          ),
        ),
        if (_selectedDate != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Clear date filter',
            child: IconButton(
              icon: Icon(
                Icons.clear,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: _clearDateFilter,
            ),
          ),
        ],
        const SizedBox(width: 16),

        // User Type Filter
        Container(
          width: 150,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.grey.shade400,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedUserType,
              hint: Text(
                "Filter by User Type",
                style: CustomTextStyle.labelLarge(context).copyWith(
                  color: AppColors.gray,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              icon: const Icon(
                Icons.arrow_drop_down,
                color: AppColors.gray,
              ),
              onChanged: (value) {
                setState(() {
                  _selectedUserType = value;
                });
              },
              items: _userTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(
                    type,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        if (_selectedUserType != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Clear user type filter',
            child: IconButton(
              icon: Icon(
                Icons.clear,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: _clearUserTypeFilter,
            ),
          ),
        ],
        const SizedBox(width: 16),

        // Clear Filters Button
        if (_selectedDate != null ||
            _selectedUserType != null ||
            _searchQuery.isNotEmpty)
          SizedBox(
            height: 40,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.clear_all, size: 16),
              label: const Text('Clear Filters'),
              onPressed: _clearAllFilters,
            ),
          ),
        if (_selectedDate != null ||
            _selectedUserType != null ||
            _searchQuery.isNotEmpty)
          const SizedBox(width: 16),

        // Add User Button
        SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add User'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tertiary3,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Get.to(() => const AddUserScreen());
            },
          ),
        ),
      ],
    );
  }
}
