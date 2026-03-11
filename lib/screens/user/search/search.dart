import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class Search extends StatefulWidget {
  const Search({super.key});

  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  String selectedFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: 5,
              ),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 43,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              style:
                                  CustomTextStyle.labelSmall(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                hintStyle: CustomTextStyle.labelSmall(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          const Icon(Icons.mic, color: Colors.white54),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 15,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['ALL', 'TURFS', 'TOURNAMENTS'].map((filter) {
                  bool isSelected = selectedFilter == filter;
                  return ChoiceChip(
                    label: Text(
                      filter,
                      style: CustomTextStyle.labelMedium(context).copyWith(
                        color: isSelected ? Colors.black : Colors.white54,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    onSelected: (_) {
                      setState(() {
                        selectedFilter = filter;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Divider(
                color: Theme.of(context).colorScheme.surfaceContainer,
                thickness: 1,
              ),
              const SizedBox(height: 15),
              Text(
                'TRENDING SPORTS',
                style: CustomTextStyle.labelLarge(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // Turf Cards
              Row(
                children: [
                  Expanded(
                    child: buildTurfCard(Icons.sports_tennis, "Turf Name"),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: buildTurfCard(Icons.sports_soccer, "Turf Name"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTurfCard(IconData icon, String name) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: ListTile(
          leading: Icon(
            icon,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            name,
            style: CustomTextStyle.labelLarge(context).copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
