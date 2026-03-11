import 'package:turf/screens/admin/10Help_Suppout/issues_screen.dart';
import 'package:turf/screens/admin/10Help_Suppout/my_issues_screen.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 45.0, right: 20.0),
        child: FloatingActionButton(
          onPressed: () {
            Get.toNamed('/raiseticketscreen');
            // Navigate to the Raise Ticket screen
          },
          child: const Icon(FluentIcons.add_16_filled),
        ),
      ),
      drawer: totalWidth < 800
          ? const Drawer(
              width: 250,
              child: AdminMenuList(),
            )
          : null,
      appBar: AppBar(
        title: const Text("Support"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.label,
              isScrollable: true,
              dividerColor: Colors.transparent,
              labelPadding: const EdgeInsets.only(right: 20, left: 20),
              tabs: const [
                Tab(text: 'Issues'),
                Tab(text: 'My Issues'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        physics: const NeverScrollableScrollPhysics(),
        controller: _tabController,
        children: const [
          IssuesListScreen(),
          MyIssueScreen(),
        ],
      ),
    );
  }
}
