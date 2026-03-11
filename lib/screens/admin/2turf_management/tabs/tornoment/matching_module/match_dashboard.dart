import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class MatchesDashboard extends StatelessWidget {
  final String tournamentId;

  const MatchesDashboard({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Tournaments')
          .doc(tournamentId)
          .collection('Matches')
          .orderBy('start_time', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No matches found'));
        }

        final matches = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['is_ended'] == true;
        }).toList();

        return PaginatedDataTable(
          header: const Text('Matches Dashboard'),
          columns: const [
            DataColumn(
                label: Text(
              'Match Name',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label: Text(
              'Match Pair',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label: Text(
              'Winner',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label: Text(
              'Winner Score',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label: Text(
              'Loser',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label: Text(
              'Loser Score',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
          ],
          showEmptyRows: false,
          source: _MatchesDataSource(matches),
          rowsPerPage: 15,
        );
      },
    );
  }
}

class _MatchesDataSource extends DataTableSource {
  final List<QueryDocumentSnapshot> matches;

  _MatchesDataSource(this.matches);

  @override
  DataRow? getRow(int index) {
    if (index >= matches.length) return null;
    final match = matches[index].data() as Map<String, dynamic>;

    return DataRow(cells: [
      DataCell(Text(match['match_name'] ?? 'N/A')),
      DataCell(Text("${match['team_one_name']} vs ${match['team_two_name']}")),
      DataCell(Text(match['winner'] ?? 'N/A')),
      DataCell(Text(match['team_one_name'] == match['winner']
          ? match['team_one_score'].toString()
          : match['team_two_score'].toString())),
      DataCell(Text(match['loser'] ?? 'N/A')),
      DataCell(Text(match['team_one_name'] == match['loser']
          ? match['team_one_score'].toString()
          : match['team_two_score'].toString())),
    ]);
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => matches.length;

  @override
  int get selectedRowCount => 0;
}
