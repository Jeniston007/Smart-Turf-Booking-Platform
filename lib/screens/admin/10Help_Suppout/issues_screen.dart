import 'package:turf/screens/admin/10Help_Suppout/raised_ticket_reply_screen.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class IssuesListScreen extends StatefulWidget {
  const IssuesListScreen({super.key});

  @override
  State<IssuesListScreen> createState() => _IssuesListScreenState();
}

class _IssuesListScreenState extends State<IssuesListScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  late Stream<List<DocumentSnapshot>> _ticketStream;
  List<DocumentSnapshot> _allTickets = [];
  DateTime? _selectedDate;
  String? _selectedPriority;
  String? _selectedStatus;

  String _searchQuery = '';

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
  }

  void _clearPriorityFilter() {
    setState(() {
      _selectedPriority = null;
    });
  }

  void _clearStatusFilter() {
    setState(() {
      _selectedStatus = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _ticketStream = FirebaseFirestore.instance
        .collection('Tickets')
        .orderBy("time_stamp", descending: true)
        .snapshots()
        .map((snapshot) {
      _allTickets = snapshot.docs;
      return _allTickets;
    });
  }

  @override
  Widget build(BuildContext context) {
    final customTextStyle = Theme.of(context)
        .textTheme
        .labelLarge!
        .copyWith(fontWeight: FontWeight.bold, color: Colors.white);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<DocumentSnapshot>>(
                stream: _ticketStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    print('Error: ${snapshot.error}');

                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No users found'));
                  }
                  List<DocumentSnapshot> filteredTickets =
                      _allTickets.where((ticket) {
                    final data = ticket.data() as Map<String, dynamic>;
                    final query = _searchQuery.toLowerCase();
                    final ticketId =
                        data["ticket_id"]?.toString().toLowerCase() ?? "";
                    final subject =
                        data["subject"]?.toString().toLowerCase() ?? "";
                    final fromEmail =
                        data["from_email"]?.toString().toLowerCase() ?? "";
                    final body = data["body"]?.toString().toLowerCase() ?? "";
                    final priority =
                        data["priority"]?.toString().toLowerCase() ?? "";
                    final type = data["type"]?.toString().toLowerCase() ?? "";
                    final status =
                        data["status"]?.toString().toLowerCase() ?? "";

                    final matchesSearch = ticketId.contains(query) ||
                        subject.contains(query) ||
                        fromEmail.contains(query) ||
                        body.contains(query) ||
                        priority.contains(query) ||
                        type.contains(query) ||
                        status.contains(query);

                    final timeStamp = data['time_stamp'] as Timestamp?;
                    final matchesDate = _selectedDate == null
                        ? true
                        : timeStamp != null &&
                            timeStamp.toDate().toLocal().year ==
                                _selectedDate!.year &&
                            timeStamp.toDate().toLocal().month ==
                                _selectedDate!.month &&
                            timeStamp.toDate().toLocal().day ==
                                _selectedDate!.day;

                    final matchesPriority = _selectedPriority == null ||
                        data['priority'] == _selectedPriority;

                    final matchesStatus = _selectedStatus == null ||
                        data['status'] == _selectedStatus;

                    return matchesSearch &&
                        matchesDate &&
                        matchesPriority &&
                        matchesStatus;
                  }).toList();

                  return SingleChildScrollView(
                    child: PaginatedDataTable(
                      headingRowColor: WidgetStateProperty.all(
                          Colors.deepPurple.withAlpha(480)),
                      headingRowHeight: 48,
                      header: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                              width: 280,
                              height: 40,
                              child: TextField(
                                style: CustomTextStyle.labelLarge(context)
                                    .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                                controller: _searchController,
                                decoration: InputDecoration(
                                  fillColor: Colors.white.withAlpha(50),
                                  filled: true,
                                  border: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(10)),
                                    borderSide: BorderSide(
                                      color: Colors.deepPurple.withAlpha(50),
                                    ),
                                  ),
                                  hintText: 'search',
                                  prefixIcon: Icon(
                                    FluentIcons.search_16_filled,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? Tooltip(
                                          message: 'Clear search',
                                          child: IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              setState(() {
                                                _searchQuery = '';
                                                _searchController.clear();
                                              });
                                            },
                                          ),
                                        )
                                      : null,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _searchQuery = value.trim();
                                  });
                                },
                              )),
                          const Spacer(),
                          Tooltip(
                            message: _selectedDate != null
                                ? 'Filter by date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}'
                                : 'Filter by ticket date',
                            child: IconButton(
                              icon: Icon(
                                  color: _selectedDate != null
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.onSurface,
                                  size: 30,
                                  FluentIcons.filter_20_filled),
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
                          if (_selectedDate != null)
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
                          const SizedBox(width: 8),
                          Container(
                            height: 35,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(200),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.gray.withAlpha(50),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                dropdownColor: Colors.white,
                                hint: Text("Priority",
                                    style: CustomTextStyle.labelLarge(context)
                                        .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.gray)),
                                value: _selectedPriority,
                                items: ["Low", "Medium", "High"]
                                    .map((priority) => DropdownMenuItem(
                                          value: priority,
                                          child: Text(priority),
                                        ))
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedPriority = value;
                                  });
                                },
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: AppColors.gray,
                                ),
                              ),
                            ),
                          ),
                          if (_selectedPriority != null)
                            GestureDetector(
                              onTap: _clearPriorityFilter,
                              child: Tooltip(
                                message: 'Clear priority filter',
                                child: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(
                            width: 15,
                          ),
                          Container(
                            height: 35,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: AppColors.white.withAlpha(200),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.gray.withAlpha(50),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                dropdownColor: AppColors.white,
                                hint: Text("Status",
                                    style: CustomTextStyle.labelLarge(context)
                                        .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.gray)),
                                value: _selectedStatus,
                                items: ["Open", "Closed"]
                                    .map((status) => DropdownMenuItem(
                                          value: status,
                                          child: Text(status),
                                        ))
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedStatus = value;
                                  });
                                },
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: AppColors.gray,
                                ),
                              ),
                            ),
                          ),
                          if (_selectedStatus != null)
                            GestureDetector(
                              onTap: _clearStatusFilter,
                              child: Tooltip(
                                message: 'Clear status filter',
                                child: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                      columns: [
                        DataColumn(
                            label: Text('TICKET ID', style: customTextStyle)),
                        DataColumn(
                            label: Text('SUBJECT', style: customTextStyle)),
                        DataColumn(
                            label: Text('EMAIL', style: customTextStyle)),
                        DataColumn(
                          label: Text('BODY', style: customTextStyle),
                          onSort: (columnIndex, ascending) {},
                        ),
                        DataColumn(
                          label: Text('PRIORITY', style: customTextStyle),
                          onSort: (columnIndex, ascending) {},
                        ),
                        DataColumn(label: Text('TYPE', style: customTextStyle)),
                        DataColumn(
                            label: Text('CREATED AT', style: customTextStyle)),
                        DataColumn(
                            label: Text('STATUS', style: customTextStyle)),
                        DataColumn(
                            label: Text('REPLY', style: customTextStyle)),
                      ],
                      source: IssueDataTableSource(
                        tickets: filteredTickets,
                        context: context,
                        onDelete: _deleteuser,
                      ),
                      rowsPerPage: 10,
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
}

class IssueDataTableSource extends DataTableSource {
  final List<DocumentSnapshot> tickets;
  final BuildContext context;
  final Function(String id) onDelete;

  IssueDataTableSource({
    required this.tickets,
    required this.context,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= tickets.length) return null;
    final ticket = tickets[index];
    final data = ticket.data() as Map<String, dynamic>;

    // Default to 'N/A' if any field is null to prevent TypeError: null is not a subtype of type 'String'
    final ticketId = data['ticket_id']?.toString() ?? 'N/A';
    final subject = data['subject']?.toString() ?? 'N/A';
    final fromEmail = data['from_email']?.toString() ?? 'N/A';
    final body = data['body']?.toString() ?? 'N/A'; // Fix applied here
    final priority = data['priority']?.toString() ?? 'Low';
    final type = data['type']?.toString() ?? 'N/A';
    final status = data['status']?.toString() ?? 'N/A';
    final timeStamp = data['time_stamp'] as Timestamp?;

    return DataRow(cells: [
      DataCell(Text(ticketId,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(subject,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(fromEmail,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(body,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: (priority == 'Low')
                ? Colors.green.withOpacity(0.1)
                : (priority == 'High')
                    ? Colors.red.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
          ),
          padding: const EdgeInsets.all(4.0),
          child: Text(
            priority,
            style: CustomTextStyle.labelLarge(context).copyWith(
              color: (priority == 'Low')
                  ? Colors.green
                  : (priority == 'High')
                      ? Colors.red
                      : Colors.orange,
            ),
          ),
        ),
      ),
      DataCell(Text(type,
          style: CustomTextStyle.labelLarge(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurface))),
      DataCell(Text(
        timeStamp != null
            ? DateFormat('dd-MM-yyyy HH:mm')
                .format(timeStamp.toDate().toLocal())
            : 'N/A',
        style: CustomTextStyle.labelLarge(context)
            .copyWith(color: Theme.of(context).colorScheme.onSurface),
      )),
      DataCell(
        Text(
          status,
          style: CustomTextStyle.labelLarge(context).copyWith(
            color: (status == 'Open') ? Colors.green : Colors.red,
          ),
        ),
      ),
      DataCell(IconButton(
        onPressed: () {
          Get.to(() => RaisedTicketReplyScreen(ticketID: ticket.id));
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
  int get rowCount => tickets.length;

  @override
  int get selectedRowCount => 0;
}
